// GET and DELETE /api/recordings/{recordingId}: one recording's summary.

import { createFileRoute } from "@tanstack/react-router";

import {
  deleteRecording,
  getRecording,
} from "../../../../server/storage.server.ts";

const notFound = () =>
  Response.json(
    { ok: false, error: "There is no such recording." },
    { status: 404 },
  );

export const Route = createFileRoute("/api/recordings/$recordingId/")({
  server: {
    handlers: {
      GET: async ({ params }) => {
        const meta = await getRecording(params.recordingId);
        return meta ? Response.json(meta) : notFound();
      },
      DELETE: async ({ params }) => {
        return (await deleteRecording(params.recordingId))
          ? Response.json({ ok: true })
          : notFound();
      },
    },
  },
});
