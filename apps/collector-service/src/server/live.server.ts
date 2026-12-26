// The live views: send recordings to a page while they are still arriving, as
// server-sent events. One stream carries one recording, for its own page; the
// other carries every recording that is receiving, for the page of live devices.
//
// The page gives the events to rrweb's player, which has a live mode of its
// own. Nothing here replays anything; this only carries events to the page.

import { ConvertError } from "@rrmobile/convert";

import { isReceiving, lastCheckpoint } from "../lib/live.ts";
import type { RecordedEvent, RecordingMeta } from "../lib/types.ts";
import { ReplayReader } from "./convert.server.ts";
import {
  isRecordingId,
  receivingRecordings,
  watchAll,
  watchEvents,
} from "./storage.server.ts";

const KEEP_ALIVE_MS = 15_000;
/** How often the stream of every device looks for a device that went idle, and sends changed summaries. */
const DEVICES_TICK_MS = 1000;

const STREAM_HEADERS = {
  "Content-Type": "text/event-stream; charset=utf-8",
  "Cache-Control": "no-cache, no-transform",
  "X-Accel-Buffering": "no",
};

/** The newest event's time minus the time the service stored it, or null when there is no event. */
function leadOf(events: RecordedEvent[], meta: RecordingMeta): number | null {
  const newest = events.reduce(
    (latest, event) => Math.max(latest, event.timestamp),
    -Infinity,
  );
  return Number.isFinite(newest) ? newest - meta.updatedAt : null;
}

/**
 * GET /api/recordings/{id}/live. The answer never ends by itself. It carries:
 *
 * - `start`, once: `{ events, closed, lead }`, the rrweb events from the last checkpoint on
 * - `events`, for every batch that is stored after that: `{ events, closed, lead }`
 * - `failure`, once, when the converter refuses an event: `{ error }`; the stream ends
 *
 * One reader reads the recording from its first event, so what it sends
 * later fits what it sent before. A recording that rrweb made itself is sent
 * as it is.
 *
 * `lead` is the newest event's time minus the time the service stored it, in
 * milliseconds, or null when there is no event. It is how far the device's
 * clock is ahead of the service's, less the time the event took to get here.
 * The page needs it because rrweb shows an event at the event's own time.
 */
export async function liveStream(
  request: Request,
  recordingId: string,
): Promise<Response> {
  if (!isRecordingId(recordingId))
    return Response.json(
      { ok: false, error: "There is no such recording." },
      { status: 404 },
    );

  const encoder = new TextEncoder();
  const reader = new ReplayReader();
  const convert = (events: RecordedEvent[]): RecordedEvent[] =>
    reader.read(events);

  let controller: ReadableStreamDefaultController<Uint8Array> | null = null;
  let stopWatching = () => undefined as void;
  let keepAlive: ReturnType<typeof setInterval> | undefined;

  const end = () => {
    stopWatching();
    clearInterval(keepAlive);
    try {
      controller?.close();
    } catch {
      // Already closed by the page.
    }
    controller = null;
  };
  const write = (text: string) => {
    try {
      controller?.enqueue(encoder.encode(text));
    } catch {
      end();
    }
  };
  const send = (name: string, data: unknown) =>
    write(`event: ${name}\ndata: ${JSON.stringify(data)}\n\n`);
  const sendConverted = (
    name: string,
    events: RecordedEvent[],
    meta: { closed: boolean; lead: number | null },
    from: (converted: RecordedEvent[]) => number,
  ) => {
    let converted: RecordedEvent[];
    try {
      converted = convert(events);
    } catch (error) {
      if (!(error instanceof ConvertError)) throw error;
      send("failure", { error: error.message });
      end();
      return;
    }
    send(name, { events: converted.slice(from(converted)), ...meta });
  };

  const watched = await watchEvents(recordingId, (events, meta) => {
    sendConverted(
      "events",
      events,
      { closed: meta.closed, lead: leadOf(events, meta) },
      () => 0,
    );
  });
  if (!watched.events)
    return Response.json(
      { ok: false, error: "There is no such recording." },
      { status: 404 },
    );
  stopWatching = watched.stop;
  const history = watched.events;
  const stored = watched.meta;
  const start = {
    closed: stored?.closed ?? false,
    lead:
      stored && stored.lastEventAt !== null
        ? stored.lastEventAt - stored.updatedAt
        : null,
  };

  const stream = new ReadableStream<Uint8Array>({
    start(streamController) {
      controller = streamController;
      sendConverted("start", history, start, lastCheckpoint);
      // A comment line now and then keeps the connection from being closed as idle.
      keepAlive = setInterval(() => write(": keep-alive\n\n"), KEEP_ALIVE_MS);
    },
    cancel: end,
  });
  request.signal.addEventListener("abort", end);

  return new Response(stream, { headers: STREAM_HEADERS });
}

/**
 * GET /api/live. Every recording that is receiving, in one answer that never
 * ends by itself. A page can hold only a few connections to one address, so
 * the page of live devices reads all of them from this one. It carries:
 *
 * - `devices`: `{ devices }`, the summaries of the recordings that are
 *   receiving, newest first. Sent at the start, when a recording joins or
 *   leaves, and about once a second while a summary changes.
 * - `start`, once for a recording after it joined: `{ id, events, closed, lead }`,
 *   its rrweb events from the last checkpoint on
 * - `events`, for every batch that is stored after that: `{ id, events, closed, lead }`
 * - `failure`, when the converter refuses an event of a recording: `{ id, error }`.
 *   Nothing more is sent for that recording; the others carry on.
 *
 * A recording leaves when it is closed or has got nothing for half a minute:
 * its device is idle. It joins again, with a new `start`, when events arrive.
 */
export function devicesStream(request: Request): Response {
  const encoder = new TextEncoder();
  interface Followed {
    stop: () => void;
    /** True once `start` was sent, or will never be: the recording is in the list of devices then. */
    listed: boolean;
    /** Batches that were stored before `start` was sent. */
    early: { events: RecordedEvent[]; meta: RecordingMeta }[] | null;
    /** True when nothing more is sent for it: the converter refused an event, or it has no events to read. */
    dead: boolean;
  }
  const followed = new Map<string, Followed>();

  let controller: ReadableStreamDefaultController<Uint8Array> | null = null;
  let stopWatching = () => undefined as void;
  let tick: ReturnType<typeof setInterval> | undefined;
  let keepAlive: ReturnType<typeof setInterval> | undefined;
  let ended = false;
  let sentDevices = "";

  const end = () => {
    if (ended) return;
    ended = true;
    stopWatching();
    clearInterval(tick);
    clearInterval(keepAlive);
    for (const one of followed.values()) one.stop();
    followed.clear();
    try {
      controller?.close();
    } catch {
      // Already closed by the page.
    }
    controller = null;
  };
  const write = (text: string) => {
    try {
      controller?.enqueue(encoder.encode(text));
    } catch {
      end();
    }
  };
  const send = (name: string, data: unknown) =>
    write(`event: ${name}\ndata: ${JSON.stringify(data)}\n\n`);

  const sendDevices = () => {
    // While a recording is still being read, the list waits for it: it is sent when the recording
    // is listed. A page that opens with devices receiving never sees an empty list first.
    for (const one of followed.values()) if (!one.listed) return;
    const devices = receivingRecordings().filter((meta) =>
      followed.has(meta.id),
    );
    const text = JSON.stringify({ devices });
    if (text === sentDevices) return;
    sentDevices = text;
    write(`event: devices\ndata: ${text}\n\n`);
  };

  const unfollow = (id: string) => {
    const one = followed.get(id);
    if (!one) return;
    one.stop();
    followed.delete(id);
  };

  const follow = (id: string) => {
    if (ended || followed.has(id)) return;
    const one: Followed = {
      stop: () => undefined,
      listed: false,
      early: [],
      dead: false,
    };
    followed.set(id, one);
    const reader = new ReplayReader();
    const sendConverted = (
      name: string,
      events: RecordedEvent[],
      meta: RecordingMeta,
      lead: number | null,
      checkpoint: boolean,
    ) => {
      if (one.dead || followed.get(id) !== one) return;
      let converted: RecordedEvent[];
      try {
        converted = reader.read(events);
      } catch (error) {
        if (!(error instanceof ConvertError)) throw error;
        one.dead = true;
        one.stop();
        send("failure", { id, error: error.message });
        return;
      }
      send(name, {
        id,
        events: checkpoint
          ? converted.slice(lastCheckpoint(converted))
          : converted,
        closed: meta.closed,
        lead,
      });
    };
    const sendBatch = (events: RecordedEvent[], meta: RecordingMeta) =>
      sendConverted("events", events, meta, leadOf(events, meta), false);

    void watchEvents(id, (events, meta) => {
      if (one.early) one.early.push({ events, meta });
      else sendBatch(events, meta);
    })
      .then((watched) => {
        if (ended || followed.get(id) !== one) {
          watched.stop();
          return;
        }
        one.stop = watched.stop;
        one.listed = true;
        sendDevices();
        if (watched.events && watched.meta) {
          const stored = watched.meta;
          const lead =
            stored.lastEventAt !== null
              ? stored.lastEventAt - stored.updatedAt
              : null;
          sendConverted("start", watched.events, stored, lead, true);
        } else {
          one.dead = true;
        }
        const early = one.early ?? [];
        one.early = null;
        for (const batch of early) sendBatch(batch.events, batch.meta);
      })
      .catch(() => {
        // The recording could not be read. It is listed with no screen, so the list does not wait for it.
        one.listed = true;
        one.dead = true;
        one.early = null;
        sendDevices();
      });
  };

  /** Follows what is receiving and is not followed yet, drops what went idle, and says what changed. */
  const look = () => {
    if (ended) return;
    const receiving = new Set(receivingRecordings().map((meta) => meta.id));
    for (const id of [...followed.keys()]) if (!receiving.has(id)) unfollow(id);
    for (const id of receiving) follow(id);
    sendDevices();
  };

  const stream = new ReadableStream<Uint8Array>({
    start(streamController) {
      controller = streamController;
      // A recording that gets events joins at once, and one that is closed leaves at once.
      stopWatching = watchAll((meta) => {
        if (isReceiving(meta)) {
          follow(meta.id);
        } else {
          unfollow(meta.id);
          sendDevices();
        }
      });
      look();
      tick = setInterval(look, DEVICES_TICK_MS);
      keepAlive = setInterval(() => write(": keep-alive\n\n"), KEEP_ALIVE_MS);
    },
    cancel: end,
  });
  request.signal.addEventListener("abort", end);

  return new Response(stream, { headers: STREAM_HEADERS });
}
