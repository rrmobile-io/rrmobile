import { mkdtemp, rm } from 'node:fs/promises'
import { tmpdir } from 'node:os'
import path from 'node:path'

import { afterEach, beforeEach, describe, expect, it } from 'vitest'

import { lastCheckpoint, liveStream } from '../src/server/live.server.ts'
import { appendEvents, watchEvents } from '../src/server/storage.server.ts'
import type { RecordedEvent } from '../src/lib/types.ts'

const of = (type: number, timestamp = 0): RecordedEvent => ({ type, timestamp, data: {} })

const info = { version: 1, platform: 'android', toolkit: 'compose', sdk: '0.1.0' }
const meta = (timestamp: number, href: string): RecordedEvent => ({
  type: 4,
  timestamp,
  data: { href, width: 400, height: 800, rrmobile: info },
})
const snapshot = (timestamp: number, text: string): RecordedEvent => ({
  type: 2,
  timestamp,
  data: {
    node: {
      id: 1,
      type: 'view',
      x: 0,
      y: 0,
      width: 400,
      height: 800,
      children: [{ id: 2, type: 'text', x: 0, y: 0, width: 100, height: 20, text }],
    },
    initialOffset: { top: 0, left: 0 },
  },
})
const custom = (timestamp: number, tag: string): RecordedEvent => ({ type: 5, timestamp, data: { tag, payload: {} } })

/** Reads server-sent events from a response, one at a time. */
function reader(response: Response) {
  const stream = response.body!.getReader()
  const decoder = new TextDecoder()
  let text = ''
  return {
    async next(): Promise<{ name: string; data: { events: RecordedEvent[]; closed: boolean; lead: number | null } }> {
      for (;;) {
        const end = text.indexOf('\n\n')
        if (end >= 0) {
          const block = text.slice(0, end)
          text = text.slice(end + 2)
          if (block.startsWith(':')) continue
          const name = block.match(/^event: (.*)$/m)?.[1] ?? ''
          return { name, data: JSON.parse(block.match(/^data: (.*)$/m)?.[1] ?? 'null') }
        }
        const { value, done } = await stream.read()
        if (done) throw new Error('The stream ended.')
        text += decoder.decode(value, { stream: true })
      }
    },
    cancel: () => stream.cancel(),
  }
}

describe('lastCheckpoint', () => {
  it('is the meta event in front of the last full snapshot', () => {
    expect(lastCheckpoint([of(4), of(2), of(3), of(4), of(2), of(3)])).toBe(3)
  })

  it('is the full snapshot itself when no meta event is in front of it', () => {
    expect(lastCheckpoint([of(4), of(2), of(3), of(2), of(3)])).toBe(3)
  })

  it('is 0 when there is no full snapshot yet', () => {
    expect(lastCheckpoint([of(4), of(3)])).toBe(0)
    expect(lastCheckpoint([])).toBe(0)
  })
})

describe('watching a recording', () => {
  let dir = ''
  beforeEach(async () => {
    dir = await mkdtemp(path.join(tmpdir(), 'collector-live-'))
    process.env.COLLECTOR_DATA_DIR = dir
  })
  afterEach(async () => {
    delete process.env.COLLECTOR_DATA_DIR
    await rm(dir, { recursive: true, force: true })
  })

  it('gives what is stored, then every batch after it, and stops when asked', async () => {
    await appendEvents('rec', [of(4, 1), of(2, 2)], null)
    const seen: number[][] = []
    const watched = await watchEvents('rec', (events) => seen.push(events.map((event) => event.timestamp)))
    expect(watched.events?.map((event) => event.timestamp)).toEqual([1, 2])

    await appendEvents('rec', [of(3, 3)], null)
    await appendEvents('rec', [of(3, 4), of(3, 5)], null)
    expect(seen).toEqual([[3], [4, 5]])

    watched.stop()
    await appendEvents('rec', [of(3, 6)], null)
    expect(seen).toEqual([[3], [4, 5]])
  })

  it('watches nothing when there is no such recording', async () => {
    expect((await watchEvents('nobody', () => undefined)).events).toBeNull()
    expect((await liveStream(new Request('http://localhost/x'), 'nobody')).status).toBe(404)
  })

  it('streams a recording of rrweb\'s own events as it is', async () => {
    const page = { type: 0, id: 1, childNodes: [] }
    const rrweb = (timestamp: number): RecordedEvent[] => [
      { type: 4, timestamp, data: { href: 'http://localhost/', width: 800, height: 600 } },
      { type: 2, timestamp, data: { node: page, initialOffset: { top: 0, left: 0 } } },
    ]
    const said: RecordedEvent = { type: 5, timestamp: 1, data: { tag: 'recording-meta', payload: { eventFormat: 'rrweb' } } }
    await appendEvents('rec', [said, ...rrweb(1)], null)
    const abort = new AbortController()
    const stream = reader(await liveStream(new Request('http://localhost/x', { signal: abort.signal }), 'rec'))

    const start = await stream.next()
    expect(start.name).toBe('start')
    expect(start.data.events).toEqual(rrweb(1))

    const change: RecordedEvent = { type: 3, timestamp: 9, data: { source: 0, texts: [], attributes: [], removes: [], adds: [] } }
    await appendEvents('rec', [change], null)
    const next = await stream.next()
    expect(next.data.events).toEqual([change])

    abort.abort()
    await stream.cancel()
  })

  it('streams rrweb events from the last checkpoint, then what arrives', async () => {
    await appendEvents(
      'rec',
      [custom(1, 'recording-meta'), meta(1, 'home'), snapshot(1, 'one'), meta(5, 'cart'), snapshot(5, 'two')],
      null,
    )
    const abort = new AbortController()
    const response = await liveStream(new Request('http://localhost/x', { signal: abort.signal }), 'rec')
    expect(response.headers.get('content-type')).toContain('text/event-stream')
    const stream = reader(response)

    const start = await stream.next()
    expect(start.name).toBe('start')
    expect(start.data.closed).toBe(false)
    expect(typeof start.data.lead).toBe('number')
    expect(start.data.events.map((event) => event.type)).toEqual([4, 2])
    expect((start.data.events[0]?.data as { href: string }).href).toBe('cart')

    await appendEvents('rec', [meta(9, 'bag'), snapshot(9, 'three')], null)
    const next = await stream.next()
    expect(next.name).toBe('events')
    expect(next.data.events.map((event) => event.type)).toEqual([4, 2])
    // The events are stamped 9, and the service stored them now: the device's clock looks far behind.
    expect(next.data.lead).toBeLessThan(0)
    expect(next.data.lead).toBeGreaterThan(9 - Date.now() - 1000)

    // The uploader's own events are not part of the replay, but a close event is reported.
    await appendEvents('rec', [custom(10, 'close-temporary')], null)
    const closed = await stream.next()
    expect(closed.data.closed).toBe(true)

    abort.abort()
    await stream.cancel()
  })
})
