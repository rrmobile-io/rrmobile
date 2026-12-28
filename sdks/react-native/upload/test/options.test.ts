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

test("every option that is a number is written, and a wrong one is left out", () => {
  const reports: string[] = [];
  const numbers = {
    sessionTimeout: 1,
    maxQueueBytes: 2,
    sendInterval: 3,
    maxRetryInterval: 4,
    requestTimeout: 5,
    maxRequestBytes: 6,
    maxSocketMessageBytes: 7,
  };
  const needed = { serverUrl: "https://x", publicApiKey: "k" };
  const report = (message: string) => reports.push(message);
  assert.deepEqual(nativeUploadOptions({ ...needed, ...numbers }, {}, report), {
    ...needed,
    ...numbers,
    record: {},
  });
  assert.deepEqual(reports, []);
  const wrong = Object.fromEntries(
    Object.keys(numbers).map((name) => [name, NaN]),
  );
  assert.deepEqual(nativeUploadOptions({ ...needed, ...wrong }, {}, report), {
    ...needed,
    record: {},
  });
  assert.equal(reports.length, 7);
});

test("compressRequests is written, and what is not true or false is left out", () => {
  const reports: string[] = [];
  const needed = { serverUrl: "https://x", publicApiKey: "k" };
  const write = (value: unknown) =>
    nativeUploadOptions(
      { ...needed, compressRequests: value as boolean },
      {},
      (message) => reports.push(message),
    );
  assert.equal(write(true)?.compressRequests, true);
  assert.equal(write(false)?.compressRequests, false);
  assert.deepEqual(reports, []);
  assert.deepEqual(write("yes"), { ...needed, record: {} });
  assert.equal(reports.length, 1);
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
