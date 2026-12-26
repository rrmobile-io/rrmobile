// The WebSocket ingest route as a Vite plugin. The framework's server routes answer requests and
// cannot take a WebSocket, so the route (socket.ts) is added to Vite's dev server here.

import { isRunnableDevEnvironment } from "vite";
import type { Plugin, ViteDevServer } from "vite";

import { socketRoute } from "./socket.ts";
import type { IngestModule } from "./socket.ts";

/** The module the POST route uses too, so both routes share one storage queue. */
async function ingestModule(server: ViteDevServer): Promise<IngestModule> {
  const environment = server.environments.ssr;
  if (!environment || !isRunnableDevEnvironment(environment))
    throw new Error("The server code cannot be loaded here.");
  return (await environment.runner.import(
    "/src/server/ingest.server.ts",
  )) as IngestModule;
}

export function ingestSocket(): Plugin {
  return {
    name: "collector-service:ingest-socket",
    configureServer(server) {
      const route = socketRoute(() => ingestModule(server));
      // A socket the route does not take is left alone: Vite's own, for hot reload, is on this server too.
      server.httpServer?.on("upgrade", route.upgrade);
      server.httpServer?.once("close", () => void route.close());
    },
  };
}
