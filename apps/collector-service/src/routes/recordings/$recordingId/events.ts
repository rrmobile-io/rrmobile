// POST /recordings/{recordingId}/events: the rrweb Cloud ingest route.

import { createFileRoute } from "@tanstack/react-router";

import { ingest, ingestPreflight } from "../../../server/ingest.server.ts";

export const Route = createFileRoute("/recordings/$recordingId/events")({
  server: {
    handlers: {
      POST: ({ request, params }) => ingest(request, params.recordingId),
      OPTIONS: () => ingestPreflight(),
    },
  },
});
