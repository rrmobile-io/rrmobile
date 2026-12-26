#!/usr/bin/env node
// Sends a made-up recording to the collector service, the way an uploader
// would: wireframe-format events as NDJSON, in a few requests. Use it to try
// the service and the converter without an SDK. All data is fake.
//
//   node scripts/send-sample.mjs                         http://localhost:4100
//   node scripts/send-sample.mjs --url http://host:4100
//   node scripts/send-sample.mjs --id my-recording

import { sampleEvents as events, sampleId } from "./sample-recording.mjs";

const args = process.argv.slice(2);
const option = (name, fallback) => {
  const index = args.indexOf(`--${name}`);
  return index !== -1 && args[index + 1] ? args[index + 1] : fallback;
};
const base = option(
  "url",
  process.env.COLLECTOR_URL || "http://localhost:4100",
).replace(/\/$/, "");
const recordingId = option("id", sampleId());

const url = `${base}/recordings/${recordingId}/events`;
const BATCH = 40;

for (let i = 0; i < events.length; i += BATCH) {
  const body = events
    .slice(i, i + BATCH)
    .map((event) => JSON.stringify(event))
    .join("\n");
  let response;
  try {
    response = await fetch(url, {
      method: "POST",
      headers: {
        "Content-Type": "application/x-ndjson",
        Authorization: "Bearer public_key_sample",
      },
      body,
    });
  } catch (error) {
    console.error(
      `Could not reach ${base}. Is the collector service running? (${error.cause?.code ?? error.message})`,
    );
    process.exit(1);
  }
  if (!response.ok) {
    console.error(
      `The service answered ${response.status}: ${await response.text()}`,
    );
    process.exit(1);
  }
}

console.log(`Sent ${events.length} events as recording ${recordingId}`);
console.log(`Watch it at ${base}/sessions/${recordingId}`);
