// The server's entry, which Vite's dev server and the build both use. Besides the framework's
// request handler it exports what the WebSocket ingest route needs, which the framework's routes
// cannot take. The packaged collector (src/cli) takes both from the built file, so the socket and
// the routes share one copy of the storage code.

import handler, { createServerEntry } from "@tanstack/react-start/server-entry";

export default createServerEntry({ fetch: handler.fetch });

export { socketIngest, socketRefusal } from "./server/ingest.server.ts";
