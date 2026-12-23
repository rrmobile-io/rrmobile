import { describe, expect, it } from 'vitest'

import { convertRecording, eventFormatOf } from '../src/server/convert.server.ts'
import type { RecordedEvent } from '../src/lib/types.ts'

const recordingMeta = (payload: Record<string, unknown>): RecordedEvent => ({
  type: 5,
  timestamp: 1,
  data: { tag: 'recording-meta', payload },
})

// A wireframe-format recording, as an rrmobile SDK makes it.
const info = { version: 1, platform: 'android', toolkit: 'compose', sdk: '0.1.0' }
const wireframe: RecordedEvent[] = [
  { type: 4, timestamp: 2, data: { href: 'home', width: 400, height: 800, rrmobile: info } },
  {
    type: 2,
    timestamp: 3,
    data: {
      node: { id: 1, type: 'view', x: 0, y: 0, width: 400, height: 800, children: [] },
      initialOffset: { top: 0, left: 0 },
    },
  },
]

// rrweb's own events, as rrweb makes them of a page.
const page = { type: 0, id: 1, childNodes: [{ type: 2, id: 2, tagName: 'html', attributes: {}, childNodes: [] }] }
const rrweb: RecordedEvent[] = [
  { type: 4, timestamp: 2, data: { href: 'http://localhost/', width: 800, height: 600 } },
  { type: 2, timestamp: 3, data: { node: page, initialOffset: { top: 0, left: 0 } } },
  { type: 5, timestamp: 4, data: { tag: 'checkout', payload: { step: 2 } } },
]

describe('what a recording says its events are', () => {
  it('is read from the metadata that comes before any event', () => {
    expect(eventFormatOf([recordingMeta({ eventFormat: 'rrweb' }), ...rrweb])).toBe('rrweb')
    expect(eventFormatOf([recordingMeta({ eventFormat: 'wireframe' }), ...wireframe])).toBe('wireframe')
  })

  it('is the wireframe format when the uploader does not say', () => {
    expect(eventFormatOf([recordingMeta({ domain: 'com.example.app' }), ...wireframe])).toBe('wireframe')
    expect(eventFormatOf(wireframe)).toBe('wireframe')
    expect(eventFormatOf([recordingMeta({ eventFormat: 7 }), ...wireframe])).toBe('wireframe')
  })

  it('is not taken from metadata that an app adds later', () => {
    const later = [recordingMeta({ domain: 'com.example.app' }), ...wireframe, recordingMeta({ eventFormat: 'rrweb' })]
    expect(eventFormatOf(later)).toBe('wireframe')
  })

  it('is not known before the first event', () => {
    expect(eventFormatOf([])).toBeNull()
  })
})

describe('converting a recording', () => {
  it('runs the converter on a recording in the wireframe format', () => {
    const replay = convertRecording([recordingMeta({ eventFormat: 'wireframe' }), ...wireframe])
    expect(replay.error).toBeNull()
    const snapshot = replay.events.find((event) => event.type === 2)
    // rrweb's document, and no longer a wireframe.
    expect((snapshot?.data as { node: { type: unknown } }).node.type).toBe(0)
  })

  it('leaves rrweb\'s own events as they are, without the uploader\'s own', () => {
    const replay = convertRecording([recordingMeta({ eventFormat: 'rrweb' }), ...rrweb])
    expect(replay).toEqual({ events: rrweb, warnings: [], error: null })
  })

  it('refuses a recording in a format it does not know', () => {
    const replay = convertRecording([recordingMeta({ eventFormat: 'pixels' }), ...rrweb])
    expect(replay.events).toEqual([])
    expect(replay.error).toContain('"pixels"')
  })
})
