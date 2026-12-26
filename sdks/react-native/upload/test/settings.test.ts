// `UploadOptions.from` (specs/api/uploader.md, "Options from data"). The record options have a test of
// their own, beside the recorder.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import * as recorder from "../../record/src/settings.ts";
import type { UploadOptionsInput } from "../src/options.ts";
import { uploadSettings } from "../src/settings.ts";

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

/** `options` without empty maps, which say what a missing one says. */
function filled(options: object): Values {
  const out: Values = {};
  for (const [name, value] of Object.entries(options)) {
    const map = value !== null && typeof value === "object";
    const kept = map && !Array.isArray(value) ? filled(value) : value;
    if (JSON.stringify(kept) !== "{}") out[name] = kept;
  }
  return out;
}

/** `change` over `base`: the maps `sampling` and `record` key by key, and every other value whole. */
function over(base: Values, change: Values): Values {
  const out = { ...base, ...change };
  for (const name of ["sampling", "record"]) {
    if (base[name] && change[name])
      out[name] = over(base[name] as Values, change[name] as Values);
  }
  return out;
}

/** A report begins with "The setting", then the name, or with "The settings" when none can be read. */
const nameIn = (report: string) =>
  /^The setting (\S+)/.exec(report)?.[1] ?? "settings";

function from(
  settings: unknown,
  base: UploadOptionsInput,
  reports: string[],
): UploadOptionsInput {
  return recorder.applySettings(
    settings,
    base,
    (message) => reports.push(message),
    (reader) => uploadSettings(reader, base, recorder),
  );
}

for (const one of cases.filter(({ call }) => call === "upload")) {
  test(`settings: ${one.name}`, () => {
    const reports: string[] = [];
    const own = { serverUrl: "https://own.example", publicApiKey: "own" };
    const base = from(one.base ?? {}, own, reports);
    assert.deepEqual(reports, []);
    const text = one.text ?? JSON.stringify(one.settings);
    for (const settings of one.settings ? [one.settings, text] : [text]) {
      reports.length = 0;
      const options = from(settings, base, reports);
      assert.deepEqual(filled(options), over(filled(base), one.options));
      assert.deepEqual(reports.map(nameIn).sort(), [...one.reports].sort());
      assert.ok(!reports.join().includes("secret"));
    }
  });
}
