// The collector without Vite: a Node server that sends the files the build made for the page, gives
// every other request to the framework's handler, and takes the WebSocket ingest route.

import { createReadStream } from "node:fs";
import { stat } from "node:fs/promises";
import { createServer } from "node:http";
import type { IncomingMessage, Server, ServerResponse } from "node:http";
import path from "node:path";
import { Readable } from "node:stream";

import { refuseUpgrade, socketRoute } from "../server/socket.ts";
import type { IngestModule } from "../server/socket.ts";
import { hostAllowed, originAllowed } from "./hosts.ts";

/** What the build of the server exports: src/server.ts. */
export interface App extends IngestModule {
  default: { fetch: (request: Request) => Response | Promise<Response> };
}

export interface Collector {
  server: Server;
  /** Stops listening. Resolves when everything that arrived is stored. */
  stop: () => Promise<void>;
}

const TYPES: Record<string, string> = {
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".svg": "image/svg+xml",
  ".woff": "font/woff",
  ".woff2": "font/woff2",
};

/** Why a request is refused before anything else looks at it, or null when it is not. */
function refusal(
  request: IncomingMessage,
  allowedHosts: readonly string[],
): string | null {
  if (!hostAllowed(request.headers.host, allowedHosts))
    return "local-replay does not answer to this name. Open it as localhost or by its address, or start it with --allowed-host and the name.";
  if (!originAllowed(request.headers.origin, allowedHosts))
    return "local-replay takes nothing from a page of this site. Start it with --allowed-host and the name of the site.";
  return null;
}

/** A file the build made for the page, or null. Nothing outside [clientDir] is found. */
async function builtFile(
  clientDir: string,
  pathname: string,
): Promise<{ file: string; size: number } | null> {
  let name: string;
  try {
    name = decodeURIComponent(pathname);
  } catch {
    return null;
  }
  if (name.includes("\0")) return null;
  const file = path.join(clientDir, name);
  if (!file.startsWith(clientDir + path.sep)) return null;
  try {
    const info = await stat(file);
    return info.isFile() ? { file, size: info.size } : null;
  } catch {
    return null;
  }
}

function sendFile(
  request: IncomingMessage,
  response: ServerResponse,
  { file, size }: { file: string; size: number },
): void {
  // The build puts a hash of its content in the name of every file.
  response.writeHead(200, {
    "Content-Type": TYPES[path.extname(file)] ?? "application/octet-stream",
    "Content-Length": size,
    "Cache-Control": "public, max-age=31536000, immutable",
  });
  if (request.method === "HEAD") {
    response.end();
    return;
  }
  createReadStream(file)
    .on("error", () => response.destroy())
    .pipe(response);
}

function toRequest(
  request: IncomingMessage,
  url: URL,
  signal: AbortSignal,
): Request {
  const headers = new Headers();
  for (const [name, value] of Object.entries(request.headers)) {
    for (const item of Array.isArray(value) ? value : [value])
      if (item !== undefined) headers.append(name, item);
  }
  const method = request.method ?? "GET";
  const body =
    method === "GET" || method === "HEAD"
      ? null
      : (Readable.toWeb(request) as ReadableStream<Uint8Array>);
  // `duplex` is how a request with a stream for its body must be made, and it is not in the DOM types.
  return new Request(url, {
    method,
    headers,
    body,
    signal,
    duplex: "half",
  } as RequestInit);
}

async function sendResponse(
  request: IncomingMessage,
  response: ServerResponse,
  answer: Response,
): Promise<void> {
  response.statusCode = answer.status;
  answer.headers.forEach((value, name) => response.setHeader(name, value));
  if (!answer.body || request.method === "HEAD") {
    response.end();
    await answer.body?.cancel();
    return;
  }
  // A stream of server-sent events starts now, not when its first event comes.
  response.flushHeaders();
  const body = Readable.fromWeb(
    answer.body as Parameters<typeof Readable.fromWeb>[0],
  );
  // The page went away, or the stream broke: end both.
  response.once("close", () => body.destroy());
  body.once("error", () => response.destroy());
  body.pipe(response);
}

/** The server. It does not listen yet. */
export function createCollector(
  app: App,
  clientDir: string,
  allowedHosts: readonly string[],
): Collector {
  const route = socketRoute(() => Promise.resolve(app));

  const handle = async (request: IncomingMessage, response: ServerResponse) => {
    response.setHeader("X-Content-Type-Options", "nosniff");
    response.setHeader("X-Frame-Options", "SAMEORIGIN");
    const refused = refusal(request, allowedHosts);
    if (refused) {
      response
        .writeHead(403, { "Content-Type": "text/plain; charset=utf-8" })
        .end(`${refused}\n`);
      return;
    }
    // A path such as //other would be read as a host, so the path is put behind the host as text.
    const url = new URL(
      `http://${request.headers.host}${request.url?.startsWith("/") ? request.url : "/"}`,
    );
    if (request.method === "GET" || request.method === "HEAD") {
      const found = await builtFile(clientDir, url.pathname);
      if (found) return sendFile(request, response, found);
    }
    // The live view stops watching a recording when the page that asked for it is gone.
    const gone = new AbortController();
    response.once("close", () => gone.abort());
    await sendResponse(
      request,
      response,
      await app.default.fetch(toRequest(request, url, gone.signal)),
    );
  };

  const server = createServer((request, response) => {
    handle(request, response).catch((error: unknown) => {
      console.error("A request failed:", error);
      if (response.headersSent) response.destroy();
      else response.writeHead(500).end();
    });
  });
  server.on("upgrade", (request, socket, head) => {
    socket.on("error", () => socket.destroy());
    const refused = refusal(request, allowedHosts);
    if (refused) refuseUpgrade(socket, 403, refused);
    else if (!route.upgrade(request, socket, head))
      refuseUpgrade(socket, 404, "There is no WebSocket here.");
  });

  return {
    server,
    async stop() {
      server.close();
      await route.close();
      server.closeAllConnections();
    },
  };
}
