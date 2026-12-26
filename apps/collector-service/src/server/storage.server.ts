// Recordings on disk: one folder per recording, with the events as they
// arrived and a summary.

import {
  appendFile,
  mkdir,
  readFile,
  readdir,
  rename,
  rm,
  stat,
  writeFile,
} from "node:fs/promises";
import path from "node:path";

import { isReceiving } from "../lib/live.ts";
import type { RecordedEvent, RecordingMeta, Scalar } from "../lib/types.ts";

const RECORDING_ID = /^[A-Za-z0-9_-]{1,128}$/;

export const isRecordingId = (id: string): boolean => RECORDING_ID.test(id);

const dataDir = () => path.resolve(process.env.COLLECTOR_DATA_DIR || "data");
const recordingsDir = () => path.join(dataDir(), "recordings");
const recordingDir = (id: string) => path.join(recordingsDir(), id);
const eventsFile = (id: string) => path.join(recordingDir(id), "events.ndjson");
const metaFile = (id: string) => path.join(recordingDir(id), "meta.json");

// ----------------------------------------------------------------- meta ----

function emptyMeta(id: string, now: number): RecordingMeta {
  return {
    id,
    createdAt: now,
    updatedAt: now,
    firstEventAt: null,
    lastEventAt: null,
    eventCount: 0,
    bytes: 0,
    fullSnapshots: 0,
    closed: false,
    apiKey: null,
    viewport: null,
    rrmobile: null,
    screens: [],
    recordingMeta: {},
  };
}

const isObject = (value: unknown): value is Record<string, unknown> =>
  typeof value === "object" && value !== null && !Array.isArray(value);

function scalars(value: Record<string, unknown>): Record<string, Scalar> {
  const out: Record<string, Scalar> = {};
  for (const [key, item] of Object.entries(value)) {
    out[key] =
      item === null ||
      typeof item === "string" ||
      typeof item === "number" ||
      typeof item === "boolean"
        ? item
        : JSON.stringify(item);
  }
  return out;
}

/** Adds what a batch of events says to a recording's summary. */
export function summarize(
  meta: RecordingMeta,
  events: RecordedEvent[],
  bytes: number,
): void {
  meta.eventCount += events.length;
  meta.bytes += bytes;
  for (const event of events) {
    if (meta.firstEventAt === null || event.timestamp < meta.firstEventAt)
      meta.firstEventAt = event.timestamp;
    if (meta.lastEventAt === null || event.timestamp > meta.lastEventAt)
      meta.lastEventAt = event.timestamp;
    const data = isObject(event.data) ? event.data : {};
    const tag =
      event.type === 5 && typeof data.tag === "string" ? data.tag : null;

    // The uploader's own events are metadata about the recording, not part of it.
    if (tag === "recording-meta") {
      if (isObject(data.payload))
        Object.assign(meta.recordingMeta, scalars(data.payload));
      continue;
    }
    meta.closed = tag === "close-permanent" || tag === "close-temporary";

    if (event.type === 2) meta.fullSnapshots += 1;
    if (event.type === 4) {
      if (!meta.rrmobile && isObject(data.rrmobile))
        meta.rrmobile = scalars(data.rrmobile);
      if (
        !meta.viewport &&
        typeof data.width === "number" &&
        typeof data.height === "number"
      ) {
        meta.viewport = { width: data.width, height: data.height };
      }
      if (
        typeof data.href === "string" &&
        data.href &&
        meta.screens[meta.screens.length - 1] !== data.href
      ) {
        meta.screens.push(data.href);
      }
    }
  }
}

async function readMeta(id: string): Promise<RecordingMeta | null> {
  try {
    return JSON.parse(await readFile(metaFile(id), "utf8")) as RecordingMeta;
  } catch {
    return rebuildMeta(id);
  }
}

/** Builds the summary again from the stored events, for a recording whose meta.json is missing or broken. */
async function rebuildMeta(id: string): Promise<RecordingMeta | null> {
  let text: string;
  let times: { birthtimeMs: number; mtimeMs: number };
  try {
    text = await readFile(eventsFile(id), "utf8");
    times = await stat(eventsFile(id));
  } catch {
    return null;
  }
  const meta = emptyMeta(id, Math.round(times.birthtimeMs));
  meta.updatedAt = Math.round(times.mtimeMs);
  summarize(meta, parseLines(text), Buffer.byteLength(text));
  await writeMeta(meta);
  return meta;
}

async function writeMeta(meta: RecordingMeta): Promise<void> {
  const file = metaFile(meta.id);
  const temporary = `${file}.${process.pid}.tmp`;
  await writeFile(temporary, `${JSON.stringify(meta, null, 2)}\n`);
  await rename(temporary, file);
}

// --------------------------------------------------------------- events ----

function parseLines(text: string): RecordedEvent[] {
  const events: RecordedEvent[] = [];
  for (const line of text.split("\n")) {
    if (!line.trim()) continue;
    try {
      events.push(JSON.parse(line) as RecordedEvent);
    } catch {
      // A line cut short by a crash in the middle of a write. Nothing to do with it.
    }
  }
  return events;
}

/**
 * Puts events in the order the uploader numbered them. An event without a
 * `sequenceId` stays behind the event it arrived after, and a second event
 * with a `sequenceId` already seen is a repeated upload and is dropped.
 */
export function inSequence(events: RecordedEvent[]): RecordedEvent[] {
  const seen = new Set<number>();
  const keyed: { key: number; index: number; event: RecordedEvent }[] = [];
  let last = -1;
  events.forEach((event, index) => {
    const sequenceId = event.sequenceId;
    if (typeof sequenceId === "number" && Number.isFinite(sequenceId)) {
      if (seen.has(sequenceId)) return;
      seen.add(sequenceId);
      last = sequenceId;
    }
    keyed.push({ key: last, index, event });
  });
  keyed.sort((a, b) => a.key - b.key || a.index - b.index);
  return keyed.map((item) => item.event);
}

// What the process keeps in memory. It is one object for the whole process and not a
// variable of this module: the dev server loads this module again when a server file
// changes, and a WebSocket or a live stream that was opened before keeps the copy it
// started with. Both copies have to write in the same queue and call the same watchers.
type Watcher = (events: RecordedEvent[], meta: RecordingMeta) => void;
type AnyWatcher = (meta: RecordingMeta) => void;
interface Shared {
  queues: Map<string, Promise<unknown>>;
  watchers: Map<string, Set<Watcher>>;
  // The two below came later. A copy of this module from before them made the object without them.
  everything?: Set<AnyWatcher>;
  latest?: Map<string, RecordingMeta>;
}
const SHARED = Symbol.for("rrmobile.collector-service.storage");
const holder = globalThis as { [SHARED]?: Shared };
const shared: Shared = (holder[SHARED] ??= {
  queues: new Map(),
  watchers: new Map(),
});

// Writes to one recording happen one after another. The service is one process.
const queues = shared.queues;

function inTurn<T>(id: string, task: () => Promise<T>): Promise<T> {
  const previous = queues.get(id) ?? Promise.resolve();
  const next = previous.then(task, task);
  const settled = next.catch(() => undefined);
  queues.set(id, settled);
  void settled.then(() => {
    if (queues.get(id) === settled) queues.delete(id);
  });
  return next;
}

// Who is watching a recording arrive. Each watcher is called after a batch is stored.
const watchers = shared.watchers;

// Who is watching every recording. Each is called after a batch of any recording is stored.
const everything = (shared.everything ??= new Set());

// The summary of every recording this process stored events for, until the recording stops receiving.
const latest = (shared.latest ??= new Map());

// ---------------------------------------------------------------- public ---

/** Stores a batch of events. The first batch for an unknown ID creates the recording. */
export function appendEvents(
  id: string,
  events: RecordedEvent[],
  apiKey: string | null,
): Promise<RecordingMeta> {
  if (!isRecordingId(id)) throw new Error(`Not a recording ID: ${id}`);
  return inTurn(id, async () => {
    const now = Date.now();
    await mkdir(recordingDir(id), { recursive: true });
    const meta = (await readMeta(id)) ?? emptyMeta(id, now);
    if (events.length) {
      const text = `${events.map((event) => JSON.stringify(event)).join("\n")}\n`;
      await appendFile(eventsFile(id), text);
      summarize(meta, events, Buffer.byteLength(text));
    }
    meta.updatedAt = now;
    if (apiKey) meta.apiKey = apiKey;
    await writeMeta(meta);
    latest.set(id, meta);
    for (const watcher of watchers.get(id) ?? []) {
      try {
        watcher(events, meta);
      } catch {
        // A watcher that fails must not fail the request that brought the events.
      }
    }
    for (const watcher of everything) {
      try {
        watcher(meta);
      } catch {
        // The same holds for a watcher of every recording.
      }
    }
    return meta;
  });
}

/**
 * Reads what a recording holds now and calls [watcher] with every batch stored from now on.
 * Both happen in the recording's turn, so no event is missed and none comes twice.
 * `events` is null when there is no such recording; nothing is watched then.
 */
export function watchEvents(
  id: string,
  watcher: Watcher,
): Promise<{
  events: RecordedEvent[] | null;
  meta: RecordingMeta | null;
  stop: () => void;
}> {
  if (!isRecordingId(id))
    return Promise.resolve({ events: null, meta: null, stop: () => undefined });
  return inTurn(id, async () => {
    const meta = await readMeta(id);
    if (!meta) return { events: null, meta: null, stop: () => undefined };
    let events: RecordedEvent[] = [];
    try {
      events = inSequence(parseLines(await readFile(eventsFile(id), "utf8")));
    } catch {
      // A recording with a summary and no events file yet.
    }
    const set = watchers.get(id) ?? new Set<Watcher>();
    watchers.set(id, set);
    set.add(watcher);
    const stop = () => {
      set.delete(watcher);
      if (!set.size && watchers.get(id) === set) watchers.delete(id);
    };
    return { events, meta, stop };
  });
}

/**
 * The recordings that are receiving now, newest first: the ones that got events in the
 * last half minute and were not closed. It knows what this process stored itself, so
 * after a restart a recording counts again with its next events.
 */
export function receivingRecordings(now: number = Date.now()): RecordingMeta[] {
  const receiving: RecordingMeta[] = [];
  for (const [id, meta] of latest) {
    if (isReceiving(meta, now)) receiving.push(meta);
    else latest.delete(id);
  }
  return receiving.sort(
    (a, b) => b.createdAt - a.createdAt || a.id.localeCompare(b.id),
  );
}

/** Calls [watcher] with a recording's summary after every batch that is stored, of any recording, until the answer is called. */
export function watchAll(watcher: AnyWatcher): () => void {
  everything.add(watcher);
  return () => void everything.delete(watcher);
}

/** Every recording's summary, newest first. */
export async function listRecordings(): Promise<RecordingMeta[]> {
  let names: string[];
  try {
    names = await readdir(recordingsDir());
  } catch {
    return [];
  }
  const metas = await Promise.all(
    names.filter(isRecordingId).map((id) => readMeta(id)),
  );
  return metas
    .filter((meta): meta is RecordingMeta => meta !== null)
    .sort((a, b) => b.createdAt - a.createdAt);
}

export async function getRecording(id: string): Promise<RecordingMeta | null> {
  return isRecordingId(id) ? readMeta(id) : null;
}

/** The stored events, as they were sent, in order. Null when there is no such recording. */
export async function readEvents(id: string): Promise<RecordedEvent[] | null> {
  if (!isRecordingId(id)) return null;
  try {
    return inSequence(parseLines(await readFile(eventsFile(id), "utf8")));
  } catch {
    return (await readMeta(id)) ? [] : null;
  }
}

/** Deletes a recording. True when there was one. */
export async function deleteRecording(id: string): Promise<boolean> {
  if (!isRecordingId(id)) return false;
  return inTurn(id, async () => {
    try {
      await stat(recordingDir(id));
    } catch {
      return false;
    }
    await rm(recordingDir(id), { recursive: true, force: true });
    latest.delete(id);
    return true;
  });
}
