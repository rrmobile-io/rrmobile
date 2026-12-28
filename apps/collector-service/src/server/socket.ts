// The WebSocket ingest route, /recordings/{recordingId}/events/ws, for a Node server: Vite's dev
// server (socket.vite.ts) and the packaged collector (src/cli/serve.ts). What it does with a message
// is in ingest.server.ts.

import type { IncomingMessage } from "node:http";
import type { Duplex } from "node:stream";

import { WebSocketServer } from "ws";
import type { ServerOptions } from "ws";

const ROUTE = /^\/recordings\/([^/]+)\/events\/ws$/;

/** The client never sends an event longer than 1,000,000 characters over the socket. */
const MAX_MESSAGE_BYTES = 4 * 1024 * 1024;

/**
 * What the service agrees to on a socket. The Android and iOS SDKs and browsers offer to compress
 * their messages, and do it only when the server takes the offer.
 */
export const SOCKET_OPTIONS = {
  // Holds for a message as it was before it was compressed, too.
  maxPayload: MAX_MESSAGE_BYTES,
  // The replies are short. Without a memory of the earlier ones, they go out as they are, and an
  // open socket costs no compressor.
  perMessageDeflate: { serverNoContextTakeover: true },
} satisfies ServerOptions;

const REASONS: Record<number, string> = {
  400: "Bad Request",
  401: "Unauthorized",
  403: "Forbidden",
  404: "Not Found",
  500: "Internal Server Error",
};

export type IngestModule = Pick<
  typeof import("./ingest.server.ts"),
  "socketIngest" | "socketRefusal"
>;

/** Answers a request for a WebSocket with an error, and closes it. */
export function refuseUpgrade(
  socket: Duplex,
  status: number,
  error: string,
): void {
  const body = JSON.stringify({ ok: false, error });
  socket.end(
    `HTTP/1.1 ${status} ${REASONS[status] ?? "Error"}\r\nContent-Type: application/json\r\nContent-Length: ${Buffer.byteLength(body)}\r\nConnection: close\r\n\r\n${body}`,
  );
}

export interface SocketRoute {
  /** Takes the request when it is for this route. False when it is not, and the socket is then untouched. */
  upgrade: (request: IncomingMessage, socket: Duplex, head: Buffer) => boolean;
  /** Closes every socket. Resolves when everything that arrived is stored. */
  close: () => Promise<void>;
}

/** The route, with [load] giving the module that stores what arrives. */
export function socketRoute(load: () => Promise<IngestModule>): SocketRoute {
  const sockets = new WebSocketServer({ noServer: true, ...SOCKET_OPTIONS });
  const open = new Set<() => Promise<void>>();

  const accept = async (
    request: IncomingMessage,
    socket: Duplex,
    head: Buffer,
    url: URL,
    id: string,
  ) => {
    let recordingId: string;
    try {
      recordingId = decodeURIComponent(id);
    } catch {
      return refuseUpgrade(
        socket,
        400,
        "The recording ID is not a valid part of an address.",
      );
    }
    const header = request.headers.authorization ?? "";
    const apiKey =
      url.searchParams.get("token") ||
      /^Bearer\s+(.+)$/i.exec(header)?.[1]?.trim() ||
      null;

    const { socketIngest, socketRefusal } = await load();
    const refusal = socketRefusal(recordingId, apiKey);
    if (refusal) return refuseUpgrade(socket, refusal.status, refusal.error);

    sockets.handleUpgrade(request, socket, head, (client) => {
      const reply = (message: Record<string, unknown>) => {
        if (client.readyState === client.OPEN)
          client.send(JSON.stringify(message));
      };
      const ingest = socketIngest(recordingId, apiKey, reply);
      open.add(ingest.close);
      client.on("message", (data, isBinary) => {
        if (isBinary)
          reply({
            type: "error",
            error: "A message is text: one event as JSON.",
          });
        else ingest.message(data.toString());
      });
      client.on(
        "close",
        () => void ingest.close().finally(() => open.delete(ingest.close)),
      );
      client.on("error", () => client.terminate());
    });
  };

  return {
    upgrade(request, socket, head) {
      const url = new URL(request.url ?? "/", "http://localhost");
      const match = ROUTE.exec(url.pathname);
      if (!match) return false;
      accept(request, socket, head, url, match[1] ?? "").catch(
        (error: unknown) =>
          refuseUpgrade(
            socket,
            500,
            error instanceof Error ? error.message : String(error),
          ),
      );
      return true;
    },
    async close() {
      const storing = [...open].map((close) => close());
      for (const client of sockets.clients) client.terminate();
      sockets.close();
      await Promise.allSettled(storing);
    },
  };
}
