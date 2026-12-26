import { LoaderCircle } from "lucide-react";
import { useEffect, useState } from "react";

import { demoSeconds } from "../../lib/demos.ts";
import { collectorUrl } from "../../site.config.ts";
import type { PlatformSlug } from "../../site.config.ts";
import { LivePlayer } from "../LivePlayer.tsx";
import { PhoneFrame } from "../PhoneFrame.tsx";
import type { PhoneSize } from "../PhoneFrame.tsx";
import { PlatformMark } from "../PlatformMark.tsx";
import { CONTROLLER_HEIGHT, ReplayPlayer } from "../ReplayPlayer.tsx";
import type { ReplayEvent } from "../ReplayPlayer.tsx";
import type { State } from "./state.ts";

export function useSampleReplay(url: string | null): ReplayEvent[] | null {
  const [events, setEvents] = useState<ReplayEvent[] | null>(null);
  useEffect(() => {
    if (!url) return;
    let cancelled = false;
    fetch(url)
      .then((response) =>
        response.ok ? (response.json() as Promise<ReplayEvent[]>) : null,
      )
      .then((loaded) => {
        if (!cancelled) setEvents(loaded);
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [url]);
  return events;
}

function useSeconds(until: number | null): number {
  const [now, setNow] = useState(() => Date.now());
  // A new end starts from this moment, not from the last tick, which may be long ago.
  const [counted, setCounted] = useState(until);
  if (counted !== until) {
    setCounted(until);
    // eslint-disable-next-line react-hooks/purity -- only when the end changes, and never twice for one end
    setNow(Date.now());
  }
  useEffect(() => {
    if (until === null) return;
    const timer = window.setInterval(() => setNow(Date.now()), 250);
    return () => window.clearInterval(timer);
  }, [until]);
  return until === null ? 0 : Math.max(0, Math.ceil((until - now) / 1000));
}

/** The time left as the live badge shows it: "24s", and "1:24" in a demo longer than a minute. */
function timeLeft(seconds: number, web: boolean): string {
  if (demoSeconds(web) <= 60) return `${seconds}s`;
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;
}

/** The replay's screen. `slug` names the platform when its app has no sample replay: the screen then waits for Start. */
export function Screen({
  state,
  sample,
  slug,
  phone,
  web = false,
  callbacks,
}: {
  state: State;
  sample: ReplayEvent[] | null;
  slug: PlatformSlug | null;
  phone: PhoneSize;
  /** The app runs in a frame of the page, not on a phone. */
  web?: boolean;
  callbacks: Parameters<typeof LivePlayer>[0]["callbacks"];
}) {
  const seconds = useSeconds(state.kind === "live" ? state.endsAt : null);

  if (state.kind === "starting" || state.kind === "live") {
    return (
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        inset={phone.inset}
        label={
          state.kind === "live"
            ? "Your session, replayed live"
            : web
              ? "Waiting for the app"
              : "Waiting for your phone"
        }
        overlay={
          state.kind === "starting" ? (
            <div className="flex flex-col items-center gap-3 px-6 text-center text-sm text-slate-600">
              <LoaderCircle
                className="size-7 animate-spin text-brand-600"
                aria-hidden
              />
              {web ? "Starting the app…" : "Starting the phone…"}
            </div>
          ) : (
            <span className="absolute top-8 right-3 flex items-center gap-1.5 rounded-full bg-rose-600 px-2.5 py-1 text-[11px] font-semibold tracking-wide text-white shadow">
              <span
                className="size-1.5 animate-pulse rounded-full bg-white"
                aria-hidden
              />
              LIVE · {timeLeft(seconds, Boolean(web))}
            </span>
          )
        }
      >
        <LivePlayer
          streamUrl={`${collectorUrl}/demo/${state.token}/live`}
          width={phone.width}
          height={phone.height}
          callbacks={callbacks}
        />
      </PhoneFrame>
    );
  }

  if (state.kind === "ended")
    return <EndedReplay token={state.token} phone={phone} web={web} />;

  if (slug) {
    return (
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        inset={phone.inset}
        label="Your replay plays here"
      >
        <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
          <PlatformMark slug={slug} className="size-16 rounded-2xl text-xl" />
          <p className="text-sm text-slate-600">
            Press Start, and your session replays here.
          </p>
        </div>
      </PhoneFrame>
    );
  }

  return (
    <PhoneFrame
      width={phone.width}
      height={phone.height}
      inset={phone.inset}
      label="A sample replay, recorded with the same app"
    >
      {sample ? (
        <ReplayPlayer
          events={sample}
          width={phone.width}
          height={phone.height}
          loop
        />
      ) : (
        <div className="flex size-full items-center justify-center">
          <LoaderCircle
            className="size-6 animate-spin text-brand-600"
            aria-hidden
          />
        </div>
      )}
    </PhoneFrame>
  );
}

/** The whole recording, once the demo has ended. One made on the web starts by itself: its first frame is the page before the app drew. */
function EndedReplay({
  token,
  phone,
  web,
}: {
  token: string;
  phone: PhoneSize;
  web: boolean;
}) {
  const [events, setEvents] = useState<ReplayEvent[] | null>(null);
  const [failed, setFailed] = useState(false);
  useEffect(() => {
    let cancelled = false;
    fetch(`${collectorUrl}/demo/${token}`)
      .then((response) =>
        response.ok
          ? (response.json() as Promise<{ events: ReplayEvent[] }>)
          : Promise.reject(new Error(String(response.status))),
      )
      .then((body) => {
        if (!cancelled) setEvents(body.events);
      })
      .catch(() => {
        if (!cancelled) setFailed(true);
      });
    return () => {
      cancelled = true;
    };
  }, [token]);

  return (
    <PhoneFrame
      width={phone.width}
      height={phone.height}
      inset={phone.inset}
      extra={CONTROLLER_HEIGHT}
      label="Your whole session"
    >
      {events ? (
        <ReplayPlayer
          events={events}
          width={phone.width}
          height={phone.height}
          controls
          autoPlay={web}
        />
      ) : (
        <div className="flex size-full items-center justify-center px-6 text-center text-sm text-slate-600">
          {failed ? (
            "Your replay could not be loaded."
          ) : (
            <LoaderCircle
              className="size-6 animate-spin text-brand-600"
              aria-hidden
            />
          )}
        </div>
      )}
    </PhoneFrame>
  );
}
