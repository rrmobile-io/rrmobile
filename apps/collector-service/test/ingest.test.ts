import { describe, expect, it } from 'vitest'

import { parseEvents } from '../src/server/ingest.server.ts'
import { inSequence, isRecordingId, summarize } from '../src/server/storage.server.ts'
import type { RecordedEvent, RecordingMeta } from '../src/lib/types.ts'

const emptyMeta = (): RecordingMeta => ({
  id: 'r',
  createdAt: 0,
  updatedAt: 0,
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
})

describe('parseEvents', () => {
  it('reads one event per line and skips empty lines', () => {
    const events = parseEvents('{"type":4,"timestamp":1,"data":{}}\n\n{"type":2,"timestamp":2,"data":{}}\n')
    expect(events.map((event) => event.type)).toEqual([4, 2])
  })

  it('reads a body that is one event over several lines', () => {
    expect(parseEvents('{\n  "type": 2,\n  "timestamp": 5,\n  "data": {}\n}')).toHaveLength(1)
  })

  it('says which line is wrong', () => {
    expect(() => parseEvents('{"type":4,"timestamp":1}\nnot json')).toThrow('Line 2 is not valid JSON.')
    expect(() => parseEvents('{"type":4,"timestamp":1}\n{"type":"4","timestamp":1}')).toThrow('Line 2 has no number "type".')
    expect(() => parseEvents('{"type":4}')).toThrow('Line 1 has no number "timestamp".')
    expect(() => parseEvents('[1]\n[2]')).toThrow('Line 1 is not a JSON object.')
  })

  it('reads an empty body as no events', () => {
    expect(parseEvents('')).toEqual([])
  })
})

describe('isRecordingId', () => {
  it('accepts what a sender makes and refuses a path', () => {
    expect(isRecordingId('0b0f6a2e-9d1c-4f4e-8a55-2b0c8a1b7c11')).toBe(true)
    expect(isRecordingId('rec_1')).toBe(true)
    expect(isRecordingId('../etc')).toBe(false)
    expect(isRecordingId('a/b')).toBe(false)
    expect(isRecordingId('')).toBe(false)
    expect(isRecordingId('a'.repeat(129))).toBe(false)
  })
})

describe('inSequence', () => {
  const event = (name: string, sequenceId?: number): RecordedEvent => ({
    type: 5,
    timestamp: 0,
    data: { tag: name },
    ...(sequenceId === undefined ? {} : { sequenceId }),
  })
  const tags = (events: RecordedEvent[]) => events.map((item) => (item.data as { tag: string }).tag)

  it('orders by sequenceId and drops a repeated upload', () => {
    const stored = [event('meta'), event('a', 0), event('c', 2), event('b', 1), event('c again', 2), event('d', 3)]
    expect(tags(inSequence(stored))).toEqual(['meta', 'a', 'b', 'c', 'd'])
  })

  it('keeps an event without a number behind the event it arrived after', () => {
    const stored = [event('a', 0), event('b', 1), event('note'), event('c', 2)]
    expect(tags(inSequence(stored))).toEqual(['a', 'b', 'note', 'c'])
  })

  it('keeps arrival order when nothing is numbered', () => {
    expect(tags(inSequence([event('x'), event('y'), event('z')]))).toEqual(['x', 'y', 'z'])
  })
})

describe('summarize', () => {
  it('collects what the list shows', () => {
    const meta = emptyMeta()
    summarize(
      meta,
      [
        { type: 5, timestamp: 100, data: { tag: 'recording-meta', payload: { sample: true, nested: { a: 1 } } } },
        { type: 4, timestamp: 100, data: { href: 'Shop', width: 411, height: 891, rrmobile: { version: 1, platform: 'android' } } },
        { type: 2, timestamp: 104, data: {} },
        { type: 4, timestamp: 900, data: { href: 'Checkout', width: 411, height: 891 } },
        { type: 2, timestamp: 904, data: {} },
        { type: 5, timestamp: 950, data: { tag: 'close-permanent', payload: {} } },
      ],
      1234,
    )
    expect(meta).toMatchObject({
      eventCount: 6,
      bytes: 1234,
      firstEventAt: 100,
      lastEventAt: 950,
      fullSnapshots: 2,
      closed: true,
      viewport: { width: 411, height: 891 },
      rrmobile: { version: 1, platform: 'android' },
      screens: ['Shop', 'Checkout'],
      recordingMeta: { sample: true, nested: '{"a":1}' },
    })
  })

  it('opens a closed recording again when more events arrive', () => {
    const meta = emptyMeta()
    summarize(meta, [{ type: 5, timestamp: 1, data: { tag: 'close-temporary', payload: {} } }], 0)
    expect(meta.closed).toBe(true)
    summarize(meta, [{ type: 3, timestamp: 2, data: { source: 3, id: 1, x: 0, y: 0 } }], 0)
    expect(meta.closed).toBe(false)
  })
})
