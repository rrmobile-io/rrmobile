// GET /api/live: every recording that is receiving, as rrweb events, sent
// while they arrive. The page of live devices reads it.

import { createFileRoute } from "@tanstack/react-router";

import { devicesStream } from "../../server/live.server.ts";

export const Route = createFileRoute("/api/live")({
  server: {
    handlers: {
      GET: ({ request }) => devicesStream(request),
    },
  },
});
