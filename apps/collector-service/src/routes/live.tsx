import { Link, createFileRoute } from "@tanstack/react-router";
import { MonitorSmartphone } from "lucide-react";
import { useEffect, useRef, useState } from "react";

import { createLiveView } from "../components/liveView.ts";
import { playerSize } from "../components/Player.tsx";
import { RECEIVING_MS } from "../lib/live.ts";
import { openLiveFeed } from "../lib/liveFeed.ts";
import type { FeedStatus, LiveFeed } from "../lib/liveFeed.ts";
import type { RecordingMeta } from "../lib/types.ts";

export const Route = createFileRoute("/live")({
  head: () => ({ meta: [{ title: "Live devices · rrmobile local replay" }] }),
  component: LiveDevicesPage,
});

/**
 * The size rrweb's player draws a device's screen at, at most. The card then scales that
 * drawing to its own width, so a card that changes size does not make its player again.
 */
const DRAWN_MAX = { width: 320, height: 4000 };

const FEED_TEXT: Record<FeedStatus, string> = {
  connecting: "connecting",
  open: "updates by itself",
  lost: "connection lost, trying again",
};

function LiveDevicesPage() {
  const [devices, setDevices] = useState<RecordingMeta[]>([]);
  const [status, setStatus] = useState<FeedStatus>("connecting");
  const [feed, setFeed] = useState<LiveFeed | null>(null);

  // One connection for the whole page. It is made in the browser only.
  useEffect(() => {
    const opened = openLiveFeed({ onDevices: setDevices, onStatus: setStatus });
    // eslint-disable-next-line react-hooks/set-state-in-effect -- the feed is a connection, which only an effect can open and close
    setFeed(opened);
    return () => {
      opened.close();
      setFeed(null);
      setDevices([]);
      setStatus("connecting");
    };
  }, []);

  return (
    <div>
      <div className="flex items-baseline justify-between">
        <h1 className="text-xl font-semibold tracking-tight">Live devices</h1>
        <p
          className="flex items-center gap-2 text-sm text-slate-500"
          role="status"
        >
          <span
            className={`size-1.5 rounded-full ${status === "open" ? "bg-emerald-500" : status === "lost" ? "bg-rose-500" : "bg-slate-300"}`}
          />
          {devices.length} {devices.length === 1 ? "device" : "devices"}{" "}
          receiving · {FEED_TEXT[status]}
        </p>
      </div>
      {feed && devices.length ? (
        <ul className="mt-4 grid grid-cols-[repeat(auto-fill,minmax(14rem,1fr))] gap-4">
          {devices.map((device) => (
            <li key={device.id}>
              <DeviceCard device={device} feed={feed} />
            </li>
          ))}
        </ul>
      ) : (
        <EmptyState connecting={status === "connecting"} />
      )}
    </div>
  );
}

function DeviceCard({
  device,
  feed,
}: {
  device: RecordingMeta;
  feed: LiveFeed;
}) {
  const info = device.rrmobile ?? {};
  // The app's name as its uploader sent it, then what the recorder says. The same word is said once.
  const names = [device.recordingMeta.app, info.platform, info.os, info.toolkit]
    .filter(Boolean)
    .map(String);
  const title = [...new Set(names)].join(" · ") || "unknown app";
  const version = [
    info.appVersion && `app ${String(info.appVersion)}`,
    info.osVersion && `OS ${String(info.osVersion)}`,
  ]
    .filter(Boolean)
    .join(" · ");
  const screen = device.screens[device.screens.length - 1];
  return (
    <article className="relative flex h-full flex-col rounded-xl border border-slate-200 bg-white shadow-sm hover:border-indigo-300">
      <header className="flex items-start gap-2 border-b border-slate-100 px-3 py-2.5">
        <span
          className="mt-1.5 size-1.5 shrink-0 animate-pulse rounded-full bg-emerald-500"
          aria-hidden
        />
        <div className="min-w-0">
          <Link
            to="/sessions/$recordingId"
            params={{ recordingId: device.id }}
            className="block truncate text-sm font-medium text-slate-900 after:absolute after:inset-0"
            title={`Open recording ${device.id}`}
          >
            {title}
          </Link>
          <p className="truncate text-xs text-slate-500">
            {version || "no version sent"}
          </p>
        </div>
      </header>
      <div className="flex flex-1 items-center bg-slate-50">
        <DeviceScreen
          recordingId={device.id}
          viewport={device.viewport}
          feed={feed}
        />
      </div>
      <footer className="flex items-baseline justify-between gap-3 border-t border-slate-100 px-3 py-2 text-xs text-slate-500">
        <span className="min-w-0 truncate" title={screen}>
          {screen ?? "no screen name"}
        </span>
        <span className="shrink-0 tabular-nums">
          {device.eventCount} events
        </span>
      </footer>
    </article>
  );
}

type ScreenStatus = "waiting" | "live" | "failed";

/** One device's screen: rrweb's player in its live mode, fed from the page's connection. */
function DeviceScreen({
  recordingId,
  viewport,
  feed,
}: {
  recordingId: string;
  viewport: { width: number; height: number } | null;
  feed: LiveFeed;
}) {
  const frame = useRef<HTMLDivElement>(null);
  const target = useRef<HTMLDivElement>(null);
  const [status, setStatus] = useState<ScreenStatus>("waiting");
  const [detail, setDetail] = useState<string | null>(null);
  const { width, height } = playerSize(viewport, DRAWN_MAX);
  // How wide the card is. The screen fills it, edge to edge.
  const [room, setRoom] = useState<number | null>(null);

  useEffect(() => {
    const element = frame.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) => {
      if (entry) setRoom(entry.contentRect.width);
    });
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    const element = target.current;
    if (!element) return;
    const view = createLiveView(element, { width, height });
    const stop = feed.subscribe(recordingId, {
      start: (batch) => {
        view.reset();
        setDetail(null);
        setStatus(view.take(batch) ? "live" : "waiting");
      },
      events: (batch) => setStatus(view.take(batch) ? "live" : "waiting"),
      failure: (error) => {
        setDetail(error);
        setStatus("failed");
      },
    });
    return () => {
      stop();
      view.destroy();
      setStatus("waiting");
    };
  }, [feed, recordingId, width, height]);

  return (
    // The replay is to look at. A click goes through it to the card, which opens the recording.
    // The frame is as wide as the card and keeps the shape of the device's window.
    <div
      ref={frame}
      className="pointer-events-none relative w-full overflow-hidden bg-white"
      style={{ aspectRatio: `${width} / ${height}` }}
    >
      <div
        ref={target}
        className="origin-top-left"
        style={{
          width,
          height,
          transform: room === null ? undefined : `scale(${room / width})`,
        }}
      />
      {status !== "live" && (
        <p
          className="absolute inset-0 flex items-center justify-center px-4 text-center text-xs text-slate-500"
          role="status"
        >
          {status === "failed"
            ? `The converter refused an event: ${detail ?? ""}`
            : "Waiting for the first full snapshot"}
        </p>
      )}
    </div>
  );
}

function EmptyState({ connecting }: { connecting: boolean }) {
  return (
    <div className="mt-4 rounded-xl border border-dashed border-slate-300 bg-white px-8 py-12 text-center">
      <MonitorSmartphone
        className="mx-auto size-8 text-slate-400"
        aria-hidden
      />
      <p className="mt-3 font-medium">
        {connecting ? "Looking for devices" : "No device is sending right now"}
      </p>
      <p className="mx-auto mt-1 max-w-xl text-sm text-slate-500">
        A device appears here with its screen as soon as its events arrive. It
        leaves when it has sent nothing for {RECEIVING_MS / 1000} seconds, or
        when its app pauses or stops the recording. Every recording stays in the{" "}
        <Link to="/" className="text-indigo-600 hover:underline">
          list of recordings
        </Link>
        .
      </p>
    </div>
  );
}
