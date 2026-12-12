// Runs the converter from sdks/converter over a stored recording.

import { Converter, ConverterError } from '@rrmobile/converter'

import type { ConverterWarning, RecordedEvent, Replay } from '../lib/types.ts'

const MAX_WARNINGS = 200

/** The uploader's own events. They are metadata about the recording and are kept out of the replay. */
export function isUploaderEvent(event: RecordedEvent): boolean {
  if (event.type !== 5) return false
  const tag = (event.data as { tag?: unknown } | null)?.tag
  return tag === 'recording-meta' || tag === 'pageview-meta'
}

export function convertRecording(events: RecordedEvent[]): Replay {
  const warnings: ConverterWarning[] = []
  const converter = new Converter({
    onWarning: (message, event) => {
      if (warnings.length < MAX_WARNINGS) warnings.push({ message, timestamp: event.timestamp })
    },
  })
  try {
    const converted = converter.convertAll(events.filter((event) => !isUploaderEvent(event)))
    return { events: converted, warnings, error: null }
  } catch (error) {
    if (error instanceof ConverterError) return { events: [], warnings, error: error.message }
    throw error
  }
}
