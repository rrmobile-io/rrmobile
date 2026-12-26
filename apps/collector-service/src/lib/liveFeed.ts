// The browser's end of GET /api/live: one connection that carries every
// recording that is receiving. The page of live devices opens it once and each
// device's view takes its own events from it.

import { lastCheckpoint } from "./live.ts";
import type { LiveBatch } from "./live.ts";
import type { RecordedEvent, RecordingMeta } from "./types.ts";

export type FeedStatus = "connecting" | "open" | "lost";

/** What one device's view is told. */
export interface FeedSink {
  /** The recording from its last checkpoint: empty the view and begin again from this. */
  start: (batch: LiveBatch) => void;
  events: (batch: LiveBatch) => void;
  /** The converter refused an event. Nothing more comes for this recording. */
  failure: (error: string) => void;
}

export interface LiveFeed {
  /** Gives [sink] the recording as it is now, then what arrives, until the answer is called. */
  subscribe: (recordingId: string, sink: FeedSink) => () => void;
  close: () => void;
}

// What the feed keeps of a recording: its events from the last checkpoint on. A view that
// is made after the events arrived, or made again, starts from them.
interface Kept {
  events: RecordedEvent[];
  closed: boolean;
  lead: number | null;
  error: string | null;
  sinks: Set<FeedSink>;
}

const FULL_SNAPSHOT = 2;

export function openLiveFeed(handlers: {
  onDevices: (devices: RecordingMeta[]) => void;
  onStatus: (status: FeedStatus) => void;
}): LiveFeed {
  const kept = new Map<string, Kept>();
  const of = (id: string): Kept => {
    let one = kept.get(id);
    if (!one) {
      one = {
        events: [],
        closed: false,
        lead: null,
        error: null,
        sinks: new Set(),
      };
      kept.set(id, one);
    }
    return one;
  };

  const keep = (one: Kept, batch: LiveBatch) => {
    one.events.push(...batch.events);
    one.closed = batch.closed;
    if (batch.lead !== null)
      one.lead =
        one.lead === null ? batch.lead : Math.max(one.lead, batch.lead);
    // A new full snapshot is a new checkpoint. What came before it is not needed again.
    if (batch.events.some((event) => event.type === FULL_SNAPSHOT)) {
      one.events = one.events.slice(lastCheckpoint(one.events));
    }
  };

  const source = new EventSource("/api/live");
  const read = <T>(message: Event) =>
    JSON.parse((message as MessageEvent<string>).data) as T;

  source.onopen = () => handlers.onStatus("open");
  source.onerror = () => {
    if (source.readyState !== EventSource.CLOSED) handlers.onStatus("lost");
  };
  source.addEventListener("devices", (message) => {
    const { devices } = read<{ devices: RecordingMeta[] }>(message);
    // A recording that left the list is idle. If it comes back, it comes with a new start.
    const listed = new Set(devices.map((device) => device.id));
    for (const [id, one] of kept)
      if (!listed.has(id) && !one.sinks.size) kept.delete(id);
    handlers.onDevices(devices);
  });
  source.addEventListener("start", (message) => {
    const { id, ...batch } = read<LiveBatch & { id: string }>(message);
    const one = of(id);
    one.events = [];
    one.lead = null;
    one.error = null;
    keep(one, batch);
    for (const sink of one.sinks) sink.start(batch);
  });
  source.addEventListener("events", (message) => {
    const { id, ...batch } = read<LiveBatch & { id: string }>(message);
    const one = of(id);
    keep(one, batch);
    for (const sink of one.sinks) sink.events(batch);
  });
  source.addEventListener("failure", (message) => {
    const { id, error } = read<{ id: string; error: string }>(message);
    const one = of(id);
    one.error = error;
    for (const sink of one.sinks) sink.failure(error);
  });

  return {
    subscribe(recordingId, sink) {
      const one = of(recordingId);
      one.sinks.add(sink);
      if (one.events.length)
        sink.start({
          events: one.events.slice(),
          closed: one.closed,
          lead: one.lead,
        });
      if (one.error !== null) sink.failure(one.error);
      return () => void one.sinks.delete(sink);
    },
    close() {
      source.close();
      kept.clear();
    },
  };
}
