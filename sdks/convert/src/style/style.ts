// Wireframe style -> CSS, as the table in specs/format/rrweb-mapping.md says:
// what every wireframe can have. What only text has is in text-style.ts.

import { color, isNumber, num, px, shadowCss } from "./css.ts";
import { gradientImage } from "./gradient.ts";
import type { Wireframe, WireframeStyle } from "../types.ts";

function borderRadius(value: unknown): string | null {
  if (isNumber(value)) return value > 0 ? px(value) : null;
  if (Array.isArray(value) && value.length === 4 && value.every(isNumber)) {
    return value.some((v) => v > 0)
      ? value.map((v) => px(Math.max(0, v))).join(" ")
      : null;
  }
  return null;
}

function boxShadow(style: WireframeStyle): string | null {
  if (style.shadow && typeof style.shadow === "object")
    return shadowCss(style.shadow);
  // The platform told the SDK only how far the view is raised. The converter draws the two
  // shadows Android draws for that height (specs/format/rrweb-mapping.md#style): the one its
  // light above the screen casts, as it falls for a view in the middle of the screen, and the
  // faint one all around the view. On the device the first one falls further down the lower
  // the view is on the screen, so the replay's will not match the device exactly.
  if (isNumber(style.elevation) && style.elevation > 0) {
    const e = style.elevation;
    return `0 ${px(e * 0.75)} ${px(e * 1.5)} rgba(0, 0, 0, 0.19), 0 0 ${px(e * 0.25)} ${px(e * 0.25)} rgba(0, 0, 0, 0.02)`;
  }
  return null;
}

function transform(style: WireframeStyle, out: string[]): void {
  const t = style.transform;
  if (!t || typeof t !== "object") return;
  const parts: string[] = [];
  if (isNumber(t.rotation) && t.rotation !== 0)
    parts.push(`rotate(${num(t.rotation)}deg)`);
  const sx = isNumber(t.scaleX) ? t.scaleX : 1;
  const sy = isNumber(t.scaleY) ? t.scaleY : 1;
  if (sx !== 1 || sy !== 1) parts.push(`scale(${num(sx)}, ${num(sy)})`);
  if (!parts.length) return;
  const ox = isNumber(t.originX) ? t.originX : 0.5;
  const oy = isNumber(t.originY) ? t.originY : 0.5;
  out.push(`transform: ${parts.join(" ")}`);
  if (ox !== 0.5 || oy !== 0.5)
    out.push(`transform-origin: ${num(ox * 100)}% ${num(oy * 100)}%`);
}

/** How wide the wireframe's border is. Children are moved back by this much. */
export function borderWidthOf(wireframe: Wireframe): number {
  const width = wireframe.style?.borderWidth;
  return isNumber(width) && width > 0 ? width : 0;
}

/**
 * Position and size. A child is placed inside its parent's element, and CSS
 * measures that from the inside of the parent's border, so the parent's
 * border width is taken off again.
 */
export function boxDeclarations(
  wireframe: Wireframe,
  parentBorderWidth: number,
  isRoot: boolean,
): string[] {
  const out: string[] = [];
  if (!isRoot) {
    out.push(
      `left: ${px((isNumber(wireframe.x) ? wireframe.x : 0) - parentBorderWidth)}`,
    );
    out.push(
      `top: ${px((isNumber(wireframe.y) ? wireframe.y : 0) - parentBorderWidth)}`,
    );
  }
  out.push(
    `width: ${px(Math.max(0, isNumber(wireframe.width) ? wireframe.width : 0))}`,
  );
  out.push(
    `height: ${px(Math.max(0, isNumber(wireframe.height) ? wireframe.height : 0))}`,
  );
  return out;
}

/**
 * How far past its left and right edges a text with `clip` is cut, in percent of its width, and
 * at most half an em (specs/format/rrweb-mapping.md#text). Roboto in the browser draws a line
 * up to about 3% wider than Android draws it. The limit keeps a long line that the device did
 * cut from showing much more than it showed.
 */
const TEXT_CLIP_ALLOWANCE = 5;

/** The style properties every wireframe can have. */
export function surfaceDeclarations(
  wireframe: Wireframe,
  scrolls: boolean,
): string[] {
  const style = wireframe.style ?? {};
  const out: string[] = [];
  const background = color(style.backgroundColor);
  if (background) out.push(`background-color: ${background}`);
  const image = gradientImage(style.backgroundGradient, wireframe);
  if (image) out.push(`background-image: ${image}`);
  if (isNumber(style.opacity) && style.opacity < 1)
    out.push(`opacity: ${num(Math.max(0, style.opacity))}`);
  const border = borderWidthOf(wireframe);
  if (border) {
    out.push(`border-width: ${px(border)}`);
    const borderColor = color(style.borderColor);
    if (borderColor) out.push(`border-color: ${borderColor}`);
  }
  const radius = borderRadius(style.borderRadius);
  if (radius) out.push(`border-radius: ${radius}`);
  if (style.clip === true && wireframe.type === "text") {
    // The replay's font can draw a line a little wider than the device's did, and the device
    // put its last letter inside the box. The letters are cut a little past the sides.
    out.push(
      `clip-path: inset(0 max(-${TEXT_CLIP_ALLOWANCE}%, -0.5em)${radius ? ` round ${radius}` : ""})`,
    );
  } else if (style.clip === true || scrolls) out.push("overflow: hidden");
  const shadow = boxShadow(style);
  if (shadow) out.push(`box-shadow: ${shadow}`);
  // The format's number is twice the standard deviation, as a shadow's is. CSS `blur()` takes the standard deviation.
  if (isNumber(style.backdropBlur) && style.backdropBlur > 0) {
    const blur = `blur(${px(style.backdropBlur / 2)})`;
    out.push(`-webkit-backdrop-filter: ${blur}`, `backdrop-filter: ${blur}`);
  }
  if (isNumber(style.blur) && style.blur > 0)
    out.push(`filter: blur(${px(style.blur / 2)})`);
  transform(style, out);
  return out;
}

/**
 * How far a scrolling view's content reaches, as the custom properties the
 * style sheet sizes the view's `::before` with (specs/format/rrweb-mapping.md#the-page).
 * The box starts where a child at the start of the content would, so it is
 * moved back by the view's border, like its children. Empty when the
 * wireframe says neither size.
 */
export function contentSizeDeclarations(wireframe: Wireframe): string[] {
  const size = (value: unknown) =>
    isNumber(value) && value > 0 ? value : null;
  const width = size(wireframe.contentWidth);
  const height = size(wireframe.contentHeight);
  if (width === null && height === null) return [];
  const border = borderWidthOf(wireframe);
  // Both are always written: a custom property is passed on to the views inside.
  const extent = (value: number | null) =>
    px(value === null ? 0 : Math.max(0, value - border));
  return [
    `--rrm-content-width: ${extent(width)}`,
    `--rrm-content-height: ${extent(height)}`,
  ];
}
