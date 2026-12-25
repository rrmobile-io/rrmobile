// A vector drawing -> an inline SVG, as specs/format/rrweb-mapping.md#drawings says.

import { color, isNumber, num } from "../style/css.ts";
import type {
  Attributes,
  Drawing,
  DrawingGroup,
  DrawingPath,
} from "../types.ts";

/** An SVG element inside an image's element. The same shape as an inner element of `render`, marked as SVG. */
export interface SvgSpec {
  kind: "element";
  tagName: string;
  attributes: Attributes;
  children: SvgSpec[];
  svg: true;
}

const FIT: Record<string, string> = {
  contain: "xMidYMid meet",
  cover: "xMidYMid slice",
  fill: "none",
};
const CAPS = new Set(["butt", "round", "square"]);
const JOINS = new Set(["miter", "round", "bevel"]);

const element = (
  tagName: string,
  attributes: Attributes,
  children: SvgSpec[] = [],
): SvgSpec => ({
  kind: "element",
  tagName,
  attributes,
  children,
  svg: true,
});

/** `#rrggbbaa` or `#rrggbb` as its parts, alpha from 0 to 1. */
function parts(value: string): [string, number] {
  const alpha = value.length === 9 ? parseInt(value.slice(7), 16) / 255 : 1;
  return [value.slice(0, 7), alpha];
}

/** A path's color, or the tint's color with both transparencies. */
function paint(value: unknown, tint: string | null): string | null {
  const own = color(value);
  if (!own) return null;
  if (!tint) return own;
  const [, ownAlpha] = parts(own);
  const [rgb, tintAlpha] = parts(tint);
  const alpha = Math.round(ownAlpha * tintAlpha * 255);
  return alpha >= 255 ? rgb : `${rgb}${alpha.toString(16).padStart(2, "0")}`;
}

/** `trim` as a dash pattern over a path whose length counts as 1. */
function trimDashes(
  trim: unknown,
): { dasharray: string; dashoffset: string } | null {
  if (!Array.isArray(trim) || trim.length !== 3 || !trim.every(isNumber))
    return null;
  const [start, end, offset] = trim as [number, number, number];
  const length = end - start;
  if (length >= 1) return null;
  if (length <= 0) return { dasharray: "0 1", dashoffset: "0" };
  const from = (((start + offset) % 1) + 1) % 1;
  if (from + length <= 1)
    return {
      dasharray: `${num(length)} ${num(1 - length)}`,
      dashoffset: num(-from),
    };
  // The visible part runs past the end of the path and on from its start.
  const head = from + length - 1;
  return {
    dasharray: `${num(head)} ${num(from - head)} ${num(1 - from)} 0`,
    dashoffset: "0",
  };
}

class Builder {
  private clips = 0;
  readonly defs: SvgSpec[] = [];
  private readonly prefix: string;
  private readonly tint: string | null;

  constructor(prefix: string, tint: string | null) {
    this.prefix = prefix;
    this.tint = tint;
  }

  nodes(list: unknown): SvgSpec[] {
    if (!Array.isArray(list)) return [];
    const out: SvgSpec[] = [];
    for (const item of list as unknown[]) {
      if (!item || typeof item !== "object") continue;
      const node = item as { type?: unknown };
      const built =
        node.type === "group"
          ? this.group(item as DrawingGroup)
          : node.type === "path"
            ? this.path(item as DrawingPath)
            : null;
      if (built) out.push(built);
    }
    return out;
  }

  private group(group: DrawingGroup): SvgSpec | null {
    const children = this.nodes(group.children);
    if (!children.length) return null;
    const attributes: Attributes = {};
    if (
      Array.isArray(group.transform) &&
      group.transform.length === 6 &&
      group.transform.every(isNumber)
    ) {
      attributes.transform = `matrix(${group.transform.map((value) => String(value)).join(" ")})`;
    }
    if (typeof group.clip === "string" && group.clip) {
      const id = `${this.prefix}-clip-${++this.clips}`;
      // `clip-rule` applies to the shapes inside a clip path, not to the clip path itself.
      const clipAttributes: Attributes = { d: group.clip };
      if (group.clipRule === "evenodd") clipAttributes["clip-rule"] = "evenodd";
      this.defs.push(
        element("clipPath", { id }, [element("path", clipAttributes)]),
      );
      attributes["clip-path"] = `url(#${id})`;
    }
    return element("g", attributes, children);
  }

  private path(path: DrawingPath): SvgSpec | null {
    if (typeof path.d !== "string" || !path.d) return null;
    const attributes: Attributes = { d: path.d };
    attributes.fill = paint(path.fill, this.tint) ?? "none";
    if (path.fillRule === "evenodd") attributes["fill-rule"] = "evenodd";
    const stroke = paint(path.stroke, this.tint);
    if (stroke) {
      attributes.stroke = stroke;
      attributes["stroke-width"] =
        isNumber(path.strokeWidth) && path.strokeWidth >= 0
          ? num(path.strokeWidth)
          : "1";
      if (
        typeof path.lineCap === "string" &&
        CAPS.has(path.lineCap) &&
        path.lineCap !== "butt"
      )
        attributes["stroke-linecap"] = path.lineCap;
      if (
        typeof path.lineJoin === "string" &&
        JOINS.has(path.lineJoin) &&
        path.lineJoin !== "miter"
      )
        attributes["stroke-linejoin"] = path.lineJoin;
      if (isNumber(path.miterLimit) && path.miterLimit !== 4)
        attributes["stroke-miterlimit"] = num(path.miterLimit);
      const dashes = trimDashes(path.trim);
      if (dashes) {
        attributes.pathLength = 1;
        attributes["stroke-dasharray"] = dashes.dasharray;
        attributes["stroke-dashoffset"] = dashes.dashoffset;
      }
    }
    return element("path", attributes);
  }
}

/**
 * The `<svg>` for an image's `vector`, filling the image's box. Null when the
 * drawing has no size. `id` is the image wireframe's ID, which makes the IDs
 * of clip paths unique in the page.
 */
export function drawingSvg(
  drawing: unknown,
  fit: unknown,
  id: number,
): SvgSpec | null {
  if (!drawing || typeof drawing !== "object") return null;
  const { width, height, tint, children } = drawing as Drawing;
  if (!isNumber(width) || !isNumber(height) || width <= 0 || height <= 0)
    return null;
  const builder = new Builder(`rrm-${id}`, color(tint));
  const nodes = builder.nodes(children);
  const attributes: Attributes = {
    viewBox: `0 0 ${num(width)} ${num(height)}`,
    preserveAspectRatio: FIT[
      typeof fit === "string" && fit in FIT ? fit : "contain"
    ] as string,
    style:
      "position: absolute; left: 0; top: 0; width: 100%; height: 100%; overflow: hidden",
  };
  const all = builder.defs.length
    ? [element("defs", {}, builder.defs), ...nodes]
    : nodes;
  return element("svg", attributes, all);
}
