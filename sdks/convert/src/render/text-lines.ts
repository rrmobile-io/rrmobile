// The lines of a text: where the device broke it, and how high they are.

import { isNumber } from "../style/css.ts";
import type { Wireframe, WireframeStyle } from "../types.ts";

export function validBreaks(value: unknown, length: number): number[] {
  if (!Array.isArray(value)) return [];
  return value
    .filter(
      (offset): offset is number =>
        Number.isInteger(offset) && offset > 0 && offset < length,
    )
    .sort((a, b) => a - b);
}

/**
 * The text from `from` to `to`, with a newline wherever the device began a
 * new line. A space the device broke at is dropped, so a centered line stays
 * centered.
 */
export function withBreaks(
  text: string,
  from: number,
  to: number,
  breaks: number[],
): string {
  let result = "";
  let cursor = from;
  for (const offset of breaks) {
    if (offset < from || offset >= to) continue;
    if (text[offset - 1] === "\n") continue;
    let end = offset;
    if (end > cursor && text[end - 1] === " ") end -= 1;
    result += `${text.slice(cursor, end)}\n`;
    cursor = offset;
  }
  return result + text.slice(cursor, to);
}

/** The font size and line height a text has when its style leaves them out (specs/format/wireframes.md#style). */
const DEFAULT_FONT_SIZE = 14;
const OWN_LINE_HEIGHT = 1.2;

/**
 * Whether a text whose lines the SDK did not record was on one line on the device: its box is
 * too low to hold a second line. Such a text must not wrap in the replay. The
 * replay's font is rarely the device's, and where it is wider the last word
 * would drop to a second line, on top of whatever is below the text.
 */
export function isOneLine(wireframe: Wireframe): boolean {
  if (!isNumber(wireframe.height)) return false;
  return wireframe.height < lineOf(wireframe.style) * 1.5;
}

/** How high a line of a text is: its `lineHeight`, or 1.2 times its font size. */
function lineOf(style: WireframeStyle | undefined): number {
  const fontSize =
    isNumber(style?.fontSize) && style.fontSize > 0
      ? style.fontSize
      : DEFAULT_FONT_SIZE;
  return isNumber(style?.lineHeight) && style.lineHeight > 0
    ? style.lineHeight
    : fontSize * OWN_LINE_HEIGHT;
}

/**
 * Whether the device kept every line of a text at the text's line height: its lines are known,
 * and its box is no higher than that many lines. A box that is higher has lines the device made
 * taller, or space between its paragraphs. A tenth of a line is allowed for a device that
 * rounds the height of a text up. The box of a text with `clip` does not say how high its lines
 * are: the device may have made a line taller and cut it off.
 */
export function keepsItsLines(
  wireframe: Wireframe,
  text: string,
  breaks: number[],
): boolean {
  if (
    !Array.isArray(wireframe.lineBreaks) ||
    !isNumber(wireframe.height) ||
    wireframe.style?.clip === true
  )
    return false;
  const starts = new Set<number>([0, ...breaks]);
  for (let offset = 1; offset < text.length; offset++)
    if (text[offset - 1] === "\n") starts.add(offset);
  return wireframe.height <= (starts.size + 0.1) * lineOf(wireframe.style);
}
