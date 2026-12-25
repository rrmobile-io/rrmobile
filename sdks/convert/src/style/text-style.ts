// The style of a text, of a span in it and of an input -> CSS, as the table in
// specs/format/rrweb-mapping.md says.

import { color, isNumber, num, px, shadowCss } from "./css.ts";
import { fontFamily, NO_FONTS } from "./fonts.ts";
import type { FontTable } from "./fonts.ts";
import { firstStopColor, gradientImage } from "./gradient.ts";
import type { TextStroke, WireframeStyle } from "../types.ts";

const TEXT_ALIGN = new Set(["left", "center", "right", "justify"]);
const TEXT_DECORATION = new Set(["underline", "line-through"]);
// `solid` is how CSS draws the lines when it is not told otherwise.
const TEXT_DECORATION_STYLE = new Set(["double", "dotted", "dashed", "wavy"]);
const FONT_VARIANT = new Set(["small-caps", "all-small-caps"]);

/** An outline along the edge of every letter, as `-webkit-text-stroke` writes it. */
function textStrokeCss(stroke: unknown): string | null {
  if (!stroke || typeof stroke !== "object") return null;
  const { width, color: strokeColor } = stroke as TextStroke;
  const written = color(strokeColor);
  return written && isNumber(width) && width > 0
    ? `${px(width)} ${written}`
    : null;
}

/**
 * The style properties of text and inputs.
 *
 * @param span true for the style of a span, which may add a background and
 *   raise its letters, and has no paragraphs of its own
 * @param fill the text's box, when the letters may be filled with the text's
 *   `colorGradient`. Without it a gradient is drawn as its first color.
 */
export function textDeclarations(
  style: WireframeStyle | undefined,
  span = false,
  fonts: FontTable = NO_FONTS,
  fill?: { width?: unknown; height?: unknown },
): string[] {
  const out: string[] = [];
  if (!style || typeof style !== "object") return out;
  const textColor = color(style.color) ?? firstStopColor(style.colorGradient);
  if (textColor) out.push(`color: ${textColor}`);
  const letters = fill ? gradientImage(style.colorGradient, fill) : null;
  if (letters) {
    // The box's background is drawn only where the letters are. The color stays for lines drawn on the text.
    out.push(
      `background-image: ${letters}`,
      "-webkit-background-clip: text",
      "background-clip: text",
      "-webkit-text-fill-color: transparent",
    );
  }
  if (isNumber(style.fontSize) && style.fontSize > 0)
    out.push(`font-size: ${px(style.fontSize)}`);
  if (
    isNumber(style.fontWeight) &&
    style.fontWeight >= 1 &&
    style.fontWeight <= 1000
  )
    out.push(`font-weight: ${num(style.fontWeight)}`);
  if (style.fontStyle === "italic") out.push("font-style: italic");
  const family = fontFamily(style.fontFamily, fonts);
  if (family) out.push(`font-family: ${family}`);
  if (typeof style.textAlign === "string" && TEXT_ALIGN.has(style.textAlign))
    out.push(`text-align: ${style.textAlign}`);
  if (isNumber(style.lineHeight) && style.lineHeight > 0)
    out.push(`line-height: ${px(style.lineHeight)}`);
  if (isNumber(style.letterSpacing) && style.letterSpacing !== 0)
    out.push(`letter-spacing: ${px(style.letterSpacing)}`);
  if (typeof style.textDecoration === "string") {
    const lines = style.textDecoration
      .split(/\s+/)
      .filter((line) => TEXT_DECORATION.has(line));
    if (lines.length)
      out.push(`text-decoration: ${[...new Set(lines)].join(" ")}`);
  }
  // After `text-decoration`, which as a shorthand sets them back. CSS does not
  // pass them on to a span, so they draw the lines of the same style only, as the format says.
  if (
    typeof style.textDecorationStyle === "string" &&
    TEXT_DECORATION_STYLE.has(style.textDecorationStyle)
  )
    out.push(`text-decoration-style: ${style.textDecorationStyle}`);
  const decorationColor = color(style.textDecorationColor);
  if (decorationColor) out.push(`text-decoration-color: ${decorationColor}`);
  if (
    isNumber(style.textDecorationThickness) &&
    style.textDecorationThickness > 0
  )
    out.push(`text-decoration-thickness: ${px(style.textDecorationThickness)}`);
  const textShadow = shadowCss(style.textShadow);
  if (textShadow) out.push(`text-shadow: ${textShadow}`);
  // Drawn over the letters' fill, which a `color` with no alpha leaves out.
  const stroke = textStrokeCss(style.textStroke);
  if (stroke) out.push(`-webkit-text-stroke: ${stroke}`);
  // Written also at 100, so a span can bring back the normal width.
  if (isNumber(style.fontStretch) && style.fontStretch > 0)
    out.push(`font-stretch: ${num(style.fontStretch)}%`);
  if (
    typeof style.fontVariant === "string" &&
    FONT_VARIANT.has(style.fontVariant)
  )
    out.push(`font-variant-caps: ${style.fontVariant}`);
  if (span) {
    // A part of the letters' own size, which `em` is in a span. CSS raises a box
    // for a positive length, as the format does. Whether the line grows is the
    // text's to say (render/text.ts).
    const shift = baselineShiftOf(style);
    if (shift) out.push(`vertical-align: ${num(shift)}em`);
    const background = color(style.backgroundColor);
    if (background) out.push(`background-color: ${background}`);
  } else {
    // On a text, every paragraph's element takes it from the text's element (render/text.ts).
    const indent = textIndentOf(style);
    if (indent) out.push(`text-indent: ${px(indent)}`);
  }
  return out;
}

/** How far the letters are raised from the baseline, as a part of their size; 0 when they are not. */
export function baselineShiftOf(style: WireframeStyle | undefined): number {
  return isNumber(style?.baselineShift) && num(style.baselineShift) !== "0"
    ? style.baselineShift
    : 0;
}

/** How far the first line of each paragraph is indented; 0 when it is not. */
export function textIndentOf(style: WireframeStyle | undefined): number {
  return isNumber(style?.textIndent) ? style.textIndent : 0;
}

/** The space after each paragraph; 0 when there is none. */
export function paragraphSpacingOf(style: WireframeStyle | undefined): number {
  return isNumber(style?.paragraphSpacing) && style.paragraphSpacing > 0
    ? style.paragraphSpacing
    : 0;
}
