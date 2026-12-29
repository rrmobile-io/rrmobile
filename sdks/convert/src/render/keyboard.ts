// The stand-in for the phone's keyboard, as a picture (feature spec 017).
//
// No SDK records the keyboard, only when it is open and how high it is. The
// picture is the converter's own drawing, and is no copy of a real keyboard.
// Its letter keys are blank unless the recording says which language the
// keyboard had.

import {
  hasLetters,
  ICONS,
  LETTERS_IN_A_ROW,
  rowsOfKeys,
} from "./keyboard-keys.ts";
import type {
  EnterKey,
  Icon,
  Key,
  KeyboardLayout,
  KeyboardLook,
} from "./keyboard-keys.ts";
import type { Letters } from "./keyboard-letters.ts";

interface Look {
  background: string;
  /** How round the two upper corners of the keyboard are. */
  corners: number;
  key: string;
  /** Shift, delete and the like. */
  special: string;
  enter: string;
  /** A return key that does more than go on, such as search, and what is drawn on it. */
  action: string;
  actionInk: string;
  radius: number;
}

const INK = "#26282c";
const FAINT_INK = "#6b7079";

const LOOKS: Record<KeyboardLook, Look> = {
  android: {
    background: "#ededf6",
    corners: 0,
    key: "#ffffff",
    special: "#dce2f9",
    enter: "#dce2f9",
    action: "#dce2f9",
    actionInk: INK,
    radius: 6,
  },
  ios: {
    background: "#e2e3e7",
    corners: 27,
    key: "#ffffff",
    special: "#ffffff",
    enter: "#ffffff",
    action: "#007aff",
    actionInk: "#ffffff",
    radius: 8,
  },
};

/** Where the keys are: how high one is, the room between two rows and two columns, and the room around them. */
interface Place {
  keyHeight: number;
  gap: number;
  bottom: number;
  side: number;
  columnGap: number;
  /** Whether the room under the keys holds the signs of a phone's bar. */
  hasBar: boolean;
}

/**
 * An iPhone upright keeps a bar free under the keys, and its keys have one
 * size: a higher keyboard has more room over them, where iOS suggests words.
 * An Android phone upright has a row of tools over the keys and the system's
 * bar under them. They grow with the keyboard, whose height the user can set.
 * Every other keyboard is filled with its keys.
 */
function placeOf(
  look: KeyboardLook,
  isDigits: boolean,
  width: number,
  height: number,
  count: number,
): Place {
  const isUpright = width < 500 && height >= (look === "ios" ? 290 : 250);
  const scale = height / GBOARD.height;
  const place =
    look === "ios"
      ? {
          top: isUpright ? 22 : 8,
          gap: isDigits ? 6 : 11,
          bottom: isUpright ? 78 : 8,
          side: 8,
          columnGap: 6,
        }
      : {
          top: isUpright ? GBOARD.top * scale : 8,
          gap: isUpright ? GBOARD.gap * scale : 9,
          bottom: isUpright
            ? GBOARD.bottom * scale
            : Math.max(8, height * 0.08),
          side: 5,
          columnGap: 6,
        };
  const { top, ...sizes } = place;
  const room = (height - top - place.bottom - (count - 1) * place.gap) / count;
  const isUprightIphone = look === "ios" && isUpright;
  return {
    ...sizes,
    keyHeight: isUprightIphone ? Math.min(room, isDigits ? 50 : 45) : room,
    hasBar: isUprightIphone && !isDigits,
  };
}

/** The sizes of Gboard on a phone held upright, in points: the rooms over, between and under its rows of keys. */
const GBOARD = { height: 336, top: 51, gap: 12, bottom: 60 };

const round = (value: number): number => Math.round(value * 10) / 10;

function icon(name: Icon, x: number, y: number, size: number, color: string) {
  const scale = Math.round((size / 24) * 1000) / 1000;
  return (
    `<path d='${ICONS[name]}' transform='translate(${round(x - size / 2)} ${round(y - size / 2)}) scale(${scale})' ` +
    `fill='none' stroke='${color}' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>`
  );
}

function drawKey(
  key: Key,
  look: Look,
  x: number,
  y: number,
  width: number,
  height: number,
): string {
  if (key.kind === "gap") return "";
  const middleX = x + width / 2;
  const middleY = y + height / 2;
  let out = "";
  if (key.kind !== "bare") {
    const radius = Math.min(
      key.isPill ? Infinity : look.radius,
      width / 2,
      height / 2,
    );
    out =
      `<rect x='${round(x)}' y='${round(y)}' width='${round(width)}' height='${round(height)}' ` +
      `rx='${round(radius)}' fill='${key.kind ? look[key.kind] : look.key}'/>`;
  }
  const ink = key.kind === "action" ? look.actionInk : INK;
  // A sign has one size in both directions, whatever the shape of its key.
  if (key.icon)
    out += icon(
      key.icon,
      middleX,
      middleY,
      Math.min(height * 0.55, width * 0.6, 24),
      ink,
    );
  if (key.sign) {
    const size =
      key.sign.length > 1
        ? Math.min(height * 0.4, width * 0.25, 18)
        : Math.min(height * 0.56, width * 0.72, 26);
    out +=
      `<text x='${round(middleX)}' y='${round(middleY)}' dy='.35em' text-anchor='middle' ` +
      `font-family='sans-serif' font-size='${round(size)}' fill='${ink}'>${key.sign.replace("&", "&amp;")}</text>`;
  }
  return out;
}

/** The keyboard as an SVG picture of exactly this size. */
export function keyboardPicture(
  lookName: KeyboardLook | null,
  layout: KeyboardLayout,
  width: number,
  height: number,
  letters: Letters | null = null,
  enterKey: EnterKey = "enter",
): string {
  const look = LOOKS[lookName ?? "android"];
  // The box reaches below the picture, so only its upper corners are round.
  const corners = Math.min(look.corners, height / 2);
  let inside = `<rect width='${round(width)}' height='${round(height + corners)}' rx='${round(corners)}' fill='${look.background}'/>`;
  if (!lookName || layout === "plain") {
    const size = Math.min(40, height * 0.6, width * 0.6);
    inside += icon("keyboard", width / 2, height / 2, size, FAINT_INK);
  } else {
    const isDigits = !hasLetters(layout);
    const rows = rowsOfKeys(layout, lookName, letters, enterKey);
    const place = placeOf(lookName, isDigits, width, height, rows.length);
    const { side, columnGap: gap } = place;
    const room = width - 2 * side;
    const unit = (room - (LETTERS_IN_A_ROW - 1) * gap) / LETTERS_IN_A_ROW;
    const longest = Math.max(
      LETTERS_IN_A_ROW,
      ...rows.map((row) => row.filter((key) => key.isLetter).length),
    );
    const letter = (room - (longest - 1) * gap) / longest;
    /** A key's own width, or undefined for one that shares the room that is left. */
    const widthOf = (key: Key) =>
      key.isLetter ? letter : key.units && key.units * unit;
    const pitch = place.keyHeight + place.gap;
    const top = height - place.bottom - rows.length * pitch + place.gap;
    rows.forEach((row, index) => {
      const gaps = (row.length - 1) * gap;
      const fixed = row.reduce((sum, key) => sum + (widthOf(key) ?? 0), 0);
      const open = row.filter((key) => widthOf(key) === undefined).length;
      const share = open ? (room - gaps - fixed) / open : 0;
      // A row of letters alone that is shorter than the others stands in the middle.
      let x = side + (open ? 0 : (room - gaps - fixed) / 2);
      const y = top + index * pitch;
      for (const key of row) {
        const keyWidth = widthOf(key) ?? share;
        inside += drawKey(key, look, x, y, keyWidth, place.keyHeight);
        x += keyWidth + gap;
      }
    });
    if (place.hasBar) {
      const y = height - place.bottom / 2;
      if (layout !== "signs") inside += icon("smile", 42, y, 30, INK);
      if (layout !== "url")
        inside += icon("microphone", width - 42, y, 30, INK);
    }
  }
  return `<svg xmlns='http://www.w3.org/2000/svg' width='${round(width)}' height='${round(height)}'>${inside}</svg>`;
}

/** The picture as a CSS `url()`. It is part of the recording's events, so a replay loads nothing for it. */
export const pictureUrl = (svg: string): string =>
  `url("data:image/svg+xml,${svg.replace(/[%#<>]/g, encodeURIComponent)}")`;
