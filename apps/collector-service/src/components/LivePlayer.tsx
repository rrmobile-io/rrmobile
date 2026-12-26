// The live view of one recording: rrweb's player in its live mode, fed from
// the recording's own stream.

import { useEffect, useRef, useState } from "react";

import type { LiveBatch } from "../lib/live.ts";
import { createLiveView } from "./liveView.ts";
import { playerSize } from "./Player.tsx";

type Status = "connecting" | "waiting" | "live" | "closed" | "lost" | "failed";

const STATUS_TEXT: Record<Status, string> = {
  connecting: "Connecting",
  waiting: "Waiting for the first full snapshot",
  live: "Live, less than a second behind the app",
  closed:
    "The app paused or stopped this recording. The view carries on if it resumes",
  lost: "The connection to the service was lost. Trying again",
  failed: "The converter refused an event",
};

export function LivePlayer({
  recordingId,
  viewport,
}: {
  recordingId: string;
  viewport: { width: number; height: number } | null;
}) {
  const target = useRef<HTMLDivElement>(null);
  const [status, setStatus] = useState<Status>("connecting");
  const [detail, setDetail] = useState<string | null>(null);
  const [count, setCount] = useState(0);
  const { width, height } = playerSize(viewport);

  useEffect(() => {
    const element = target.current;
    if (!element) return;
    const view = createLiveView(element, { width, height });

    const take = (batch: LiveBatch) => {
      setCount((before) => before + batch.events.length);
      const showing = view.take(batch);
      setStatus(batch.closed ? "closed" : showing ? "live" : "waiting");
    };

    const source = new EventSource(
      `/api/recordings/${encodeURIComponent(recordingId)}/live`,
    );
    source.addEventListener("start", (message) => {
      // The first answer, and the first one after the connection came back: begin again from it.
      view.reset();
      setCount(0);
      setDetail(null);
      take(JSON.parse((message as MessageEvent<string>).data) as LiveBatch);
    });
    source.addEventListener("events", (message) =>
      take(JSON.parse((message as MessageEvent<string>).data) as LiveBatch),
    );
    source.addEventListener("failure", (message) => {
      setDetail(
        (
          JSON.parse((message as MessageEvent<string>).data) as {
            error: string;
          }
        ).error,
      );
      setStatus("failed");
      source.close();
    });
    source.onerror = () => {
      if (source.readyState !== EventSource.CLOSED) setStatus("lost");
    };

    return () => {
      source.close();
      view.destroy();
    };
  }, [recordingId, width, height]);

  return (
    <div style={{ width }}>
      <div ref={target} style={{ width, minHeight: height }} />
      <p
        className="mt-3 flex items-center gap-2 text-xs text-slate-500"
        role="status"
      >
        <span
          className={`size-1.5 shrink-0 rounded-full ${status === "live" ? "animate-pulse bg-emerald-500" : status === "failed" || status === "lost" ? "bg-rose-500" : "bg-slate-300"}`}
        />
        <span>
          {STATUS_TEXT[status]}
          {detail ? `: ${detail}` : ""}
          {status === "live" || status === "closed"
            ? ` · ${count} rrweb events since this view opened`
            : ""}
        </span>
      </p>
    </div>
  );
}
