// The fonts the replay supplies: the same faces as the collector's replay
// (apps/collector-service/src/lib/replayFonts.ts). The site has its own copy
// because it imports nothing from the collector.
//
// The converter names the font a device drew
// its text with (specs/format/rrweb-mapping.md, "Fonts") and does not supply
// it: the page that plays the recording does. These are the fonts of a stock
// Android, which are open fonts; a recording made in another font falls back
// to the browser's own.
//
// The rules go to rrweb's player as `insertStyleRules`, its own option for
// adding style rules to the replayed page.
//
// Droid Sans Mono, Android's monospace font, is not published as a package.
// The browser's monospace font stands in for it; both are 0.6 em wide a letter.

import dancingScript from "@fontsource-variable/dancing-script/files/dancing-script-latin-wght-normal.woff2?url";
import notoSerifItalic from "@fontsource-variable/noto-serif/files/noto-serif-latin-wght-italic.woff2?url";
import notoSerif from "@fontsource-variable/noto-serif/files/noto-serif-latin-wght-normal.woff2?url";
import robotoExtItalic from "@fontsource-variable/roboto/files/roboto-latin-ext-wght-italic.woff2?url";
import robotoExt from "@fontsource-variable/roboto/files/roboto-latin-ext-wght-normal.woff2?url";
import robotoItalic from "@fontsource-variable/roboto/files/roboto-latin-wght-italic.woff2?url";
import roboto from "@fontsource-variable/roboto/files/roboto-latin-wght-normal.woff2?url";

/** The characters each file holds, as its package declares them. Other scripts use the browser's fonts. */
const LATIN =
  "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD";
const LATIN_EXT =
  "U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308,U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF";

interface Face {
  family: string;
  url: string;
  /** The weights the file holds: it is a variable font. */
  weight: string;
  italic?: boolean;
  range: string;
}

const FACES: Face[] = [
  { family: "Roboto", url: roboto, weight: "100 900", range: LATIN },
  {
    family: "Roboto",
    url: robotoItalic,
    weight: "100 900",
    italic: true,
    range: LATIN,
  },
  { family: "Roboto", url: robotoExt, weight: "100 900", range: LATIN_EXT },
  {
    family: "Roboto",
    url: robotoExtItalic,
    weight: "100 900",
    italic: true,
    range: LATIN_EXT,
  },
  { family: "Noto Serif", url: notoSerif, weight: "100 900", range: LATIN },
  {
    family: "Noto Serif",
    url: notoSerifItalic,
    weight: "100 900",
    italic: true,
    range: LATIN,
  },
  {
    family: "Dancing Script",
    url: dancingScript,
    weight: "400 700",
    range: LATIN,
  },
];

/** The names of the fonts the replay can draw. */
export const REPLAY_FONTS = [...new Set(FACES.map((face) => face.family))];

/**
 * One `@font-face` rule per file. The replayed page is a frame with no address
 * of its own, so every file is named by its whole address.
 */
export function replayFontRules(origin: string): string[] {
  return FACES.map(
    (face) =>
      `@font-face { font-family: "${face.family}"; font-style: ${face.italic ? "italic" : "normal"}; font-weight: ${face.weight}; ` +
      `font-display: swap; src: url("${new URL(face.url, origin).href}") format("woff2"); unicode-range: ${face.range}; }`,
  );
}
