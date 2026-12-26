// GET /api/recordings/{recordingId}/events: the stored events as they were
// sent, or with ?format=rrweb the events for rrweb's player, converted where
// the recording is in the wireframe format.

import { createFileRoute } from "@tanstack/react-router";

import { convertRecording } from "../../../../server/convert.server.ts";
import { readEvents } from "../../../../server/storage.server.ts";

export const Route = createFileRoute("/api/recordings/$recordingId/events")({
  server: {
    handlers: {
      GET: async ({ request, params }) => {
        const events = await readEvents(params.recordingId);
        if (!events)
          return Response.json(
            { ok: false, error: "There is no such recording." },
            { status: 404 },
          );
        const format =
          new URL(request.url).searchParams.get("format") ?? "wireframe";
        if (format === "wireframe") return Response.json(events);
        if (format !== "rrweb") {
          return Response.json(
            { ok: false, error: 'format is "wireframe" or "rrweb".' },
            { status: 400 },
          );
        }
        const replay = convertRecording(events);
        if (replay.error)
          return Response.json(
            { ok: false, error: replay.error },
            { status: 422 },
          );
        return Response.json(replay.events, {
          headers: { "X-Converter-Warnings": String(replay.warnings.length) },
        });
      },
    },
  },
});
