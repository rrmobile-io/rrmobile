// The uploader's options writer (specs/platforms/react-native.md, "Uploader").
import assert from "node:assert/strict";
import { test } from "node:test";
import { metaValues, nativeUploadOptions } from "../src/options.ts";

test("serverUrl and publicApiKey are required", () => {
  const reports: string[] = [];
  assert.equal(
    nativeUploadOptions({ serverUrl: "", publicApiKey: "k" }, {}, (m) =>
      reports.push(m),
    ),
    undefined,
  );
  assert.equal(
    nativeUploadOptions({ serverUrl: "https://x", publicApiKey: "" }, {}, (m) =>
      reports.push(m),
    ),
    undefined,
  );
  assert.equal(reports.length, 2);
});

test("the uploader options are written with the record options", () => {
  const reports: string[] = [];
  const out = nativeUploadOptions(
    {
      serverUrl: "wss://x/{recordingId}",
      publicApiKey: "k",
      meta: { app: "rn" },
      sessionTimeout: 60000,
      allowedRedirects: "sameHost",
    },
    { includePii: true },
    (m) => reports.push(m),
  );
  assert.deepEqual(out, {
    serverUrl: "wss://x/{recordingId}",
    publicApiKey: "k",
    meta: { app: "rn" },
    sessionTimeout: 60000,
    allowedRedirects: "sameHost",
    record: { includePii: true },
  });
  assert.deepEqual(reports, []);
});

test("meta keeps strings, finite numbers and booleans (rule 6)", () => {
  const reports: string[] = [];
  assert.deepEqual(
    metaValues(
      { a: "x", b: 2, c: true, d: Infinity, e: null, f: { g: 1 } },
      (m) => reports.push(m),
    ),
    { a: "x", b: 2, c: true },
  );
  assert.equal(reports.length, 3);
});
