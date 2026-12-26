// The two ingest routes of the rrweb Cloud protocol: the WebSocket
// @rrweb/browser-client tries first, and the POST it falls back to.

import type { RecordedEvent } from "../lib/types.ts";
import { appendEvents, isRecordingId } from "./storage.server.ts";

const MAX_BODY_BYTES = 32 * 1024 * 1024;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, content-type",
  "Access-Control-Max-Age": "86400",
};

const answer = (status: number, body: Record<string, unknown>) =>
  Response.json(body, { status, headers: CORS });
const refuse = (status: number, error: string) =>
  answer(status, { ok: false, error });

export const ingestPreflight = () =>
  new Response(null, { status: 204, headers: CORS });

/**
 * Whether the ingest route takes this key. `COLLECTOR_API_KEY`, when set, lists the keys it
 * takes, separated by commas, such as one for each example app; unset, it takes any key.
 */
function keyAccepted(apiKey: string | null): boolean {
  const accepted = (process.env.COLLECTOR_API_KEY ?? "")
    .split(",")
    .map((key) => key.trim())
    .filter(Boolean);
  return (
    accepted.length === 0 || (apiKey !== null && accepted.includes(apiKey))
  );
}

/** The key of the request: the Bearer token, or the `token` the WebSocket URL would carry. */
function apiKeyOf(request: Request): string | null {
  const header = request.headers.get("authorization") ?? "";
  const bearer = header.match(/^Bearer\s+(.+)$/i)?.[1]?.trim();
  return bearer || new URL(request.url).searchParams.get("token") || null;
}

function checkEvent(value: unknown, where: string): RecordedEvent {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new Error(`${where} is not a JSON object.`);
  }
  const event = value as Record<string, unknown>;
  if (typeof event.type !== "number")
    throw new Error(`${where} has no number "type".`);
  if (typeof event.timestamp !== "number")
    throw new Error(`${where} has no number "timestamp".`);
  return event as RecordedEvent;
}

/**
 * Reads a request body: one JSON event per line. A body that is one JSON
 * event, which may span lines, is read too; the client sends an oversized
 * event that way. Throws with a message for the sender when a line is not an event.
 */
export function parseEvents(body: string): RecordedEvent[] {
  const parsed: { value: unknown; where: string }[] = [];
  let badLine = 0;
  body.split("\n").forEach((line, index) => {
    if (!line.trim() || badLine) return;
    try {
      parsed.push({ value: JSON.parse(line), where: `Line ${index + 1}` });
    } catch {
      badLine = index + 1;
    }
  });
  if (badLine) {
    let whole: unknown;
    try {
      whole = JSON.parse(body);
    } catch {
      throw new Error(`Line ${badLine} is not valid JSON.`);
    }
    return [checkEvent(whole, "The body")];
  }
  return parsed.map(({ value, where }) => checkEvent(value, where));
}

export async function ingest(
  request: Request,
  recordingId: string,
): Promise<Response> {
  if (!isRecordingId(recordingId)) {
    return refuse(
      400,
      'The recording ID may hold letters, digits, "-" and "_", up to 128 characters.',
    );
  }
  const apiKey = apiKeyOf(request);
  if (!keyAccepted(apiKey)) return refuse(401, "This API key is not accepted.");

  if (Number(request.headers.get("content-length")) > MAX_BODY_BYTES)
    return refuse(413, "The request is larger than 32 MB.");
  const body = await request.text();
  if (Buffer.byteLength(body) > MAX_BODY_BYTES)
    return refuse(413, "The request is larger than 32 MB.");

  let events: RecordedEvent[];
  try {
    events = parseEvents(body);
  } catch (error) {
    return refuse(400, `${(error as Error).message} Nothing was stored.`);
  }
  await appendEvents(recordingId, events, apiKey);
  return answer(200, { ok: true, received: events.length });
}

// ------------------------------------------------------------ WebSocket ---

/** Events that arrive within this many milliseconds are stored together. */
const SOCKET_BATCH_MS = 25;

/** Why a WebSocket for this recording and key is refused, or null when it is accepted. */
export function socketRefusal(
  recordingId: string,
  apiKey: string | null,
): { status: number; error: string } | null {
  if (!isRecordingId(recordingId)) {
    return {
      status: 400,
      error:
        'The recording ID may hold letters, digits, "-" and "_", up to 128 characters.',
    };
  }
  if (!keyAccepted(apiKey))
    return { status: 401, error: "This API key is not accepted." };
  return null;
}

export interface SocketIngest {
  /** One text message from the client: one event as JSON. */
  message: (text: string) => void;
  /** The socket closed. Resolves when everything that arrived is stored. */
  close: () => Promise<void>;
}

/**
 * Stores what one WebSocket sends. Each message is one event. The client
 * sends its whole queue when the socket opens, so events that arrive close
 * together are stored in one batch, in the order they came.
 *
 * [reply] sends a message back. The only one the service sends is
 * `{ type: "error", error }`, for a message that is not an event or a batch
 * that could not be stored. The client then stops using the socket and posts.
 */
export function socketIngest(
  recordingId: string,
  apiKey: string | null,
  reply: (message: Record<string, unknown>) => void,
): SocketIngest {
  let waiting: RecordedEvent[] = [];
  let timer: ReturnType<typeof setTimeout> | undefined;
  let stored: Promise<unknown> = Promise.resolve();

  const store = () => {
    timer = undefined;
    const events = waiting;
    waiting = [];
    if (!events.length) return;
    stored = appendEvents(recordingId, events, apiKey).catch(
      (error: unknown) => {
        reply({
          type: "error",
          error: `The events could not be stored: ${error instanceof Error ? error.message : String(error)}`,
        });
      },
    );
  };

  return {
    message(text) {
      try {
        waiting.push(checkEvent(JSON.parse(text), "The message"));
      } catch (error) {
        const reason =
          error instanceof SyntaxError
            ? "The message is not valid JSON."
            : (error as Error).message;
        reply({ type: "error", error: `${reason} It was not stored.` });
        return;
      }
      timer ??= setTimeout(store, SOCKET_BATCH_MS);
    },
    close() {
      clearTimeout(timer);
      store();
      return stored.then(() => undefined);
    },
  };
}
