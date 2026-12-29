// Which keys the stand-in for the phone's keyboard has, and what is on them
// (feature spec 017). keyboard.ts draws them.

import type { Letters } from "./keyboard-letters.ts";

/** Whose keyboard the picture looks like. */
export type KeyboardLook = "android" | "ios";

/** Which keys the picture has. `plain` has none, and shows a small keyboard in their place. */
export type KeyboardLayout =
  | "text"
  | "email"
  | "url"
  | "search"
  | "web-search"
  | "signs"
  | "number"
  | "tel"
  | "date"
  | "time"
  | "plain";

const LAYOUTS: ReadonlyMap<unknown, KeyboardLayout> = new Map([
  ["text", "text"],
  ["textarea", "text"],
  ["email", "email"],
  ["url", "url"],
  ["search", "search"],
  ["number", "number"],
  ["tel", "tel"],
]);

/** The layouts for an input that says itself which keys its keyboard has. */
const OWN_LAYOUTS: ReadonlyMap<unknown, KeyboardLayout> = new Map([
  ["text", "text"],
  ["web-search", "web-search"],
  ["numbers-and-signs", "signs"],
  ["date", "date"],
  ["time", "time"],
]);

/** What a recording says about the keys of an input. */
export interface InputKeys {
  inputType?: unknown;
  keyboard?: unknown;
  enterKey?: unknown;
}

/** What is drawn on the return key. */
export type EnterKey = "enter" | "done" | "go" | "send" | "search" | "next";

const ENTER_KEYS: ReadonlyMap<unknown, EnterKey> = new Map([
  ["done", "done"],
  ["go", "go"],
  ["join", "go"],
  ["route", "go"],
  ["send", "send"],
  ["search", "search"],
  ["next", "next"],
  ["continue", "next"],
]);

/** A keyboard lower than this is most often a bar of shortcuts over a keyboard that is plugged in. */
const LOWEST_WITH_KEYS = 120;

/** The layout for an input. A password, and a kind the converter does not know, get no keys. */
export function layoutFor(
  input: InputKeys | undefined,
  height: number,
): KeyboardLayout {
  const usual = LAYOUTS.get(input?.inputType);
  if (!usual || height < LOWEST_WITH_KEYS) return "plain";
  return OWN_LAYOUTS.get(input?.keyboard) ?? usual;
}

/**
 * The return key of an input: the one the recording names, or else the usual one of its layout. A
 * web search has one key only: iOS draws it whatever the app asks for.
 */
export const enterKeyFor = (
  input: InputKeys | undefined,
  layout: KeyboardLayout,
): EnterKey =>
  layout === "web-search"
    ? "go"
    : (ENTER_KEYS.get(input?.enterKey) ??
      (layout === "search" ? "search" : "enter"));

/** Whether a layout has letter keys, or a key that leads to them, so that the keyboard's language says something about it. */
export const hasLetters = (layout: KeyboardLayout): boolean =>
  !WITHOUT_LETTERS.has(layout);

const WITHOUT_LETTERS: ReadonlySet<KeyboardLayout> = new Set([
  "number",
  "tel",
  "date",
  "time",
  "plain",
]);

/** The converter's own small pictures, as lines in a box of 24 by 24. */
export const ICONS = {
  shift: "M12 4 4 12h4v7h8v-7h4z",
  delete: "M8 5h13v14H8l-6-7zM11 9l6 6M17 9l-6 6",
  enter: "M20 6v7H5M9 9l-4 4 4 4",
  done: "M5 13l4.5 5.5L19 5.5",
  go: "M4 12h16M14 6l6 6-6 6",
  send: "M12 20V4M6 10l6-6 6 6",
  next: "M10 5.5l5 6.5-5 6.5",
  // Send and next as Android has them.
  plane: "M4 5l17 7-17 7 3-7zM7 12h7",
  tab: "M3 12h13M11 7l5 5-5 5M20.5 6v12",
  space: "M5 10v4.5h14V10",
  search: "M10 4a6 6 0 1 0 0 12a6 6 0 1 0 0-12zM14.5 14.5 20 20",
  smile:
    "M12 2a10 10 0 1 0 0 20a10 10 0 1 0 0-20zM9 9v.8M15 9v.8M6.8 13h10.4a5.3 5.3 0 0 1-10.4 0z",
  microphone:
    "M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3zM5.5 10v2a6.5 6.5 0 0 0 13 0v-2M12 18.5V22M8.5 22h7",
  keyboard:
    "M4 6h16a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2zM6 10h.01M10 10h.01M14 10h.01M18 10h.01M8 14h8",
};
export type Icon = keyof typeof ICONS;

export interface Key {
  /** How wide the key is, in the letter keys of a row of ten. A key without a width shares the room that is left. */
  units?: number;
  /** A letter key is as wide as the longest row of letters lets it be. */
  isLetter?: boolean;
  /** An `action` is a return key that does more than go to the next line or the next input. */
  kind?: "special" | "enter" | "action" | "gap" | "bare";
  sign?: string;
  icon?: Icon;
  /** Half circles at its ends. */
  isPill?: boolean;
}

const signs = (text: string): Key[] => [...text].map((sign) => ({ sign }));

/** How many letter keys a full row has, when the letters are not known. */
export const LETTERS_IN_A_ROW = 10;

/** The keys of a keyboard whose language is not known. */
const BLANK: Letters = {
  rows: [LETTERS_IN_A_ROW, LETTERS_IN_A_ROW - 1, LETTERS_IN_A_ROW - 3].map(
    (count) => Array<string>(count).fill(""),
  ),
  hasShift: true,
};

/** The page of digits and signs. Its last row of signs has wider keys. */
const SIGNS = ["1234567890", "-/:;()$&@\u201d", ".,?!\u2019"];

const ANDROID_ICONS: Partial<Record<EnterKey, Icon>> = {
  next: "tab",
  send: "plane",
};

const enterOf = (name: EnterKey, look: KeyboardLook): Key => ({
  kind: name === "enter" || name === "next" ? "enter" : "action",
  icon: (look === "android" && ANDROID_ICONS[name]) || name,
  isPill: look === "android",
});

/** The signs beside Android's space key, before and after it. Every other layout has a comma and a point. */
const BESIDE_SPACE: Partial<Record<KeyboardLayout, [string, string]>> = {
  email: ["@", "."],
  url: ["/", "."],
};

function letterRows(
  layout: KeyboardLayout,
  look: KeyboardLook,
  { rows, hasShift }: Letters,
  enterKey: EnterKey,
): Key[][] {
  // The last row of iOS, as its keyboards for these kinds of input have it.
  const iosMiddle: Key[] =
    layout === "url"
      ? [...signs("./"), { sign: ".com" }]
      : layout === "email"
        ? [{}, ...signs("@.").map((key) => ({ ...key, units: 1.28 }))]
        : layout === "web-search"
          ? [{}, { sign: ".", units: 1 }]
          : [{}];
  const enter = enterOf(enterKey, look);
  const letters = rows.map((row) =>
    row.map((sign): Key => ({ isLetter: true, sign })),
  );
  const top = letters.slice(0, -1);
  const last = letters.at(-1) ?? [];
  if (look === "ios") {
    return [
      ...top,
      [
        ...(hasShift
          ? ([
              { kind: "special", units: 1.35, icon: "shift" },
              { kind: "gap" },
            ] satisfies Key[])
          : []),
        ...last,
        { kind: "gap" },
        { kind: "special", units: 1.35, icon: "delete" },
      ],
      [
        { kind: "special", units: 2.75, sign: "123" },
        ...iosMiddle,
        { ...enter, units: layout === "web-search" ? 1.9 : 2.75 },
      ],
    ];
  }
  const [left, right] = BESIDE_SPACE[layout] ?? [",", "."];
  return [
    ...top,
    [
      ...(hasShift ? [{ kind: "special", icon: "shift" } as const] : []),
      ...last,
      { kind: "special", icon: "delete" },
    ],
    androidBottom("?123", left, right, enter),
  ];
}

/** The last row of Android's letters and signs, with two signs and the emoji key beside the space key. */
const androidBottom = (
  sign: string,
  left: string,
  right: string,
  enter: Key,
): Key[] => [
  { kind: "special", units: 1.57, sign, isPill: true },
  { kind: "special", units: 1, sign: left },
  { units: 1, icon: "smile" },
  {},
  { kind: "special", units: 1, sign: right },
  { ...enter, units: 1.57 },
];

/** The page of digits and signs, whose key to the letters is blank where those are not known to be A, B and C. */
function signRows(look: KeyboardLook, enter: Key, isLatin: boolean): Key[][] {
  const [digits, first, last] = SIGNS.map(signs) as [Key[], Key[], Key[]];
  const units = look === "ios" ? 1.35 : 1.5;
  const abc = isLatin ? "ABC" : "";
  return [
    digits.map((key) => ({ ...key, isLetter: true })),
    first.map((key) => ({ ...key, isLetter: true })),
    [
      { kind: "special", units, sign: "#+=" },
      { kind: "gap" },
      ...last.map((key) => ({ ...key, units: 1.45 })),
      { kind: "gap" },
      { kind: "special", units, icon: "delete" },
    ],
    look === "ios"
      ? [
          { kind: "special", units: 2.75, sign: abc },
          {},
          { ...enter, units: 2.75 },
        ]
      : androidBottom(abc, ",", ".", enter),
  ];
}

/** The rows of keys of a layout that has any. `letters` is null when the language is not known. */
export function rowsOfKeys(
  layout: KeyboardLayout,
  look: KeyboardLook,
  letters: Letters | null,
  enterKey: EnterKey,
): Key[][] {
  if (!hasLetters(layout)) return digitRows(layout, look, enterKey);
  // Only an alphabet with capitals has its letters called ABC here.
  return layout === "signs"
    ? signRows(look, enterOf(enterKey, look), letters?.hasShift === true)
    : letterRows(layout, look, letters ?? BLANK, enterKey);
}

/** The signs beside the 0 of Android's digits. */
const BESIDE_ZERO: Partial<Record<KeyboardLayout, [string, string, string]>> = {
  tel: ["* #", "0 +", "."],
  date: ["/", "0", "."],
  time: [":", "0", "."],
};

function digitRows(
  layout: KeyboardLayout,
  look: KeyboardLook,
  enterKey: EnterKey,
): Key[][] {
  const digits = [signs("123"), signs("456"), signs("789")];
  if (look === "ios") {
    return [
      ...digits,
      [
        layout === "tel" ? { kind: "bare", sign: "+ * #" } : { kind: "gap" },
        ...signs("0"),
        { kind: "bare", icon: "delete" },
      ],
    ];
  }
  const zero = (BESIDE_ZERO[layout] ?? [",", "0", "."]).map((sign) => ({
    sign,
  }));
  const last: Key[] = [
    { kind: "special", sign: "-" },
    { kind: "special", icon: "space" },
    { kind: "special", icon: "delete" },
    enterOf(enterKey, look),
  ];
  return [...digits, zero].map((row, index) =>
    [...row, last[index] as Key].map((key) => ({ ...key, isPill: true })),
  );
}
