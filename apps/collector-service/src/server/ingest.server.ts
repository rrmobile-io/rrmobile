// The ingest route: what @rrweb/browser-client posts when it has no
// WebSocket. See work/collector-service/spec.md, "Ingest".

import type { RecordedEvent } from '../lib/types.ts'
import { appendEvents, isRecordingId } from './storage.server.ts'

const MAX_BODY_BYTES = 32 * 1024 * 1024

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, content-type',
  'Access-Control-Max-Age': '86400',
}

const answer = (status: number, body: Record<string, unknown>) => Response.json(body, { status, headers: CORS })
const refuse = (status: number, error: string) => answer(status, { ok: false, error })

export const ingestPreflight = () => new Response(null, { status: 204, headers: CORS })

/** The key of the request: the Bearer token, or the `token` the WebSocket URL would carry. */
function apiKeyOf(request: Request): string | null {
  const header = request.headers.get('authorization') ?? ''
  const bearer = header.match(/^Bearer\s+(.+)$/i)?.[1]?.trim()
  return bearer || new URL(request.url).searchParams.get('token') || null
}

function checkEvent(value: unknown, where: string): RecordedEvent {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    throw new Error(`${where} is not a JSON object.`)
  }
  const event = value as Record<string, unknown>
  if (typeof event.type !== 'number') throw new Error(`${where} has no number "type".`)
  if (typeof event.timestamp !== 'number') throw new Error(`${where} has no number "timestamp".`)
  return event as RecordedEvent
}

/**
 * Reads a request body: one JSON event per line. A body that is one JSON
 * event, which may span lines, is read too; the client sends an oversized
 * event that way. Throws with a message for the sender when a line is not an event.
 */
export function parseEvents(body: string): RecordedEvent[] {
  const parsed: { value: unknown; where: string }[] = []
  let badLine = 0
  body.split('\n').forEach((line, index) => {
    if (!line.trim() || badLine) return
    try {
      parsed.push({ value: JSON.parse(line), where: `Line ${index + 1}` })
    } catch {
      badLine = index + 1
    }
  })
  if (badLine) {
    let whole: unknown
    try {
      whole = JSON.parse(body)
    } catch {
      throw new Error(`Line ${badLine} is not valid JSON.`)
    }
    return [checkEvent(whole, 'The body')]
  }
  return parsed.map(({ value, where }) => checkEvent(value, where))
}

export async function ingest(request: Request, recordingId: string): Promise<Response> {
  if (!isRecordingId(recordingId)) {
    return refuse(400, 'The recording ID may hold letters, digits, "-" and "_", up to 128 characters.')
  }
  const apiKey = apiKeyOf(request)
  const required = process.env.COLLECTOR_API_KEY
  if (required && apiKey !== required) return refuse(401, 'This API key is not accepted.')

  if (Number(request.headers.get('content-length')) > MAX_BODY_BYTES) return refuse(413, 'The request is larger than 32 MB.')
  const body = await request.text()
  if (Buffer.byteLength(body) > MAX_BODY_BYTES) return refuse(413, 'The request is larger than 32 MB.')

  let events: RecordedEvent[]
  try {
    events = parseEvents(body)
  } catch (error) {
    return refuse(400, `${(error as Error).message} Nothing was stored.`)
  }
  await appendEvents(recordingId, events, apiKey)
  return answer(200, { ok: true, received: events.length })
}
