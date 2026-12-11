// Recordings on disk: one folder per recording, with the events as they
// arrived and a summary. See work/collector-service/spec.md, "Storage".

import { appendFile, mkdir, readFile, readdir, rename, rm, stat, writeFile } from 'node:fs/promises'
import path from 'node:path'

import type { RecordedEvent, RecordingMeta, Scalar } from '../lib/types.ts'

const RECORDING_ID = /^[A-Za-z0-9_-]{1,128}$/

export const isRecordingId = (id: string): boolean => RECORDING_ID.test(id)

const dataDir = () => path.resolve(process.env.COLLECTOR_DATA_DIR || 'data')
const recordingsDir = () => path.join(dataDir(), 'recordings')
const recordingDir = (id: string) => path.join(recordingsDir(), id)
const eventsFile = (id: string) => path.join(recordingDir(id), 'events.ndjson')
const metaFile = (id: string) => path.join(recordingDir(id), 'meta.json')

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
  }
}

const isObject = (value: unknown): value is Record<string, unknown> =>
  typeof value === 'object' && value !== null && !Array.isArray(value)

function scalars(value: Record<string, unknown>): Record<string, Scalar> {
  const out: Record<string, Scalar> = {}
  for (const [key, item] of Object.entries(value)) {
    out[key] =
      item === null || typeof item === 'string' || typeof item === 'number' || typeof item === 'boolean'
        ? item
        : JSON.stringify(item)
  }
  return out
}

/** Adds what a batch of events says to a recording's summary. */
export function summarize(meta: RecordingMeta, events: RecordedEvent[], bytes: number): void {
  meta.eventCount += events.length
  meta.bytes += bytes
  for (const event of events) {
    if (meta.firstEventAt === null || event.timestamp < meta.firstEventAt) meta.firstEventAt = event.timestamp
    if (meta.lastEventAt === null || event.timestamp > meta.lastEventAt) meta.lastEventAt = event.timestamp
    const data = isObject(event.data) ? event.data : {}
    const tag = event.type === 5 && typeof data.tag === 'string' ? data.tag : null

    // The uploader's own events are metadata about the recording, not part of it.
    if (tag === 'recording-meta') {
      if (isObject(data.payload)) Object.assign(meta.recordingMeta, scalars(data.payload))
      continue
    }
    meta.closed = tag === 'close-permanent' || tag === 'close-temporary'

    if (event.type === 2) meta.fullSnapshots += 1
    if (event.type === 4) {
      if (!meta.rrmobile && isObject(data.rrmobile)) meta.rrmobile = scalars(data.rrmobile)
      if (!meta.viewport && typeof data.width === 'number' && typeof data.height === 'number') {
        meta.viewport = { width: data.width, height: data.height }
      }
      if (typeof data.href === 'string' && data.href && meta.screens[meta.screens.length - 1] !== data.href) {
        meta.screens.push(data.href)
      }
    }
  }
}

async function readMeta(id: string): Promise<RecordingMeta | null> {
  try {
    return JSON.parse(await readFile(metaFile(id), 'utf8')) as RecordingMeta
  } catch {
    return rebuildMeta(id)
  }
}

/** Builds the summary again from the stored events, for a recording whose meta.json is missing or broken. */
async function rebuildMeta(id: string): Promise<RecordingMeta | null> {
  let text: string
  let times: { birthtimeMs: number; mtimeMs: number }
  try {
    text = await readFile(eventsFile(id), 'utf8')
    times = await stat(eventsFile(id))
  } catch {
    return null
  }
  const meta = emptyMeta(id, Math.round(times.birthtimeMs))
  meta.updatedAt = Math.round(times.mtimeMs)
  summarize(meta, parseLines(text), Buffer.byteLength(text))
  await writeMeta(meta)
  return meta
}

async function writeMeta(meta: RecordingMeta): Promise<void> {
  const file = metaFile(meta.id)
  const temporary = `${file}.${process.pid}.tmp`
  await writeFile(temporary, `${JSON.stringify(meta, null, 2)}\n`)
  await rename(temporary, file)
}

// --------------------------------------------------------------- events ----

function parseLines(text: string): RecordedEvent[] {
  const events: RecordedEvent[] = []
  for (const line of text.split('\n')) {
    if (!line.trim()) continue
    try {
      events.push(JSON.parse(line) as RecordedEvent)
    } catch {
      // A line cut short by a crash in the middle of a write. Nothing to do with it.
    }
  }
  return events
}

/**
 * Puts events in the order the uploader numbered them. An event without a
 * `sequenceId` stays behind the event it arrived after, and a second event
 * with a `sequenceId` already seen is a repeated upload and is dropped.
 */
export function inSequence(events: RecordedEvent[]): RecordedEvent[] {
  const seen = new Set<number>()
  const keyed: { key: number; index: number; event: RecordedEvent }[] = []
  let last = -1
  events.forEach((event, index) => {
    const sequenceId = event.sequenceId
    if (typeof sequenceId === 'number' && Number.isFinite(sequenceId)) {
      if (seen.has(sequenceId)) return
      seen.add(sequenceId)
      last = sequenceId
    }
    keyed.push({ key: last, index, event })
  })
  keyed.sort((a, b) => a.key - b.key || a.index - b.index)
  return keyed.map((item) => item.event)
}

// Writes to one recording happen one after another. The service is one process.
const queues = new Map<string, Promise<unknown>>()

function inTurn<T>(id: string, task: () => Promise<T>): Promise<T> {
  const previous = queues.get(id) ?? Promise.resolve()
  const next = previous.then(task, task)
  const settled = next.catch(() => undefined)
  queues.set(id, settled)
  void settled.then(() => {
    if (queues.get(id) === settled) queues.delete(id)
  })
  return next
}

// ---------------------------------------------------------------- public ---

/** Stores a batch of events. The first batch for an unknown ID creates the recording. */
export function appendEvents(id: string, events: RecordedEvent[], apiKey: string | null): Promise<RecordingMeta> {
  if (!isRecordingId(id)) throw new Error(`Not a recording ID: ${id}`)
  return inTurn(id, async () => {
    const now = Date.now()
    await mkdir(recordingDir(id), { recursive: true })
    const meta = (await readMeta(id)) ?? emptyMeta(id, now)
    if (events.length) {
      const text = `${events.map((event) => JSON.stringify(event)).join('\n')}\n`
      await appendFile(eventsFile(id), text)
      summarize(meta, events, Buffer.byteLength(text))
    }
    meta.updatedAt = now
    if (apiKey) meta.apiKey = apiKey
    await writeMeta(meta)
    return meta
  })
}

/** Every recording's summary, newest first. */
export async function listRecordings(): Promise<RecordingMeta[]> {
  let names: string[]
  try {
    names = await readdir(recordingsDir())
  } catch {
    return []
  }
  const metas = await Promise.all(names.filter(isRecordingId).map((id) => readMeta(id)))
  return metas.filter((meta): meta is RecordingMeta => meta !== null).sort((a, b) => b.createdAt - a.createdAt)
}

export async function getRecording(id: string): Promise<RecordingMeta | null> {
  return isRecordingId(id) ? readMeta(id) : null
}

/** The stored wireframe-format events, in order. Null when there is no such recording. */
export async function readEvents(id: string): Promise<RecordedEvent[] | null> {
  if (!isRecordingId(id)) return null
  try {
    return inSequence(parseLines(await readFile(eventsFile(id), 'utf8')))
  } catch {
    return (await readMeta(id)) ? [] : null
  }
}

/** Deletes a recording. True when there was one. */
export async function deleteRecording(id: string): Promise<boolean> {
  if (!isRecordingId(id)) return false
  return inTurn(id, async () => {
    try {
      await stat(recordingDir(id))
    } catch {
      return false
    }
    await rm(recordingDir(id), { recursive: true, force: true })
    return true
  })
}
