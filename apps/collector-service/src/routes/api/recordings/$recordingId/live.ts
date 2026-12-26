// GET /api/recordings/{recordingId}/live: the recording as rrweb events,
// sent while it arrives. The session page's live mode reads it.

import { createFileRoute } from "@tanstack/react-router";

import { liveStream } from "../../../../server/live.server.ts";

export const Route = createFileRoute("/api/recordings/$recordingId/live")({
  server: {
    handlers: {
      GET: ({ request, params }) => liveStream(request, params.recordingId),
    },
  },
});
