// rrweb's player in its live mode, unmodified, fed by the collector's demo
// stream. It follows the steps of the collector service's live view in the
// site's own code: live
// mode, no virtual DOM, no controller, `startLive` with the stream's `lead`, and
// no event added before the first full snapshot is built.

import "rrweb-player/dist/style.css";

import { useEffect, useLayoutEffect, useRef } from "react";

import { replayFontRules } from "../lib/replayFonts.ts";
import type { ReplayEvent } from "./ReplayPlayer.tsx";

interface LivePlayerInstance {
  addEvent: (event: never) => void;
  addEventListener: (
    event: string,
    handler: (params: unknown) => unknown,
  ) => void;
  getReplayer: () => { startLive: (baselineTime?: number) => void };
  $destroy: () => void;
}

interface Batch {
  events: ReplayEvent[];
  closed: boolean;
  /** The newest event's time minus the time the collector stored it, or null. */
  lead: number | null;
}

/** How far behind the app the live view plays, in milliseconds. */
const BEHIND_MS = 500;

const FULL_SNAPSHOT = 2;

export interface LiveCallbacks {
  /** The first events of the recording arrived: the phone is running. */
  onFirstEvents: () => void;
  /** The app closed the recording. */
  onClosed: () => void;
  /** The collector gave up: no recording arrived, or an event could not be converted. */
  onFailure: (error: string) => void;
  /**
   * The collector did not open the stream at all: it answers so when too many demos are open,
   * from this visitor's network or in all. The browser tells no more than that it was refused.
   */
  onRefused: () => void;
}

export function LivePlayer({
  streamUrl,
  width,
  height,
  callbacks,
}: {
  streamUrl: string;
  width: number;
  height: number;
  callbacks: LiveCallbacks;
}) {
  const target = useRef<HTMLDivElement>(null);
  // The latest callbacks, so a new render does not reopen the stream.
  const latest = useRef(callbacks);
  useLayoutEffect(() => {
    latest.current = callbacks;
  });

  useEffect(() => {
    const element = target.current;
    if (!element) return;
    let gone = false;
    let player: LivePlayerInstance | undefined;
    let created: LivePlayerInstance | undefined;
    let waiting: ReplayEvent[] = [];
    let starting = false;
    let lead: number | null = null;
    let seenEvents = false;

    const reset = () => {
      created?.$destroy();
      created = undefined;
      player = undefined;
      waiting = [];
      starting = false;
      lead = null;
      element.replaceChildren();
    };

    const start = () => {
      if (starting) return;
      const snapshot = waiting.findIndex(
        (event) => event.type === FULL_SNAPSHOT,
      );
      if (snapshot < 0) return;
      starting = true;
      void import("rrweb-player").then(({ default: RRwebPlayer }) => {
        if (gone || !starting) return;
        const first = waiting.slice(0, snapshot + 1);
        waiting = waiting.slice(snapshot + 1);
        const mine = new RRwebPlayer({
          target: element,
          props: {
            events: first as never,
            liveMode: true,
            useVirtualDom: false,
            autoPlay: false,
            showController: false,
            width,
            height,
            mouseTail: false,
            // The visitor types in the app beside the replay, so the replay must not take the
            // keyboard: by default it focuses its own copy of each field the app focuses.
            triggerFocus: false,
            insertStyleRules: replayFontRules(window.location.origin),
          },
        }) as unknown as LivePlayerInstance;
        created = mine;
        mine.addEventListener("fullsnapshot-rebuilded", () => {
          if (gone || created !== mine || player === mine) return;
          player = mine;
          starting = false;
          const late = waiting;
          waiting = [];
          for (const event of late) mine.addEvent(event as never);
        });
        // rrweb's baseline is a time on the clock the events were stamped with: the phone's.
        mine.getReplayer().startLive(Date.now() + (lead ?? 0) - BEHIND_MS);
      });
    };

    const take = (batch: Batch) => {
      if (batch.lead !== null)
        lead = lead === null ? batch.lead : Math.max(lead, batch.lead);
      if (batch.events.length > 0 && !seenEvents) {
        seenEvents = true;
        latest.current.onFirstEvents();
      }
      if (player) {
        for (const event of batch.events) player.addEvent(event as never);
      } else {
        waiting.push(...batch.events);
        start();
      }
      if (batch.closed) latest.current.onClosed();
    };

    const source = new EventSource(streamUrl);
    source.addEventListener("start", (message) => {
      // The first answer, after a reconnection, or for a newer recording with the same token.
      reset();
      take(JSON.parse((message as MessageEvent<string>).data) as Batch);
    });
    source.addEventListener("events", (message) =>
      take(JSON.parse((message as MessageEvent<string>).data) as Batch),
    );
    source.addEventListener("failure", (message) => {
      source.close();
      latest.current.onFailure(
        (
          JSON.parse((message as MessageEvent<string>).data) as {
            error: string;
          }
        ).error,
      );
    });
    // A stream that drops is opened again by the browser, and is "connecting" meanwhile. Closed
    // here means the collector answered with something other than a stream, and no retry follows.
    source.addEventListener("error", () => {
      if (source.readyState === EventSource.CLOSED) latest.current.onRefused();
    });

    return () => {
      gone = true;
      source.close();
      reset();
    };
  }, [streamUrl, width, height]);

  return <div ref={target} className="replay-host" style={{ width, height }} />;
}
