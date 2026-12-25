// The boxes that stand among the letters of a text.
//
// A box holds wireframes, and one of them may be a text with boxes of its own:
// this file calls `render`, which calls it for a text.

import { css, isNumber, num } from "../style/css.ts";
import type { FontTable } from "../style/fonts.ts";
import { canHaveChildren, render } from "./render.ts";
import type { InnerSpec } from "./rendered.ts";
import { borderWidthOf } from "../style/style.ts";
import type { InlineBox, Wireframe } from "../types.ts";

/** The character that stands for an inline box in a text. */
const OBJECT = "\uFFFC";

const VERTICAL_ALIGN: Record<string, string> = {
  baseline: "baseline",
  top: "top",
  bottom: "bottom",
  center: "middle",
  textTop: "text-top",
  textBottom: "text-bottom",
  textCenter: "middle",
};

/** An inline box, and whether the device kept its line at the text's line height whatever the box's height. */
export type PlacedBox = { box: InlineBox; lineKept: boolean };

/** The inline boxes that stand on a U+FFFC character of the text, by offset. */
export function validInline(
  value: unknown,
  text: string,
  lineKept: boolean,
): Map<number, PlacedBox> {
  const boxes = new Map<number, PlacedBox>();
  if (!Array.isArray(value)) return boxes;
  for (const box of value as Partial<InlineBox>[]) {
    if (
      !box ||
      !Number.isInteger(box.offset) ||
      !isNumber(box.width) ||
      !isNumber(box.height)
    )
      continue;
    if (text[box.offset as number] !== OBJECT) continue;
    boxes.set(box.offset as number, { box: box as InlineBox, lineKept });
  }
  return boxes;
}

/** A wireframe inside an inline box, with everything inside it, as nodes that no wireframe of the page stands for. */
function tree(
  wireframe: unknown,
  parentBorderWidth: number,
  fonts: FontTable,
): InnerSpec | null {
  if (
    !wireframe ||
    typeof wireframe !== "object" ||
    !Number.isInteger((wireframe as Wireframe).id)
  )
    return null;
  const node = wireframe as Wireframe;
  const rendered = render(node, parentBorderWidth, false, fonts);
  const children = [...rendered.inner];
  if (canHaveChildren(node) && Array.isArray(node.children)) {
    for (const child of node.children) {
      const built = tree(child, borderWidthOf(node), fonts);
      if (built) children.push(built);
    }
  }
  return {
    kind: "element",
    tagName: rendered.tagName,
    attributes: rendered.attributes,
    children,
  };
}

/**
 * An inline box: room among the letters, with what it holds placed in it.
 *
 * A browser makes a line taller for a box that does not fit in it. Where the device kept the
 * line at its height, the box takes no height in the line: a margin as large as the box, taken
 * off on the side the box grows to, leaves the box where it is and the line as high as it was
 * (specs/format/rrweb-mapping.md#text).
 */
export function inlineBox(
  { box, lineKept }: PlacedBox,
  fonts: FontTable,
): InnerSpec {
  const align =
    (typeof box.verticalAlign === "string"
      ? VERTICAL_ALIGN[box.verticalAlign]
      : undefined) ?? "baseline";
  const declarations = [
    "display: inline-block",
    "position: relative",
    `width: ${num(box.width)}px`,
    `height: ${num(box.height)}px`,
    `vertical-align: ${align}`,
  ];
  if (lineKept && box.height > 0) {
    if (align === "middle")
      declarations.push(
        `margin-top: ${num(-box.height / 2)}px`,
        `margin-bottom: ${num(-box.height / 2)}px`,
      );
    else
      declarations.push(
        `${align === "top" || align === "text-top" ? "margin-bottom" : "margin-top"}: ${num(-box.height)}px`,
      );
  }
  const children: InnerSpec[] = [];
  for (const child of Array.isArray(box.children) ? box.children : []) {
    const built = tree(child, 0, fonts);
    if (built) children.push(built);
  }
  return {
    kind: "element",
    tagName: "span",
    attributes: { class: "rrm-inline", style: css(declarations) },
    children,
  };
}
