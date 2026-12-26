// rrweb's player, unmodified, for a whole recording: the sample replay and the
// visitor's own session once it has ended. It runs only in the browser, so it is
// loaded after the page is there.

import "rrweb-player/dist/style.css";

import { useEffect, useRef } from "react";

import { replayFontRules } from "../lib/replayFonts.ts";

export type ReplayEvent = { type: number; timestamp: number; data?: unknown };

interface PlayerInstance {
  goto: (offset: number, play?: boolean) => void;
  addEventListener: (
    event: string,
    handler: (params: unknown) => unknown,
  ) => void;
  $destroy: () => void;
}

/** The height of rrweb's controller, which sits under the replay. */
export const CONTROLLER_HEIGHT = 80;

export function ReplayPlayer({
  events,
  width,
  height,
  controls = false,
  loop = false,
  autoPlay = !controls,
}: {
  events: ReplayEvent[];
  width: number;
  height: number;
  controls?: boolean;
  loop?: boolean;
  /**
   * Whether the replay starts by itself. A replay with controls waits for the visitor, on its first
   * frame, unless this says otherwise: a recording made on the web begins with the page before the
   * app has drawn, which is empty.
   */
  autoPlay?: boolean;
}) {
  const target = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const element = target.current;
    if (!element || events.length === 0) return;
    let player: PlayerInstance | undefined;
    let cancelled = false;
    void import("rrweb-player").then(({ default: RRwebPlayer }) => {
      if (cancelled) return;
      player = new RRwebPlayer({
        target: element,
        props: {
          events: events as never,
          width,
          height,
          autoPlay,
          showController: controls,
          speedOption: [1, 2, 4],
          skipInactive: true,
          // A finger leaves no trail on a phone.
          mouseTail: false,
          // The fonts of the device the recording was made on.
          insertStyleRules: replayFontRules(window.location.origin),
        },
      }) as unknown as PlayerInstance;
      if (loop) {
        const mine = player;
        mine.addEventListener("finish", () => {
          if (!cancelled) mine.goto(0, true);
        });
      }
    });
    return () => {
      cancelled = true;
      player?.$destroy();
      element.replaceChildren();
    };
  }, [events, width, height, controls, loop, autoPlay]);

  return (
    <div
      ref={target}
      className="replay-host"
      style={{ width, height: height + (controls ? CONTROLLER_HEIGHT : 0) }}
    />
  );
}
