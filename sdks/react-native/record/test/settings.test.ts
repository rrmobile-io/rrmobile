// `RecordOptions.from` (specs/api/options.md, "Options from data").
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { applySettings, recordSettings } from "../src/settings.ts";
import type { RecordOptionsWithoutEmit } from "../src/types.ts";

type Values = Record<string, unknown>;
type Case = {
  name: string;
  call: string;
  base?: Values;
  settings?: Values;
  text?: string;
  options: Values;
  reports: string[];
};

const file = new URL(
  "../../../../specs/conformance/options-from-data.md",
  import.meta.url,
);
const json = readFileSync(file, "utf8").split("```json")[1].split("\n```")[0];
const cases: Case[] = JSON.parse(json).cases;

/** A pattern as the file writes it. */
function written(entry: unknown): unknown {
  if (!(entry instanceof RegExp)) return entry;
  // JavaScript puts the flags in an order of its own, which is the file's too.
  return { pattern: entry.source, flags: entry.flags };
}

/** The options with the names and values of the file. An empty map says what a missing one says. */
function describe(options: RecordOptionsWithoutEmit): Values {
  return Object.fromEntries(
    Object.entries(options)
      .map(([name, value]) => [
        name,
        Array.isArray(value) ? value.map(written) : value,
      ])
      .filter(([, value]) => JSON.stringify(value) !== "{}"),
  );
}

/** `change` over `base`: the map `sampling` key by key, and every other value whole. */
function over(base: Values, change: Values): Values {
  const sampling = {
    ...(base.sampling as Values),
    ...(change.sampling as Values),
  };
  const out = { ...base, ...change };
  return base.sampling || change.sampling ? { ...out, sampling } : out;
}

/** A report begins with "The setting", then the name, or with "The settings" when none can be read. */
const nameIn = (report: string) =>
  /^The setting (\S+)/.exec(report)?.[1] ?? "settings";

function from(
  settings: unknown,
  base: RecordOptionsWithoutEmit,
  reports: string[],
) {
  return applySettings(
    settings,
    base,
    (message) => reports.push(message),
    (reader) => recordSettings(reader, base),
  );
}

for (const one of cases.filter(({ call }) => call === "record")) {
  test(`settings: ${one.name}`, () => {
    const reports: string[] = [];
    const base = from(one.base ?? {}, {}, reports);
    assert.deepEqual(reports, []);
    const text = one.text ?? JSON.stringify(one.settings);
    for (const settings of one.settings ? [one.settings, text] : [text]) {
      reports.length = 0;
      const options = from(settings, base, reports);
      assert.deepEqual(describe(options), over(describe(base), one.options));
      assert.deepEqual(reports.map(nameIn).sort(), [...one.reports].sort());
      assert.ok(!reports.join().includes("secret"));
    }
  });
}

test("the parameters to take out of image addresses are React Native's own setting", () => {
  const reports: string[] = [];
  assert.deepEqual(from({ imageUrlParamsToRemove: ["token"] }, {}, reports), {
    imageUrlParamsToRemove: ["token"],
  });
  assert.deepEqual(reports, []);
});

test("the code of the base stays, and the base is not changed", () => {
  const base = { emit() {}, includePii: false };
  const options = from('{"includePii": true}', base, []) as typeof base;
  assert.equal(options.emit, base.emit);
  assert.equal(options.includePii, true);
  assert.equal(base.includePii, false);
});

test("a setting with the name of what every object has is not known", () => {
  const reports: string[] = [];
  const base = {};
  const options = from(
    '{"__proto__": {"includePii": true}, "constructor": 1}',
    base,
    reports,
  );
  assert.equal(options.includePii, undefined);
  assert.equal(reports.length, 2);
});

test("settings that are no text and no object are reported", () => {
  for (const settings of [null, undefined, 5, [], () => {}]) {
    const reports: string[] = [];
    const base = {};
    assert.equal(from(settings, base, reports), base);
    assert.equal(reports.length, 1);
  }
});
