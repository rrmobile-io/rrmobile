// The keyboard in the replay (feature spec 017).

import { describe, expect, it } from "vitest";

import { Converter, convertEvents, rrwebIdOf } from "../src/index.ts";
import type {
  ConvertOptions,
  ElementNode,
  RrwebEvent,
  RrwebMutationData,
  SerializedNode,
  Wireframe,
  WireframeEvent,
} from "../src/index.ts";

const KEYBOARD = 7;

// ------------------------------------------------------------- helpers -----

const meta = (info: Record<string, unknown> = {}): WireframeEvent => ({
  type: 4,
  timestamp: 1000,
  data: {
    href: "Checkout",
    width: 411,
    height: 891,
    rrmobile: { version: 1, platform: "android", ...info },
  },
});

const snapshot = (
  children: Wireframe[] = [],
  timestamp = 1001,
  size = { width: 411, height: 891 },
): WireframeEvent => ({
  type: 2,
  timestamp,
  data: { node: { id: 1, type: "root", ...size, children } },
});

const keyboard = (
  payload: unknown,
  timestamp = 2000,
  plugin = "rrmobile/keyboard@1",
): WireframeEvent => ({ type: 6, timestamp, data: { plugin, payload } });
const open = (height = 300, timestamp = 2000) =>
  keyboard({ visible: true, height }, timestamp);
const close = (timestamp = 5000) =>
  keyboard({ visible: false, height: 0 }, timestamp);

const interaction = (
  type: number,
  id: number,
  timestamp = 2100,
): WireframeEvent => ({
  type: 3,
  timestamp,
  data: { source: 2, type, id },
});
const focus = (id: number, timestamp?: number) => interaction(5, id, timestamp);
const blur = (id: number, timestamp?: number) => interaction(6, id, timestamp);

const change = (
  data: Record<string, unknown>,
  timestamp = 3000,
): WireframeEvent => ({
  type: 3,
  timestamp,
  data: {
    source: 0,
    removes: [],
    adds: [],
    texts: [],
    attributes: [],
    ...data,
  },
});

const input = (id: number, inputType: string, value = ""): Wireframe => ({
  id,
  type: "input",
  inputType,
  value,
  x: 16,
  y: 40,
  width: 300,
  height: 48,
});

const mutationOf = (event: RrwebEvent | undefined): RrwebMutationData =>
  event?.data as RrwebMutationData;

const bodyOf = (event: RrwebEvent): ElementNode => {
  const page = (event.data as { node: { childNodes: SerializedNode[] } }).node;
  const html = page.childNodes[1] as ElementNode;
  return html.childNodes[1] as ElementNode;
};

/** The style of the keyboard after these events, or null when there is none. */
function styleAfter(events: RrwebEvent[]): string | null {
  let style: string | null = null;
  for (const event of events) {
    if (event.type === 2) {
      const node = bodyOf(event).childNodes.find((n) => n.id === KEYBOARD);
      style = node ? String((node as ElementNode).attributes.style) : null;
    }
    const data = event.data as RrwebMutationData;
    if (event.type !== 3 || data.source !== 0) continue;
    if (data.removes.some((r) => r.id === KEYBOARD)) style = null;
    for (const add of data.adds)
      if (add.node.id === KEYBOARD)
        style = String((add.node as ElementNode).attributes.style);
    for (const changed of data.attributes)
      if (changed.id === KEYBOARD) style = String(changed.attributes.style);
  }
  return style;
}

const pictureOf = (style: string | null): string =>
  decodeURIComponent(
    /url\("data:image\/svg\+xml,(.*)"\)/.exec(style ?? "")?.[1] ?? "",
  );
const signsOf = (picture: string): string[] =>
  [...picture.matchAll(/<text[^>]*>([^<]*)<\/text>/g)].map(
    (match) => match[1] as string,
  );
/** The keys of a picture that have a box of their own, without the background. */
const keysOf = (picture: string): number =>
  (picture.match(/<rect/g) ?? []).length - 1;

const pictureFor = (
  inputType: string,
  info: Record<string, unknown> = {},
  height = 300,
): string =>
  pictureOf(
    styleAfter(
      convertEvents([
        meta(info),
        snapshot([input(5, inputType)]),
        focus(5, 1500),
        open(height),
      ]),
    ),
  );

// --------------------------------------------------------------- tests -----

describe("when the keyboard is drawn", () => {
  it("adds it directly after the keyboard event, at its time (rules 1, 2 and 7)", () => {
    const event = open();
    const out = convertEvents([meta(), snapshot(), event]);
    expect(out).toHaveLength(4);
    expect(out[2]).toEqual(event);
    expect(out[3]?.timestamp).toBe(2000);
    const data = mutationOf(out[3]);
    expect(data.adds).toHaveLength(1);
    expect(data.adds[0]?.parentId).toBe(rrwebIdOf(1));
    const node = data.adds[0]?.node as ElementNode;
    expect(node.id).toBe(KEYBOARD);
    expect(node.attributes.class).toBe("rrm-keyboard");
    expect(node.attributes.style).toContain("height: 300px");
    expect(pictureOf(String(node.attributes.style))).toContain(
      "width='411' height='300'",
    );
  });

  it("takes it away when the keyboard closes (rule 1)", () => {
    const out = convertEvents([meta(), snapshot(), open(), close()]);
    expect(out[out.length - 1]?.timestamp).toBe(5000);
    expect(mutationOf(out[out.length - 1]).removes).toEqual([
      { parentId: rrwebIdOf(1), id: KEYBOARD },
    ]);
    expect(styleAfter(out)).toBeNull();
  });

  it("changes the height of the same element (rule 3)", () => {
    const out = convertEvents([meta(), snapshot(), open(), open(340, 2500)]);
    const data = mutationOf(out[out.length - 1]);
    expect(data.adds).toHaveLength(0);
    expect(data.removes).toHaveLength(0);
    expect(data.attributes[0]?.id).toBe(KEYBOARD);
    expect(styleAfter(out)).toContain("height: 340px");
  });

  it("writes nothing when nothing changed", () => {
    const again = open(300, 2500);
    const out = convertEvents([meta(), snapshot(), open(), again]);
    expect(out).toHaveLength(5);
    expect(out[4]).toEqual(again);
  });

  it("puts it in a full snapshot while it is open, and only then (rule 4)", () => {
    const out = convertEvents([
      meta(),
      snapshot(),
      open(),
      snapshot([], 3000),
      close(),
      snapshot([], 6000),
    ]);
    const snapshots = out.filter((event) => event.type === 2);
    const has = snapshots.map((event) =>
      bodyOf(event).childNodes.some((node) => node.id === KEYBOARD),
    );
    expect(has).toEqual([false, true, false]);
  });

  it("remembers a keyboard event from before the first full snapshot (rule 5)", () => {
    const out = convertEvents([meta(), open(300, 1000), snapshot()]);
    expect(out).toHaveLength(3);
    expect(styleAfter(out)).toContain("height: 300px");
  });

  it("is no higher than the window (rule 7)", () => {
    const out = convertEvents([meta(), snapshot(), open(2000)]);
    expect(styleAfter(out)).toContain("height: 891px");
  });

  it("has the new width after the device is turned", () => {
    const out = convertEvents([
      meta(),
      snapshot(),
      open(),
      {
        type: 3,
        timestamp: 2500,
        data: { source: 4, width: 891, height: 411 },
      },
      snapshot([], 2600, { width: 891, height: 411 }),
      open(200, 2700),
    ]);
    expect(pictureOf(styleAfter(out))).toContain("width='891' height='200'");
  });

  it.each([
    ["no height", { visible: true }],
    ["a height of 0", { visible: true, height: 0 }],
    ["a height below 0", { visible: true, height: -5 }],
    ["a height that is no number", { visible: true, height: "300" }],
    ["no payload", null],
  ])("takes it away for %s", (_name, payload) => {
    const out = convertEvents([
      meta(),
      snapshot(),
      open(),
      keyboard(payload, 2500),
    ]);
    expect(styleAfter(out)).toBeNull();
  });

  it("passes on a keyboard event of another version and draws nothing", () => {
    const event = keyboard(
      { visible: true, height: 300 },
      2000,
      "rrmobile/keyboard@2",
    );
    const out = convertEvents([meta(), snapshot(), event]);
    expect(out).toHaveLength(3);
    expect(out[2]).toEqual(event);
  });
});

describe("where the keyboard is drawn", () => {
  it("lies over a wireframe that is added later (rule 8)", () => {
    const out = convertEvents([
      meta(),
      snapshot(),
      open(),
      change({
        adds: [
          {
            parentId: 1,
            nextId: null,
            node: { id: 9, type: "view", x: 0, y: 0, width: 411, height: 891 },
          },
        ],
      }),
    ]);
    const page = JSON.stringify(out[1]);
    expect(page).toMatch(/\.rrm-keyboard \{[^}]*z-index: 1;/);
    expect(page.match(/z-index/g)).toHaveLength(1);
    const last = mutationOf(out[out.length - 1]);
    expect(last.adds[0]?.node.id).toBe(rrwebIdOf(9));
    expect((last.adds[0]?.node as ElementNode).attributes.style).not.toContain(
      "z-index",
    );
  });

  it("has the same ID in a piece of the recording (rule 10)", () => {
    const events = [
      meta(),
      snapshot(),
      snapshot([input(5, "text")], 1800),
      focus(5, 1900),
      open(),
    ];
    const whole = convertEvents(events);
    const piece = convertEvents([meta(), ...events.slice(2)]);
    expect(piece[piece.length - 1]).toEqual(whole[whole.length - 1]);
    expect(KEYBOARD).toBeLessThan(rrwebIdOf(1));
  });
});

describe("which keys the keyboard has", () => {
  it.each([
    ["android", "text", ["?123", ",", "."], 34],
    ["android", "textarea", ["?123", ",", "."], 34],
    ["android", "email", ["?123", "@", "."], 34],
    ["android", "url", ["?123", "/", "."], 34],
    ["android", "search", ["?123", ",", "."], 34],
    ["android", "number", [..."123-456789,0."], 16],
    ["android", "tel", [..."123-456789", "* #", "0 +", "."], 16],
    ["ios", "text", ["123"], 31],
    ["ios", "textarea", ["123"], 31],
    ["ios", "email", ["123", "@", "."], 33],
    ["ios", "url", ["123", ".", "/", ".com"], 33],
    ["ios", "search", ["123"], 31],
    ["ios", "number", [..."1234567890"], 10],
    ["ios", "tel", [..."123456789", "+ * #", "0"], 10],
  ])("on %s for %s (rules 12 and 16)", (platform, kind, signs, keys) => {
    const picture = pictureFor(kind, { platform });
    expect(signsOf(picture)).toEqual(signs);
    expect(keysOf(picture)).toBe(keys);
  });

  it("shows a magnifying glass for a search, and not for a text (rule 12)", () => {
    expect(pictureFor("search")).not.toBe(pictureFor("text"));
    expect(pictureFor("textarea")).toBe(pictureFor("text"));
  });

  it.each(["password", "select", "other"])(
    "shows the plain box for %s (rules 13 and 24)",
    (kind) => {
      const picture = pictureFor(kind);
      expect(keysOf(picture)).toBe(0);
      expect(picture).toContain("<path");
    },
  );

  it("shows the plain box without a focus event, and for a low keyboard (rule 13)", () => {
    const unknown = convertEvents([
      meta(),
      snapshot([input(5, "text")]),
      open(),
    ]);
    expect(keysOf(pictureOf(styleAfter(unknown)))).toBe(0);
    const low = pictureFor("text", {}, 55);
    expect(keysOf(low)).toBe(0);
    expect(low).toContain("height='55'");
  });

  it("changes with a focus event that comes after the keyboard event (rule 14)", () => {
    const converter = new Converter();
    converter.convertAll([meta(), snapshot([input(5, "number")]), open()]);
    const out = converter.convert(focus(5));
    expect(out).toHaveLength(2);
    expect(out[1]?.timestamp).toBe(2100);
    expect(signsOf(pictureOf(styleAfter(out)))).toContain("7");
  });

  it("goes from letters to digits without the plain box between (rules 11 and 14)", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([input(5, "text"), input(6, "number")]),
      focus(5, 1500),
      open(),
    ]);
    expect(converter.convert(blur(5, 3000))).toHaveLength(1);
    const out = converter.convert(focus(6, 3000));
    expect(signsOf(pictureOf(styleAfter(out)))).toHaveLength(13);
  });

  it("follows the kind of the input when a UI change gives it another (rule 14)", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([input(5, "text")]),
      focus(5, 1500),
      open(),
    ]);
    const out = converter.convert(
      change({ attributes: [{ id: 5, attributes: { inputType: "email" } }] }),
    );
    expect(signsOf(pictureOf(styleAfter(out)))).toEqual(["?123", "@", "."]);
  });

  it("keeps the keys when a UI change takes the input away (rule 11)", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([input(5, "number")]),
      focus(5, 1500),
      open(),
    ]);
    expect(converter.convert(change({ removes: [{ id: 5 }] }))).toHaveLength(1);
  });

  it("keeps the focused input over a full snapshot that holds it, and forgets it otherwise (rule 15)", () => {
    const start = [
      meta(),
      snapshot([input(5, "number")]),
      focus(5, 1500),
      open(),
    ];
    const kept = convertEvents([
      ...start,
      snapshot([input(5, "number")], 3000),
    ]);
    expect(signsOf(pictureOf(styleAfter(kept)))).toHaveLength(13);
    const gone = convertEvents([
      ...start,
      snapshot([input(8, "number")], 3000),
    ]);
    expect(keysOf(pictureOf(styleAfter(gone)))).toBe(0);
  });
});

describe("how the keyboard looks", () => {
  it("follows `os`, and otherwise `platform` (rule 17)", () => {
    const ios = pictureFor("text", { platform: "ios" });
    const android = pictureFor("text", { platform: "android" });
    expect(ios).not.toBe(android);
    for (const platform of ["flutter", "kmp"]) {
      expect(pictureFor("text", { platform, os: "ios" })).toBe(ios);
      expect(pictureFor("text", { platform, os: "android" })).toBe(android);
    }
  });

  it("is the plain box for a system that is neither (rule 17)", () => {
    expect(keysOf(pictureFor("text", { platform: "flutter" }))).toBe(0);
    expect(keysOf(pictureFor("text", { platform: "kmp", os: "macos" }))).toBe(
      0,
    );
  });

  it("keeps the size of an iPhone's keys when the keyboard is higher (rule 20)", () => {
    const heights = (picture: string) =>
      new Set(
        [...picture.matchAll(/<rect x=[^>]* height='([\d.]+)'/g)].map(
          (m) => m[1],
        ),
      );
    const ios = { platform: "ios" };
    expect(heights(pictureFor("text", ios, 318))).toEqual(new Set(["45"]));
    expect(heights(pictureFor("text", ios, 345))).toEqual(new Set(["45"]));
    expect(heights(pictureFor("number", ios, 318))).toEqual(new Set(["50"]));
  });

  it("puts Android's keys where Gboard has them, and scales them with its height (rule 20)", () => {
    const rowsAt = (height: number) => [
      ...new Set(
        [
          ...pictureFor("text", {}, height).matchAll(
            /<rect x='[\d.]+' y='([\d.]+)' width='[\d.]+' height='([\d.]+)'/g,
          ),
        ].map((m) => `${m[1]} ${m[2]}`),
      ),
    ];
    // 336 points is what a phone with Gboard's own height records.
    expect(rowsAt(336)).toEqual([
      "51 47.3",
      "110.3 47.3",
      "169.5 47.3",
      "228.8 47.3",
    ]);
    expect(rowsAt(672)[0]).toBe("102 94.5");
    // A lower one, as on a phone held sideways, is filled.
    expect(rowsAt(200)[0]).toMatch(/^8 /);
  });

  it("keeps every key inside a keyboard of any height (rule 20)", () => {
    for (const platform of ["android", "ios"])
      for (const kind of ["text", "number", "tel"])
        for (const height of [120, 180, 260, 290, 318, 420]) {
          const picture = pictureFor(kind, { platform }, height);
          const boxes = [
            ...picture.matchAll(
              /<rect x='([\d.-]+)' y='([\d.-]+)' width='([\d.-]+)' height='([\d.-]+)'/g,
            ),
          ].map(
            (m) => m.slice(1).map(Number) as [number, number, number, number],
          );
          expect(boxes.length).toBeGreaterThan(9);
          for (const [x, y, w, h] of boxes) {
            expect(Math.min(x, y)).toBeGreaterThan(0);
            expect(Math.min(w, h)).toBeGreaterThan(8);
            expect(x + w).toBeLessThan(411);
            expect(y + h).toBeLessThan(height);
          }
        }
  });

  it("loads nothing (rule 21)", () => {
    const events = [
      meta(),
      snapshot([input(5, "text")]),
      focus(5, 1500),
      open(),
    ];
    const urls = styleAfter(convertEvents(events))?.match(/url\("[^"]{0,18}/g);
    expect(urls).toEqual(['url("data:image/svg+xml']);
  });
});

describe("the language of the keyboard", () => {
  const inLanguage = (
    language: unknown,
    { kind = "text", platform = "ios", height = 318 } = {},
  ) =>
    pictureOf(
      styleAfter(
        convertEvents([
          meta({ platform, locale: "ar" }),
          snapshot([input(5, kind)]),
          focus(5, 1500),
          keyboard({ visible: true, height, language }),
        ]),
      ),
    );
  const lettersOf = (picture: string) =>
    signsOf(picture)
      .filter((sign) => /^[\p{L}'´]$/u.test(sign))
      .join("");

  const english = "qwertyuiopasdfghjklzxcvbnm";
  const androidArabic = "ضصثقفغعهخحجشسيبلاتنمكطذءؤرىةوزظد";
  const iosArabic = "ضصثقفغعهخحجشسيبلاتنمكةءظطذدزروى";
  it.each([
    ["android", "en-US", english],
    ["android", "fr-002", "azertyuiopqsdfghjklmwxcvbn'"],
    ["android", "de-DE", "qwertzuiopasdfghjklyxcvbnm"],
    ["android", "ar-SA", androidArabic],
    ["ios", "en-GB", english],
    ["ios", "fr-FR", "azertyuiopqsdfghjklmwxcvbn´"],
    ["ios", "de-DE", "qwertzuiopüasdfghjklöäyxcvbnm"],
    ["ios", "ar", iosArabic],
    ["ios", "ar-Arab-EG", iosArabic],
  ])(
    "draws the letters of %s for %s, in their order (rules 33 and 34)",
    (platform, tag, all) => {
      expect(lettersOf(inLanguage(tag, { platform }))).toBe(all);
    },
  );

  it("has no letters on a keyboard that is neither look", () => {
    const picture = inLanguage("en-US", { platform: "kmp" });
    expect(lettersOf(picture)).toBe("");
  });

  it.each([
    undefined,
    null,
    7,
    "",
    "not a tag",
    "constructor",
    "ja",
    "fr-CA",
    "fr-CH",
    "de-CH",
    "ar-Latn",
    "zz",
  ])(
    "leaves the keys blank for %s, whatever `locale` says (rules 34 and 35)",
    (tag) => {
      expect(inLanguage(tag)).toBe(
        pictureFor("text", { platform: "ios" }, 318),
      );
    },
  );

  it("has a shift key only where the script has capitals (rule 36)", () => {
    const shift = "M12 4 4 12h4v7h8v-7h4z";
    expect(inLanguage("de")).toContain(shift);
    expect(inLanguage("ar")).not.toContain(shift);
  });

  it("keeps what the kind of input decides (rule 36)", () => {
    expect(signsOf(inLanguage("fr", { kind: "email" }))).toContain("@");
    for (const kind of ["number", "tel", "password"])
      expect(inLanguage("ar", { kind })).toBe(
        pictureFor(kind, { platform: "ios" }, 318),
      );
  });

  it("changes the letters when only the language changes (rules 28 and 37)", () => {
    const say = (language: string | undefined, timestamp: number) =>
      keyboard({ visible: true, height: 318, language }, timestamp);
    const start = [
      meta(),
      snapshot([input(5, "text")]),
      focus(5, 1500),
      say("en-US", 2000),
    ];
    const arabic = convertEvents([...start, say("ar", 3000)]);
    const last = arabic.at(-1);
    expect(last?.timestamp).toBe(3000);
    expect(mutationOf(last).attributes).toHaveLength(1);
    expect(lettersOf(pictureOf(styleAfter(arabic)))).toMatch(/^ضصث/);
    const unknown = convertEvents([
      ...start,
      say("ar", 3000),
      say(undefined, 4000),
    ]);
    expect(lettersOf(pictureOf(styleAfter(unknown)))).toBe("");
    // Another country's tag of the same layout changes nothing on the page.
    expect(convertEvents([...start, say("en-GB", 3000)])).toHaveLength(
      convertEvents(start).length + 1,
    );
  });

  it("keeps every key inside the keyboard, for every layout", () => {
    for (const platform of ["android", "ios"])
      for (const language of ["en", "fr", "de", "ar"])
        for (const kind of ["text", "email", "url"])
          for (const height of [180, 318]) {
            const picture = inLanguage(language, { kind, platform, height });
            let row = { y: 0, end: 0 };
            for (const [, x, y, w] of picture.matchAll(
              /<rect x='([\d.-]+)' y='([\d.-]+)' width='([\d.-]+)'/g,
            )) {
              if (Number(y) !== row.y) row = { y: Number(y), end: 0 };
              expect(Number(x)).toBeGreaterThan(row.end);
              expect(Number(w)).toBeGreaterThan(20);
              row.end = Number(x) + Number(w);
              expect(row.end).toBeLessThan(411);
            }
          }
  });
});

describe("what an input says of its keys", () => {
  const withKeys = (
    keys: Record<string, unknown>,
    { kind = "text", platform = "ios", language = undefined as unknown } = {},
  ) =>
    pictureOf(
      styleAfter(
        convertEvents([
          meta({ platform }),
          snapshot([{ ...input(5, kind), ...keys }]),
          focus(5, 1500),
          keyboard({ visible: true, height: 318, language }),
        ]),
      ),
    );
  const BLUE = "#007aff";
  const usual = (kind: string) => pictureFor(kind, { platform: "ios" }, 318);

  it.each([
    ["done", "M5 13l4.5 5.5L19 5.5", true, "M5 13l4.5"],
    ["go", "M4 12h16", true, "M4 12h16"],
    ["join", "M4 12h16", true, "M4 12h16"],
    ["route", "M4 12h16", true, "M4 12h16"],
    ["send", "M12 20V4", true, "M4 5l17 7"],
    ["search", "M10 4a6", true, "M10 4a6"],
    ["next", "M10 5.5l5", false, "M3 12h13"],
    ["continue", "M10 5.5l5", false, "M3 12h13"],
  ])("draws the return key %s (rule 39)", (enterKey, sign, isBlue, android) => {
    const picture = withKeys({ enterKey });
    expect(picture).toContain(sign);
    expect(picture.includes(BLUE)).toBe(isBlue);
    // Android has it on its digits too.
    for (const kind of ["text", "number", "tel"])
      expect(withKeys({ enterKey }, { platform: "android", kind })).toContain(
        android,
      );
  });

  it("draws the usual return key without one, or for one it does not know (rule 39)", () => {
    for (const enterKey of [undefined, "emergency", 4, null]) {
      expect(withKeys({ enterKey })).toBe(usual("text"));
      expect(withKeys({ enterKey }, { kind: "search" })).toBe(usual("search"));
    }
    expect(withKeys({ enterKey: "done" }, { kind: "search" })).not.toContain(
      "M10 4a6",
    );
  });

  it("draws the page of digits and signs (rule 40)", () => {
    const keys = { keyboard: "numbers-and-signs" };
    const all = [..."1234567890-/:;()$", "&amp;", "@", "\u201d", "#+="];
    const picture = withKeys(keys, { kind: "number", language: "en-US" });
    expect(signsOf(picture)).toEqual([...all, ...".,?!\u2019", "ABC"]);
    expect(keysOf(picture)).toBe(30);
    // No letter without the language, and none of another script.
    for (const language of [undefined, "ar"])
      expect(signsOf(withKeys(keys, { kind: "number", language }))).toEqual([
        ...all,
        ...".,?!\u2019",
      ]);
  });

  it("draws letters for a keyboard of names and phone numbers (rule 40)", () => {
    expect(withKeys({ keyboard: "text" }, { kind: "tel" })).toBe(usual("text"));
  });

  it("draws digits for a date and a time (rule 40)", () => {
    const zeroRow = (name: string, platform = "android") =>
      signsOf(withKeys({ keyboard: name }, { platform })).slice(-3);
    expect(zeroRow("date")).toEqual(["/", "0", "."]);
    expect(zeroRow("time")).toEqual([":", "0", "."]);
    expect(zeroRow("date", "ios")).toEqual(["8", "9", "0"]);
  });

  it("draws a point and a blue arrow for a web search (rule 40)", () => {
    const picture = withKeys({ keyboard: "web-search" }, { kind: "url" });
    expect(signsOf(picture)).toEqual(["123", "."]);
    expect(picture).toContain(BLUE);
    expect(picture).toContain("M4 12h16");
    // iOS draws that key whatever the app asks for.
    expect(
      withKeys({ keyboard: "web-search", enterKey: "done" }, { kind: "url" }),
    ).toBe(picture);
  });

  it("keeps the usual keys for a keyboard it does not know, and a password's plain box (rules 13 and 40)", () => {
    expect(withKeys({ keyboard: "other" }, { kind: "tel" })).toBe(usual("tel"));
    expect(
      withKeys({ keyboard: "text", enterKey: "go" }, { kind: "password" }),
    ).toBe(usual("password"));
  });

  it("changes the return key when the focus goes to another input (rule 14)", () => {
    const events = convertEvents([
      meta({ platform: "ios" }),
      snapshot([input(5, "text"), { ...input(6, "text"), enterKey: "send" }]),
      focus(5, 1500),
      open(318),
      focus(6, 3000),
    ]);
    expect(events.at(-1)?.timestamp).toBe(3000);
    expect(pictureOf(styleAfter(events))).toContain("M12 20V4");
  });

  it("keeps every key inside the keyboard", () => {
    for (const platform of ["android", "ios"])
      for (const name of ["numbers-and-signs", "web-search", "date"]) {
        const picture = withKeys({ keyboard: name }, { platform });
        let row = { y: 0, end: 0 };
        for (const [, x, y, w] of picture.matchAll(
          /<rect x='([\d.-]+)' y='([\d.-]+)' width='([\d.-]+)'/g,
        )) {
          if (Number(y) !== row.y) row = { y: Number(y), end: 0 };
          expect(Number(x)).toBeGreaterThan(row.end);
          expect(Number(w)).toBeGreaterThan(20);
          row.end = Number(x) + Number(w);
          expect(row.end).toBeLessThan(411);
        }
      }
  });
});

describe("privacy of the keyboard", () => {
  it("does not change when the user types, and never holds the value (rules 22 and 23)", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([input(5, "text")]),
      focus(5, 1500),
      open(),
    ]);
    const out = converter.convert({
      type: 3,
      timestamp: 2500,
      data: { source: 5, id: 5, text: "secret", isChecked: false },
    });
    expect(out).toHaveLength(1);
    const again = converter.convert(
      snapshot([input(5, "text", "secret")], 2600),
    );
    expect(pictureOf(styleAfter(again))).not.toContain("secret");
  });
});

describe("the option `keyboard`", () => {
  const events = [
    meta(),
    snapshot([input(5, "text")]),
    focus(5, 1500),
    open(),
    snapshot([input(5, "text")], 3000),
    close(),
  ];
  const drawnWith = (options?: ConvertOptions) =>
    convertEvents(events, options).filter((event) =>
      JSON.stringify(event.data).includes('"rrm-keyboard"'),
    ).length;

  it("draws the keyboard by default and with `true` (rule 25)", () => {
    expect(drawnWith()).toBe(2);
    expect(drawnWith({ keyboard: true })).toBe(2);
  });

  it("draws none with `false`, and passes the events on (rule 25)", () => {
    const out = convertEvents(events, { keyboard: false });
    expect(drawnWith({ keyboard: false })).toBe(0);
    expect(out).toHaveLength(events.length);
    expect(out[3]).toEqual(events[3]);
    expect(out[5]).toEqual(events[5]);
  });
});
