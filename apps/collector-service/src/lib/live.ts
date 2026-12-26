// What the live views share: when a recording counts as receiving, where a
// view that opens in the middle of a recording starts, and the shape of what
// the service sends them. No server code, so it is safe on both sides.

import type { RecordedEvent, RecordingMeta } from "./types.ts";

/** A recording is receiving when it got events this recently and was not closed. After that its device is idle. */
export const RECEIVING_MS = 30_000;

export const isReceiving = (
  recording: RecordingMeta,
  now: number = Date.now(),
): boolean => !recording.closed && now - recording.updatedAt < RECEIVING_MS;

/** rrweb events for a live view, as the service sends them. */
export interface LiveBatch {
  events: RecordedEvent[];
  /** True when the app paused or stopped the recording. */
  closed: boolean;
  /** The newest event's time minus the time the service stored it, or null when there is no event. */
  lead: number | null;
}

const META = 4;
const FULL_SNAPSHOT = 2;

/**
 * Where a page that opens in the middle of a recording starts: the last full
 * snapshot, with the meta event in front of it. Everything before that is
 * history the page does not need to draw the screen as it is now.
 * 0 when there is no full snapshot yet.
 */
export function lastCheckpoint(events: RecordedEvent[]): number {
  for (let index = events.length - 1; index >= 0; index -= 1) {
    if (events[index]?.type !== FULL_SNAPSHOT) continue;
    return events[index - 1]?.type === META ? index - 1 : index;
  }
  return 0;
}
