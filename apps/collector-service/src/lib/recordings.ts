// Server functions the admin UI calls. Their bodies run on the server only;
// in the browser a call becomes a request.

import { createServerFn } from "@tanstack/react-start";

import { convertRecording } from "../server/convert.server.ts";
import {
  deleteRecording,
  getRecording,
  listRecordings,
  readEvents,
} from "../server/storage.server.ts";
import type { SessionEvents } from "./types.ts";

const recordingId = (id: string) => {
  if (typeof id !== "string") throw new Error("A recording ID is a string.");
  return id;
};

export const fetchRecordings = createServerFn({ method: "GET" }).handler(() =>
  listRecordings(),
);

export const fetchRecording = createServerFn({ method: "GET" })
  .validator(recordingId)
  .handler(({ data }) => getRecording(data));

/**
 * A recording's events for its page: the stored events, and the events for
 * rrweb's player, which the converter makes of a wireframe-format recording. Null when there is no such recording.
 *
 * The answer is JSON text, which the page parses into `SessionEvents`. Events
 * hold arbitrary JSON, and as text they travel as they are.
 */
export const fetchSessionEvents = createServerFn({ method: "GET" })
  .validator(recordingId)
  .handler(async ({ data }) => {
    const wireframe = await readEvents(data);
    if (!wireframe) return null;
    const answer: SessionEvents = {
      wireframe,
      replay: convertRecording(wireframe),
    };
    return JSON.stringify(answer);
  });

export const removeRecording = createServerFn({ method: "POST" })
  .validator(recordingId)
  .handler(({ data }) => deleteRecording(data));
