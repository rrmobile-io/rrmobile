// Runs the converter from sdks/converter over a stored recording, unless the
// recording's metadata says that its events are rrweb's already.

import { Converter, ConverterError } from '@rrmobile/converter'

import type { ConverterWarning, RecordedEvent, Replay } from '../lib/types.ts'

const MAX_WARNINGS = 200

/** The uploader's own events. They are metadata about the recording and are kept out of the replay. */
export function isUploaderEvent(event: RecordedEvent): boolean {
  if (event.type !== 5) return false
  const tag = (event.data as { tag?: unknown } | null)?.tag
  return tag === 'recording-meta' || tag === 'pageview-meta'
}

/**
 * What a recording's events are: `wireframe`, or `rrweb` for rrweb's own events.
 * The uploader says it as `eventFormat` in the recording's metadata, which it
 * sends before any event (specs/api/uploader.md#recording-metadata). A
 * recording that does not say is in the wireframe format. Null while no event
 * of the recording has arrived, and any other word as the uploader wrote it.
 */
export function eventFormatOf(events: RecordedEvent[]): string | null {
  for (const event of events) {
    if (!isUploaderEvent(event)) return 'wireframe'
    const data = event.data as { tag?: unknown; payload?: unknown }
    if (data.tag !== 'recording-meta') continue
    const format = (data.payload as { eventFormat?: unknown } | null)?.eventFormat
    return typeof format === 'string' ? format : 'wireframe'
  }
  return events.length ? 'wireframe' : null
}

export const unknownFormat = (format: string) =>
  `The recording says its events are "${format.slice(0, 40)}". This service knows "wireframe" and "rrweb".`

export function convertRecording(events: RecordedEvent[]): Replay {
  const format = eventFormatOf(events)
  const own = events.filter((event) => !isUploaderEvent(event))
  // rrweb's own events need no converter: the player takes them as they are.
  if (format === 'rrweb') return { events: own, warnings: [], error: null }
  if (format !== null && format !== 'wireframe') return { events: [], warnings: [], error: unknownFormat(format) }
  const warnings: ConverterWarning[] = []
  const converter = new Converter({
    onWarning: (message, event) => {
      if (warnings.length < MAX_WARNINGS) warnings.push({ message, timestamp: event.timestamp })
    },
  })
  try {
    const converted = converter.convertAll(own)
    return { events: converted, warnings, error: null }
  } catch (error) {
    if (error instanceof ConverterError) return { events: [], warnings, error: error.message }
    throw error
  }
}
