// The nodes inside the element of a text: its lines, spans, paragraphs and
// inline boxes, as specs/format/rrweb-mapping.md#text says.

import { css, num } from "../style/css.ts";
import type { FontTable } from "../style/fonts.ts";
import { inlineBox, validInline } from "./inline-box.ts";
import type { PlacedBox } from "./inline-box.ts";
import type { InnerSpec } from "./rendered.ts";
import { keepsItsLines, validBreaks, withBreaks } from "./text-lines.ts";
import {
  baselineShiftOf,
  paragraphSpacingOf,
  textDeclarations,
  textIndentOf,
} from "../style/text-style.ts";
import type {
  Attributes,
  TextSpan,
  Wireframe,
  WireframeStyle,
} from "../types.ts";

function validSpans(value: unknown, length: number): TextSpan[] {
  if (!Array.isArray(value)) return [];
  const spans: TextSpan[] = [];
  for (const span of value as Partial<TextSpan>[]) {
    if (!span || !Number.isInteger(span.start) || !Number.isInteger(span.end))
      continue;
    const start = Math.max(0, span.start as number);
    const end = Math.min(length, span.end as number);
    if (end > start) spans.push({ ...span, start, end });
  }
  return spans;
}

/**
 * The element of one paragraph, for a text with `textIndent` or
 * `paragraphSpacing`. It takes `text-indent` from the text's element. The
 * newline that ends the paragraph is left out, since the element ends the
 * line, so an empty paragraph holds a `<br>` to keep its line.
 */
function paragraph(nodes: InnerSpec[], spacing: number): InnerSpec {
  const attributes: Attributes = { class: "rrm-paragraph" };
  if (spacing) attributes.style = `margin-bottom: ${num(spacing)}px`;
  const children: InnerSpec[] = nodes.length
    ? nodes
    : [{ kind: "element", tagName: "br", attributes: {}, children: [] }];
  return { kind: "element", tagName: "div", attributes, children };
}

/**
 * The nodes inside a text element. Spans may overlap, so the text is cut at
 * every span edge and each piece gets the style of all spans over it, later
 * spans winning. That way the elements always nest. A text with `textIndent`
 * or `paragraphSpacing` is also cut where each paragraph ends, and the pieces
 * of each paragraph go into an element of their own.
 *
 * A justified text whose lines are known is written one line to an element, so
 * that every line but the last of a paragraph can be stretched to the box, as
 * the device stretched it (specs/format/rrweb-mapping.md#text). A browser does
 * not stretch a line that ends at a line break of its own.
 */
export function textInner(
  wireframe: Wireframe,
  fonts: FontTable,
): { inner: InnerSpec[]; linesKnown: boolean } {
  const text = typeof wireframe.text === "string" ? wireframe.text : "";
  if (!text) return { inner: [], linesKnown: false };
  // A list, even an empty one, says the SDK read the lines: the text breaks at its offsets and nowhere else.
  const linesKnown = Array.isArray(wireframe.lineBreaks);
  const breaks = validBreaks(wireframe.lineBreaks, text.length);
  // A whole text raised or lowered is drawn as a span over all of it, since
  // `vertical-align` moves only what is inline. A span of its own that sets a
  // shift wins, as a later span does.
  const shift = baselineShiftOf(wireframe.style);
  const spans = [
    ...(shift
      ? [{ start: 0, end: text.length, style: { baselineShift: shift } }]
      : []),
    ...validSpans(wireframe.spans, text.length),
  ];
  const boxes = validInline(
    wireframe.inline,
    text,
    keepsItsLines(wireframe, text, breaks),
  );
  const linesGrow = wireframe.shiftGrowsLines === true;
  const justified =
    linesKnown && breaks.length > 0 && wireframe.style?.textAlign === "justify";
  const pieces = (from: number, to: number) =>
    justified
      ? justifiedLines(text, from, to, breaks, spans, boxes, fonts, linesGrow)
      : textPieces(text, from, to, breaks, spans, boxes, fonts, linesGrow);
  const spacing = paragraphSpacingOf(wireframe.style);
  if (spacing <= 0 && textIndentOf(wireframe.style) === 0)
    return { inner: pieces(0, text.length), linesKnown };
  // A paragraph ends just after a newline character (specs/format/wireframes.md#for-text-and-inputs). A
  // newline at the very end of the text starts no paragraph, as it starts no line in a text without
  // paragraphs, and the last paragraph has no space after it: the text's box ends there.
  const starts = [0];
  for (let offset = 1; offset < text.length; offset++)
    if (text[offset - 1] === "\n") starts.push(offset);
  const inner = starts.map((start, index) => {
    const next = starts[index + 1] ?? text.length;
    // The newline that ends a paragraph: its element ends the line.
    const end = next > start && text[next - 1] === "\n" ? next - 1 : next;
    return paragraph(
      pieces(start, end),
      index + 1 < starts.length ? spacing : 0,
    );
  });
  return { inner, linesKnown };
}

/** The lines of a justified text from `from` to `to`, each in an element of its own. */
function justifiedLines(
  text: string,
  from: number,
  to: number,
  breaks: number[],
  spans: TextSpan[],
  boxes: Map<number, PlacedBox>,
  fonts: FontTable,
  linesGrow: boolean,
): InnerSpec[] {
  const starts = [
    from,
    ...breaks.filter((offset) => offset > from && offset < to),
  ];
  return starts.map((start, index): InnerSpec => {
    const next = starts[index + 1] ?? to;
    const endsParagraph = next === to || text[next - 1] === "\n";
    let end = next;
    // The newline, or the space the device broke at, is not drawn: a stretched line ends at its last letter.
    if (
      end > start &&
      (text[end - 1] === "\n" || (next < to && text[end - 1] === " "))
    )
      end -= 1;
    if (end > start && text[end - 1] === "\r") end -= 1;
    const children = textPieces(
      text,
      start,
      end,
      [],
      spans,
      boxes,
      fonts,
      linesGrow,
    );
    // An empty line keeps its height.
    if (!children.length)
      children.push({
        kind: "element",
        tagName: "br",
        attributes: {},
        children: [],
      });
    return {
      kind: "element",
      tagName: "span",
      attributes: {
        class: endsParagraph ? "rrm-line" : "rrm-line rrm-justify",
      },
      children,
    };
  });
}

/**
 * The nodes for the text from `from` to `to`, with a newline wherever one of
 * `breaks` falls. `linesGrow` says that the device made a line taller for the
 * letters it raised or lowered in it.
 */
function textPieces(
  text: string,
  from: number,
  to: number,
  breaks: number[],
  spans: TextSpan[],
  boxes: Map<number, PlacedBox>,
  fonts: FontTable,
  linesGrow: boolean,
): InnerSpec[] {
  const edges = new Set<number>([from, to]);
  const inside = (offset: number) => offset > from && offset < to;
  for (const span of spans) {
    if (inside(span.start)) edges.add(span.start);
    if (inside(span.end)) edges.add(span.end);
  }
  for (const offset of boxes.keys()) {
    if (inside(offset)) edges.add(offset);
    if (inside(offset + 1)) edges.add(offset + 1);
  }
  const points = [...edges].sort((a, b) => a - b);
  const inner: InnerSpec[] = [];
  for (let i = 0; i + 1 < points.length; i++) {
    const start = points[i] as number;
    const end = points[i + 1] as number;
    const piece = withBreaks(text, start, end, breaks);
    const box = end === start + 1 ? boxes.get(start) : undefined;
    if (box) {
      // A line that begins with the box.
      if (piece.startsWith("\n")) {
        const last = inner[inner.length - 1];
        if (last?.kind === "text") last.text += "\n";
        else inner.push({ kind: "text", text: "\n" });
      }
      inner.push(inlineBox(box, fonts));
      continue;
    }
    const over = spans.filter((span) => span.start <= start && span.end >= end);
    if (!over.length) {
      const last = inner[inner.length - 1];
      if (last?.kind === "text") last.text += piece;
      else inner.push({ kind: "text", text: piece });
      continue;
    }
    const style: WireframeStyle = Object.assign(
      {},
      ...over.map((span) => span.style ?? {}),
    );
    const attributes: Attributes = {};
    if (over.some((span) => span.link === true)) attributes.class = "rrm-link";
    const list = textDeclarations(style, true, fonts);
    // Raised or lowered letters with no line height of their own do not make
    // their line taller, unless the device made it taller (feature spec 008).
    if (baselineShiftOf(style) && !linesGrow) list.push("line-height: 0");
    const declarations = css(list);
    if (declarations) attributes.style = declarations;
    inner.push({
      kind: "element",
      tagName: "span",
      attributes,
      children: [{ kind: "text", text: piece }],
    });
  }
  return inner;
}
