// A gradient of the wireframe format -> a CSS image.

import { color, isNumber, num, px } from "./css.ts";
import type { Gradient } from "../types.ts";

function gradientStops(
  gradient: Gradient,
  position: (offset: number) => string,
): string | null {
  const stops = Array.isArray(gradient.stops) ? gradient.stops : [];
  const parts: string[] = [];
  for (const stop of stops) {
    const stopColor = color(stop?.color);
    if (!stopColor || !isNumber(stop?.offset)) return null;
    parts.push(
      `${stopColor} ${position(Math.min(1, Math.max(0, stop.offset)))}`,
    );
  }
  return parts.length >= 2 ? parts.join(", ") : null;
}

function point(value: unknown): [number, number] | null {
  if (!Array.isArray(value) || value.length !== 2) return null;
  const [x, y] = value as unknown[];
  return isNumber(x) && isNumber(y) ? [x, y] : null;
}

/**
 * A linear gradient from one point of the box to another. CSS draws a linear
 * gradient along a line through the middle of the box, whose length depends
 * on the angle, so the stops are moved to where `from` and `to` fall on it.
 */
function linearGradient(
  gradient: Gradient,
  width: number,
  height: number,
): string | null {
  const from = point(gradient.from);
  const to = point(gradient.to);
  if (!from || !to) return null;
  const ax = from[0] * width;
  const ay = from[1] * height;
  const dx = to[0] * width - ax;
  const dy = to[1] * height - ay;
  const length = Math.hypot(dx, dy);
  if (!length) return null;
  const ux = dx / length;
  const uy = dy / length;
  const angle = (Math.atan2(ux, -uy) * 180) / Math.PI;
  const line = Math.abs(width * ux) + Math.abs(height * uy);
  if (!line) return null;
  const start =
    ((ax - width / 2) * ux + (ay - height / 2) * uy + line / 2) / line;
  const span = length / line;
  const stops = gradientStops(
    gradient,
    (offset) => `${num((start + offset * span) * 100)}%`,
  );
  return stops ? `linear-gradient(${num(angle)}deg, ${stops})` : null;
}

/** A gradient as a CSS image over a box of this size. */
export function gradientImage(
  gradient: unknown,
  box: { width?: unknown; height?: unknown },
): string | null {
  if (!gradient || typeof gradient !== "object") return null;
  const g = gradient as Gradient;
  const width = isNumber(box.width) ? box.width : 0;
  const height = isNumber(box.height) ? box.height : 0;
  return g.type === "linear"
    ? linearGradient(g, width, height)
    : g.type === "radial"
      ? radialGradient(g)
      : null;
}

/** The first color of a gradient, for where it cannot be drawn. */
export function firstStopColor(gradient: unknown): string | null {
  if (!gradient || typeof gradient !== "object") return null;
  const stops = (gradient as Gradient).stops;
  return Array.isArray(stops) ? color(stops[0]?.color) : null;
}

function radialGradient(gradient: Gradient): string | null {
  const center = point(gradient.center);
  if (!center) return null;
  const size =
    isNumber(gradient.radius) && gradient.radius > 0
      ? `circle ${px(gradient.radius)}`
      : "circle farthest-corner";
  const stops = gradientStops(gradient, (offset) => `${num(offset * 100)}%`);
  return stops
    ? `radial-gradient(${size} at ${num(center[0] * 100)}% ${num(center[1] * 100)}%, ${stops})`
    : null;
}
