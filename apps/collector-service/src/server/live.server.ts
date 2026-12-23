// The live view: sends a recording to a page while it is still arriving, as
// server-sent events.
//
// The page gives the events to rrweb's player, which has a live mode of its
// own. Nothing here replays anything; this only carries events to the page.

import { Converter, ConverterError } from '@rrmobile/converter'

import type { RecordedEvent } from '../lib/types.ts'
import { eventFormatOf, isUploaderEvent, unknownFormat } from './convert.server.ts'
import { isRecordingId, watchEvents } from './storage.server.ts'

const META = 4
const FULL_SNAPSHOT = 2
const KEEP_ALIVE_MS = 15_000

/**
 * Where a page that opens in the middle of a recording starts: the last full
 * snapshot, with the meta event in front of it. Everything before that is
 * history the page does not need to draw the screen as it is now.
 * 0 when there is no full snapshot yet.
 */
export function lastCheckpoint(events: RecordedEvent[]): number {
  for (let index = events.length - 1; index >= 0; index -= 1) {
    if (events[index]?.type !== FULL_SNAPSHOT) continue
    return events[index - 1]?.type === META ? index - 1 : index
  }
  return 0
}

/**
 * GET /api/recordings/{id}/live. The answer never ends by itself. It carries:
 *
 * - `start`, once: `{ events, closed, lead }`, the rrweb events from the last checkpoint on
 * - `events`, for every batch that is stored after that: `{ events, closed, lead }`
 * - `failure`, once, when the converter refuses an event: `{ error }`; the stream ends
 *
 * One converter reads the recording from its first event, so what it sends
 * later fits what it sent before.
 *
 * `lead` is the newest event's time minus the time the service stored it, in
 * milliseconds, or null when there is no event. It is how far the device's
 * clock is ahead of the service's, less the time the event took to get here.
 * The page needs it because rrweb shows an event at the event's own time.
 */
export async function liveStream(request: Request, recordingId: string): Promise<Response> {
  if (!isRecordingId(recordingId)) return Response.json({ ok: false, error: 'There is no such recording.' }, { status: 404 })

  const encoder = new TextEncoder()
  const converter = new Converter()
  // What the recording's events are, known from its first events on.
  let format: string | null = null
  const convert = (events: RecordedEvent[]): RecordedEvent[] => {
    format ??= eventFormatOf(events)
    const own = events.filter((event) => !isUploaderEvent(event))
    // rrweb's own events are sent on as they are.
    if (format === 'rrweb') return own
    if (format !== null && format !== 'wireframe') throw new ConverterError(unknownFormat(format))
    return own.flatMap((event) => converter.convert(event as never) as RecordedEvent[])
  }

  let controller: ReadableStreamDefaultController<Uint8Array> | null = null
  let stopWatching = () => undefined as void
  let keepAlive: ReturnType<typeof setInterval> | undefined

  const end = () => {
    stopWatching()
    clearInterval(keepAlive)
    try {
      controller?.close()
    } catch {
      // Already closed by the page.
    }
    controller = null
  }
  const write = (text: string) => {
    try {
      controller?.enqueue(encoder.encode(text))
    } catch {
      end()
    }
  }
  const send = (name: string, data: unknown) => write(`event: ${name}\ndata: ${JSON.stringify(data)}\n\n`)
  const sendConverted = (
    name: string,
    events: RecordedEvent[],
    meta: { closed: boolean; lead: number | null },
    from: (converted: RecordedEvent[]) => number,
  ) => {
    let converted: RecordedEvent[]
    try {
      converted = convert(events)
    } catch (error) {
      if (!(error instanceof ConverterError)) throw error
      send('failure', { error: error.message })
      end()
      return
    }
    send(name, { events: converted.slice(from(converted)), ...meta })
  }

  const watched = await watchEvents(recordingId, (events, meta) => {
    const newest = events.reduce((latest, event) => Math.max(latest, event.timestamp), -Infinity)
    const lead = Number.isFinite(newest) ? newest - meta.updatedAt : null
    sendConverted('events', events, { closed: meta.closed, lead }, () => 0)
  })
  if (!watched.events) return Response.json({ ok: false, error: 'There is no such recording.' }, { status: 404 })
  stopWatching = watched.stop
  const history = watched.events
  const stored = watched.meta
  const start = {
    closed: stored?.closed ?? false,
    lead: stored && stored.lastEventAt !== null ? stored.lastEventAt - stored.updatedAt : null,
  }

  const stream = new ReadableStream<Uint8Array>({
    start(streamController) {
      controller = streamController
      sendConverted('start', history, start, lastCheckpoint)
      // A comment line now and then keeps the connection from being closed as idle.
      keepAlive = setInterval(() => write(': keep-alive\n\n'), KEEP_ALIVE_MS)
    },
    cancel: end,
  })
  request.signal.addEventListener('abort', end)

  return new Response(stream, {
    headers: {
      'Content-Type': 'text/event-stream; charset=utf-8',
      'Cache-Control': 'no-cache, no-transform',
      'X-Accel-Buffering': 'no',
    },
  })
}
