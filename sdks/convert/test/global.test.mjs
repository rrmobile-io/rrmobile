// The one-file build (scripts/build-global.mjs): a classic script for a page, which sets the
// global `rrmobileConverter`. Plain JavaScript, since it runs Node's own modules and the
// package's type check knows none of them.

import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import vm from "node:vm";

import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { GLOBAL_NAME, buildGlobal } from "../scripts/build-global.mjs";
import * as source from "../src/index.ts";

const info = {
  version: 1,
  platform: "android",
  toolkit: "compose",
  sdk: "0.1.0",
};
const recording = () => [
  {
    type: 4,
    timestamp: 1,
    data: { href: "home", width: 400, height: 800, rrmobile: info },
  },
  {
    type: 2,
    timestamp: 2,
    data: {
      node: {
        id: 1,
        type: "view",
        x: 0,
        y: 0,
        width: 400,
        height: 800,
        style: { backgroundColor: "#ffffff" },
        children: [
          {
            id: 2,
            type: "text",
            x: 16,
            y: 24,
            width: 200,
            height: 20,
            text: "Made up",
            style: { color: "#000000", fontSize: 14 },
          },
          {
            id: 3,
            type: "button",
            x: 16,
            y: 60,
            width: 120,
            height: 40,
            text: "Go",
          },
        ],
      },
      initialOffset: { top: 0, left: 0 },
    },
  },
  {
    type: 3,
    timestamp: 3,
    data: {
      source: 0,
      adds: [],
      removes: [{ parentId: 1, id: 3 }],
      updates: [],
    },
  },
];

describe("the one-file build", () => {
  let dir = "";
  let text = "";
  /** A page with nothing in it: no window, no document, and nothing of Node. */
  let page;

  beforeAll(async () => {
    dir = mkdtempSync(path.join(tmpdir(), "converter-global-"));
    text = readFileSync(
      await buildGlobal(path.join(dir, "converter.js")),
      "utf8",
    );
    page = vm.createContext({});
    // As a classic script: a module's `import` or `export` would not parse here.
    new vm.Script(text).runInContext(page);
  });
  afterAll(() => rmSync(dir, { recursive: true, force: true }));

  it("sets one global, with everything the package exports", () => {
    expect(Object.keys(page)).toEqual([GLOBAL_NAME]);
    expect(Object.keys(page[GLOBAL_NAME]).sort()).toEqual(
      Object.keys(source).sort(),
    );
  });

  it("converts as the package does", () => {
    const built = page[GLOBAL_NAME];
    expect(JSON.stringify(built.convertEvents(recording()))).toBe(
      JSON.stringify(source.convertEvents(recording())),
    );
    const converter = new built.Converter();
    const events = recording().flatMap((event) => converter.convert(event));
    expect(JSON.stringify(events)).toBe(
      JSON.stringify(source.convertEvents(recording())),
    );
    expect(built.rrwebIdOf(2)).toBe(source.rrwebIdOf(2));
    expect(built.styleSheet).toBe(source.styleSheet);
  });

  it("refuses what the package refuses, with its own error", () => {
    const built = page[GLOBAL_NAME];
    // A recording in a version of the format that no converter knows.
    const newer = () => [
      {
        type: 4,
        timestamp: 1,
        data: {
          href: "home",
          width: 400,
          height: 800,
          rrmobile: { ...info, version: 99 },
        },
      },
    ];
    let thrown;
    try {
      built.convertEvents(newer());
    } catch (error) {
      thrown = error;
    }
    expect(thrown).toBeInstanceOf(built.ConvertError);
    expect(() => source.convertEvents(newer())).toThrow(thrown.message);
  });

  it("names the package, its version and its license in the first line", () => {
    const { version } = JSON.parse(
      readFileSync(new URL("../package.json", import.meta.url), "utf8"),
    );
    expect(text.split("\n")[0]).toBe(
      `/*! @rrmobile/convert ${version} | MIT License | https://github.com/rrmobile-io/rrmobile */`,
    );
  });

  it("is the same file whenever it is built", async () => {
    const again = readFileSync(
      await buildGlobal(path.join(dir, "again.js")),
      "utf8",
    );
    expect(again).toBe(text);
  });
});
