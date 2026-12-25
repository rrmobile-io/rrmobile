// The values of CSS that every style is written with.
// Every value is checked before it is written, so a recording cannot put
// CSS of its own into the replay.

import type { Shadow } from "../types.ts";

const COLOR = /^#(?:[0-9a-f]{6}|[0-9a-f]{8})$/i;

export const isNumber = (value: unknown): value is number =>
  typeof value === "number" && Number.isFinite(value);

/** A number as CSS writes it: two decimals at most, no trailing zeros. */
export function num(value: number): string {
  const rounded = Math.round(value * 100) / 100;
  return String(Object.is(rounded, -0) ? 0 : rounded);
}

export const px = (value: number) => `${num(value)}px`;

export function color(value: unknown): string | null {
  return typeof value === "string" && COLOR.test(value)
    ? value.toLowerCase()
    : null;
}

/** A shadow as CSS writes it, for `box-shadow` and for `text-shadow`. */
export function shadowCss(shadow: unknown): string | null {
  if (!shadow || typeof shadow !== "object") return null;
  const { color: shadowColor, offsetX, offsetY, blur } = shadow as Shadow;
  const written = color(shadowColor);
  if (!written) return null;
  const x = isNumber(offsetX) ? offsetX : 0;
  const y = isNumber(offsetY) ? offsetY : 0;
  return `${px(x)} ${px(y)} ${px(isNumber(blur) ? Math.max(0, blur) : 0)} ${written}`;
}

export const css = (declarations: string[]): string => declarations.join("; ");
