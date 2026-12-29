// Which letters are on the keys of the stand-in for the phone's keyboard
// (feature spec 017, rules 33 to 38).

import type { KeyboardLook } from "./keyboard-keys.ts";

/** The letters of a keyboard, from its top row down. */
export interface Letters {
  rows: readonly (readonly string[])[];
  /** Whether the keyboard has a shift key. A script without capitals has none. */
  hasShift: boolean;
}

interface Layout extends Letters {
  /** The script the letters are of, as a language tag names it. */
  script: string;
}

const latin = (...rows: string[]): Layout => ({
  script: "Latn",
  hasShift: true,
  rows: rows.map((row) => [...row]),
});
const arabic = (...rows: string[]): Layout => ({
  script: "Arab",
  hasShift: false,
  rows: rows.map((row) => [...row]),
});

/**
 * The letters as Gboard and as the keyboard of iOS have them, by language:
 * small ones, whatever shift was.
 */
const LAYOUTS: Record<KeyboardLook, Readonly<Record<string, Layout>>> = {
  android: {
    en: latin("qwertyuiop", "asdfghjkl", "zxcvbnm"),
    fr: latin("azertyuiop", "qsdfghjklm", "wxcvbn'"),
    de: latin("qwertzuiop", "asdfghjkl", "yxcvbnm"),
    ar: arabic("ضصثقفغعهخحج", "شسيبلاتنمكط", "ذءؤرىةوزظد"),
  },
  ios: {
    en: latin("qwertyuiop", "asdfghjkl", "zxcvbnm"),
    fr: latin("azertyuiop", "qsdfghjklm", "wxcvbn´"),
    de: latin("qwertzuiopü", "asdfghjklöä", "yxcvbnm"),
    ar: arabic("ضصثقفغعهخحج", "شسيبلاتنمكة", "ءظطذدزروى"),
  },
};

/** Keyboards that are laid out another way than the language's first one. */
const OTHER_LAYOUTS = new Set(["fr-CA", "fr-CH", "de-CH"]);

/** The letters for a keyboard's language, or null when it is not known or has no layout here. */
export function lettersFor(
  look: KeyboardLook | null,
  language: unknown,
): Letters | null {
  if (!look || typeof language !== "string") return null;
  let tag: Intl.Locale;
  try {
    tag = new Intl.Locale(language);
  } catch {
    return null;
  }
  const layouts = LAYOUTS[look];
  const layout = Object.hasOwn(layouts, tag.language)
    ? layouts[tag.language]
    : undefined;
  if (!layout) return null;
  if (tag.script && tag.script !== layout.script) return null;
  return OTHER_LAYOUTS.has(`${tag.language}-${tag.region}`) ? null : layout;
}
