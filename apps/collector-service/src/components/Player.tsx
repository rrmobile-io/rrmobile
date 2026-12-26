// The rrweb player, unmodified. It is a browser-only component, so it is
// loaded after the page is in the browser.

import "rrweb-player/dist/style.css";

import { useEffect, useRef } from "react";
import type { RefObject } from "react";

import { replayFontRules } from "../lib/replayFonts.ts";
import type { RecordedEvent } from "../lib/types.ts";

export interface PlayerControls {
  /** Jumps to a time, in milliseconds since the start of the recording. The player shows the screen just before an event at exactly that time. */
  goto: (offset: number) => void;
}

interface PlayerInstance {
  goto: (offset: number, play?: boolean) => void;
  pause: () => void;
  $destroy: () => void;
}

/** The tallest the replay is drawn. A phone screen is scaled down to fit. */
const MAX_HEIGHT = 640;
const MAX_WIDTH = 720;

/** The size a replay is drawn at: the recording's window, scaled down to fit [max]. */
export function playerSize(
  viewport: { width: number; height: number } | null,
  max: { width: number; height: number } = {
    width: MAX_WIDTH,
    height: MAX_HEIGHT,
  },
) {
  const width = viewport?.width || 390;
  const height = viewport?.height || 844;
  const scale = Math.min(1, max.height / height, max.width / width);
  return {
    width: Math.round(width * scale),
    height: Math.round(height * scale),
  };
}

export function Player({
  events,
  viewport,
  controls,
}: {
  events: RecordedEvent[];
  viewport: { width: number; height: number } | null;
  controls: RefObject<PlayerControls | null>;
}) {
  const target = useRef<HTMLDivElement>(null);
  const { width, height } = playerSize(viewport);

  useEffect(() => {
    const element = target.current;
    if (!element) return;
    let player: PlayerInstance | undefined;
    let cancelled = false;
    void import("rrweb-player").then(({ default: RRwebPlayer }) => {
      if (cancelled) return;
      player = new RRwebPlayer({
        target: element,
        props: {
          // The player's own type for an event comes from rrweb's packages.
          events: events as never,
          width,
          height,
          autoPlay: false,
          showController: true,
          speedOption: [1, 2, 4, 8],
          // A finger leaves no trail on a phone.
          mouseTail: false,
          // The fonts of the device the recording was made on, where the replay has them.
          insertStyleRules: replayFontRules(window.location.origin),
        },
      }) as unknown as PlayerInstance;
      controls.current = { goto: (offset) => player?.goto(offset, false) };
    });
    return () => {
      cancelled = true;
      controls.current = null;
      player?.pause();
      player?.$destroy();
      element.replaceChildren();
    };
  }, [events, width, height, controls]);

  return <div ref={target} style={{ width, minHeight: height + 80 }} />;
}
