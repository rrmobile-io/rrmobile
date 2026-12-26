// The options writer (specs/platforms/react-native.md, "Options in TypeScript").
import assert from "node:assert/strict";
import { test } from "node:test";
import {
  nativePattern,
  nativeRecordOptions,
  payloadJSON,
} from "../src/options.ts";

function write(options: object) {
  const reports: string[] = [];
  const out = nativeRecordOptions(options as never, (message) =>
    reports.push(message),
  );
  return { out, reports };
}

test("an empty object leaves every option to the native default", () => {
  assert.deepEqual(write({ emit() {} }), { out: {}, reports: [] });
});

test("a RegExp keeps only the flags i, m and s (rule 1)", () => {
  assert.deepEqual(nativePattern(/^card-\d+/gimsuy), {
    pattern: "^card-\\d+",
    flags: "ims",
  });
  assert.deepEqual(nativePattern(/a/), { pattern: "a", flags: "" });
});

test("selectors are written as exact strings and patterns", () => {
  const { out, reports } = write({
    maskTextSelector: ["account_number", /^card-/i],
    blockSelector: [],
  });
  assert.deepEqual(out.maskTextSelector, [
    { exact: "account_number" },
    { pattern: "^card-", flags: "i" },
  ]);
  assert.deepEqual(out.blockSelector, []);
  assert.deepEqual(reports, []);
});

test("a selector entry of the wrong type is reported and left out", () => {
  const { out, reports } = write({ ignoreSelector: ["search", 42] });
  assert.deepEqual(out.ignoreSelector, [{ exact: "search" }]);
  assert.equal(reports.length, 1);
});

test("a value of the wrong type is reported and left to its default (rule 3)", () => {
  const { out, reports } = write({
    checkoutEveryNth: "10",
    maskAllInputs: "no",
    includePii: true,
  });
  assert.deepEqual(out, { includePii: true });
  assert.equal(reports.length, 2);
});

test("the limits of pictures and drawings are written", () => {
  const limits = {
    inlineIconSize: 1,
    maxInlineIconLength: 2,
    maxDrawingLength: 0,
  };
  assert.deepEqual(write(limits), { out: limits, reports: [] });
  const { out, reports } = write({ maxDrawingLength: "all" });
  assert.deepEqual(out, {});
  assert.equal(reports.length, 1);
});

test("sampling keeps the keys of the right type", () => {
  const { out, reports } = write({
    sampling: {
      touchMove: false,
      scroll: 150,
      input: "last",
      mutation: "fast",
      touchInteraction: { TouchStart: false, Hover: true },
    },
  });
  assert.deepEqual(out.sampling, {
    touchMove: false,
    scroll: 150,
    input: "last",
    touchInteraction: { TouchStart: false },
  });
  assert.equal(reports.length, 2);
});

test("maskInputOptions keeps the known input kinds", () => {
  const { out, reports } = write({
    maskInputOptions: { email: true, password: false },
  });
  assert.deepEqual(out.maskInputOptions, { email: true });
  assert.equal(reports.length, 1);
});

test("the functions React Native leaves out are reported (rule 2)", () => {
  const { out, reports } = write({
    maskTextFn: () => "",
    transformImageUrlFn: () => null,
  });
  assert.deepEqual(out, {});
  assert.equal(reports.length, 2);
});

test("imageUrlParamsToRemove is written as a list of names (rule 4)", () => {
  assert.deepEqual(write({ imageUrlParamsToRemove: ["token", "*"] }), {
    out: { imageUrlParamsToRemove: ["token", "*"] },
    reports: [],
  });
  const { out, reports } = write({ imageUrlParamsToRemove: ["token", 7] });
  assert.deepEqual(out, {});
  assert.equal(reports.length, 1);
  assert.equal(write({ imageUrlParamsToRemove: "token" }).reports.length, 1);
});

test("plugins are written by name and options, and an eventProcessor is reported", () => {
  const { out, reports } = write({
    plugins: [
      { name: "example/battery@1", options: { every: 60 }, observer() {} },
      { name: "x", eventProcessor: (e: unknown) => e },
    ],
  });
  assert.deepEqual(out.plugins, [
    { name: "example/battery@1", options: { every: 60 } },
    { name: "x", options: null },
  ]);
  assert.equal(reports.length, 1);
});

test("a payload JSON cannot write is reported (rule 9)", () => {
  const reports: string[] = [];
  const cycle: Record<string, unknown> = {};
  cycle.self = cycle;
  assert.equal(
    payloadJSON(cycle, (m) => reports.push(m)),
    undefined,
  );
  assert.equal(
    payloadJSON(
      () => 1,
      (m) => reports.push(m),
    ),
    undefined,
  );
  assert.equal(
    payloadJSON(undefined, (m) => reports.push(m)),
    "null",
  );
  assert.equal(
    payloadJSON({ cartSize: 3 }, (m) => reports.push(m)),
    '{"cartSize":3}',
  );
  assert.equal(reports.length, 2);
});
