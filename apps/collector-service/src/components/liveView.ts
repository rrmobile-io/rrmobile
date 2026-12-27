// The rrweb player in its live mode, unmodified, in an element of the page.
// rrweb's replayer takes `liveMode`, `startLive` and `addEvent` for this; a
// component only hands it the events the service sends while a recording arrives.

import "rrweb-player/dist/style.css";

import type { LiveBatch } from "../lib/live.ts";
import { replayFontRules } from "../lib/replayFonts.ts";
import type { RecordedEvent } from "../lib/types.ts";

interface LivePlayerInstance {
  addEvent: (event: never) => void;
  addEventListener: (
    event: string,
    handler: (params: unknown) => unknown,
  ) => void;
  getReplayer: () => { startLive: (baselineTime?: number) => void };
  $destroy: () => void;
}

/**
 * How far behind the app the live view plays, in milliseconds. rrweb shows an
 * event when the event's own time has come, so the view runs a little behind:
 * an event that arrives after its time is shown at once, and a run of them
 * loses its rhythm. Over the WebSocket an event takes well under 100 ms to
 * arrive. Events that come by POST are up to 5 seconds old; they are shown as
 * they arrive, a batch at a time.
 */
const BEHIND_MS = 500;

const FULL_SNAPSHOT = 2;

export interface LiveView {
  /**
   * Takes the next events of the recording. True when the view shows the
   * screen or is about to, false while it waits for the first full snapshot.
   */
  take: (batch: LiveBatch) => boolean;
  /** Empties the view, for a recording that is sent again from its last checkpoint. */
  reset: () => void;
  /** Empties the view for good. */
  destroy: () => void;
}

/** Makes a live view in [element], drawn [width] by [height] pixels. */
export function createLiveView(
  element: HTMLElement,
  { width, height }: { width: number; height: number },
): LiveView {
  let gone = false;
  // Set once the player has built its first full snapshot. Until then events wait.
  let player: LivePlayerInstance | undefined;
  let created: LivePlayerInstance | undefined;
  // Events that arrived before the player could take them: before the first full snapshot,
  // while the player's code loads, or while the player builds that snapshot.
  let waiting: RecordedEvent[] = [];
  let starting = false;
  // How far the device's clock is ahead of this one, as far as the batches so far tell.
  // Each batch gives a value that is too low by the time it took to arrive, so the highest is the best.
  let lead: number | null = null;

  const reset = () => {
    created?.$destroy();
    created = undefined;
    player = undefined;
    waiting = [];
    starting = false;
    lead = null;
    element.replaceChildren();
  };

  // The player starts from a full snapshot, with the meta event in front of it when there is one.
  const start = () => {
    if (starting) return;
    const snapshot = waiting.findIndex((event) => event.type === FULL_SNAPSHOT);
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
          // The replayer's virtual DOM is for jumping to another time: events in the past
          // go into it and are drawn at the end of the jump. A live view never jumps, and
          // an event that arrives late would stay in it unseen. With this off, every
          // event is applied to the page itself.
          useVirtualDom: false,
          autoPlay: false,
          // The controller is a timeline, and a live view has none.
          showController: false,
          width,
          height,
          // A finger leaves no trail on a phone.
          mouseTail: false,
          // By default the replayer focuses its own copy of each field the app focuses, which
          // takes the keyboard from whoever is typing: in the page, or in an app that runs in it.
          triggerFocus: false,
          // The fonts of the device the recording was made on, where the replay has them.
          insertStyleRules: replayFontRules(window.location.origin),
        },
      }) as unknown as LivePlayerInstance;
      created = mine;
      // The replayer builds its first full snapshot a moment after it is made. An event
      // added before that would be applied to an empty page and lost.
      mine.addEventListener("fullsnapshot-rebuilded", () => {
        if (gone || created !== mine || player === mine) return;
        player = mine;
        starting = false;
        const late = waiting;
        waiting = [];
        for (const event of late) mine.addEvent(event as never);
      });
      // rrweb's baseline is a time on the clock the events were stamped with: the device's.
      mine.getReplayer().startLive(Date.now() + (lead ?? 0) - BEHIND_MS);
    });
  };

  return {
    take(batch) {
      if (gone) return false;
      if (batch.lead !== null)
        lead = lead === null ? batch.lead : Math.max(lead, batch.lead);
      if (player) {
        for (const event of batch.events) player.addEvent(event as never);
      } else {
        waiting.push(...batch.events);
        start();
      }
      return Boolean(player) || starting;
    },
    reset,
    destroy() {
      gone = true;
      reset();
    },
  };
}
