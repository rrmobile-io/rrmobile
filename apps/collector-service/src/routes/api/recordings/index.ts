// GET /api/recordings: every recording's summary, newest first.

import { createFileRoute } from "@tanstack/react-router";

import { listRecordings } from "../../../server/storage.server.ts";

export const Route = createFileRoute("/api/recordings/")({
  server: {
    handlers: {
      GET: async () => Response.json(await listRecordings()),
    },
  },
});
