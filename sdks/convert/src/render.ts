// One wireframe -> one HTML element, as specs/format/rrweb-mapping.md says.
// Nothing here knows about IDs or events: `render` says which element a
// wireframe becomes and which nodes it holds beside its child wireframes.

import { drawingSvg } from "./drawing.ts";
import {
  borderWidthOf,
  boxDeclarations,
  contentSizeDeclarations,
  css,
  isNumber,
  num,
  baselineShiftOf,
  paragraphSpacingOf,
  surfaceDeclarations,
  textDeclarations,
  textIndentOf,
} from "./style.ts";
import type { FontTable } from "./style.ts";
import type {
  Attributes,
  InlineBox,
  TextSpan,
  Wireframe,
  WireframeStyle,
} from "./types.ts";

/** A node inside a wireframe's element that no wireframe stands for. */
export type InnerSpec =
  | { kind: "text"; text: string }
  | {
      kind: "element";
      tagName: string;
      attributes: Attributes;
      children: InnerSpec[];
      svg?: true;
    };

export interface Rendered {
  tagName: string;
  attributes: Attributes;
  /** Nodes the element holds before its child wireframes. */
  inner: InnerSpec[];
  /** True when `inner[0]` is the form control that input, focus and blur events go to. */
  hasControl: boolean;
}

const INPUT_TYPES = new Set([
  "text",
  "email",
  "tel",
  "url",
  "search",
  "password",
]);

export const isScrolling = (wireframe: Wireframe): boolean =>
  wireframe.type === "view" &&
  (isNumber(wireframe.scrollX) || isNumber(wireframe.scrollY));

const CONTROLS = new Set(["checkbox", "radio", "switch", "slider", "progress"]);

export const canHaveChildren = (wireframe: Wireframe): boolean =>
  wireframe.type === "root" ||
  wireframe.type === "view" ||
  wireframe.type === "input" ||
  CONTROLS.has(wireframe.type);

// ---------------------------------------------------------------- text -----

function validBreaks(value: unknown, length: number): number[] {
  if (!Array.isArray(value)) return [];
  return value
    .filter(
      (offset): offset is number =>
        Number.isInteger(offset) && offset > 0 && offset < length,
    )
    .sort((a, b) => a - b);
}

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
 * The text from `from` to `to`, with a newline wherever the device began a
 * new line. A space the device broke at is dropped, so a centered line stays
 * centered.
 */
function withBreaks(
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
type PlacedBox = { box: InlineBox; lineKept: boolean };

/** The inline boxes that stand on a U+FFFC character of the text, by offset. */
function validInline(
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
function inlineBox({ box, lineKept }: PlacedBox, fonts: FontTable): InnerSpec {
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

/** The font size and line height a text has when its style leaves them out (specs/format/wireframes.md#style). */
const DEFAULT_FONT_SIZE = 14;
const OWN_LINE_HEIGHT = 1.2;

/**
 * Whether a text whose lines the SDK did not record was on one line on the device: its box is
 * too low to hold a second line. Such a text must not wrap in the replay. The
 * replay's font is rarely the device's, and where it is wider the last word
 * would drop to a second line, on top of whatever is below the text.
 */
function isOneLine(wireframe: Wireframe): boolean {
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
function keepsItsLines(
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
function textInner(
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

// ------------------------------------------------------------ controls -----

function inputControl(wireframe: Wireframe, fonts: FontTable): InnerSpec {
  const kind =
    typeof wireframe.inputType === "string" ? wireframe.inputType : "text";
  const value =
    wireframe.value === undefined || wireframe.value === null
      ? ""
      : String(wireframe.value);
  const attributes: Attributes = { class: "rrm-control" };
  const declarations = css(textDeclarations(wireframe.style, false, fonts));
  if (declarations) attributes.style = declarations;
  if (wireframe.disabled === true) attributes.disabled = true;

  if (kind === "select") {
    attributes.value = value;
    return {
      kind: "element",
      tagName: "select",
      attributes,
      children: [
        {
          kind: "element",
          tagName: "option",
          attributes: { value, selected: true },
          children: value ? [{ kind: "text", text: value }] : [],
        },
      ],
    };
  }
  if (kind === "textarea") {
    attributes.value = value;
    return { kind: "element", tagName: "textarea", attributes, children: [] };
  }
  // A number input shows nothing for a value that is not a number, and a
  // masked value is not one. It is drawn as a text input.
  attributes.type = INPUT_TYPES.has(kind) ? kind : "text";
  attributes.value = value;
  return { kind: "element", tagName: "input", attributes, children: [] };
}

/**
 * The form element of a checkbox, radio button, switch, slider or progress
 * indicator. The style sheet hides it when the control holds children, which
 * show what the device showed.
 */
function widget(wireframe: Wireframe): InnerSpec {
  const classes = ["rrm-widget", `rrm-${wireframe.type}`];
  const attributes: Attributes = {};
  let tagName = "input";
  switch (wireframe.type) {
    case "slider": {
      attributes.type = "range";
      attributes.min = isNumber(wireframe.min) ? wireframe.min : 0;
      attributes.max = isNumber(wireframe.max) ? wireframe.max : 1;
      attributes.step = "any";
      const value = Number(wireframe.value);
      attributes.value = Number.isFinite(value) ? value : 0;
      break;
    }
    case "progress": {
      tagName = "progress";
      if (wireframe.shape === "circular") classes.push("rrm-progress-circular");
      attributes.max = 1;
      if (isNumber(wireframe.value))
        attributes.value = Math.min(1, Math.max(0, wireframe.value));
      break;
    }
    default: {
      attributes.type = wireframe.type === "radio" ? "radio" : "checkbox";
      if (wireframe.checked === true) attributes.checked = true;
    }
  }
  if (wireframe.disabled === true && tagName === "input")
    attributes.disabled = true;
  attributes.class = classes.join(" ");
  return { kind: "element", tagName, attributes, children: [] };
}

// -------------------------------------------------------------- render -----

/**
 * The element a wireframe becomes.
 *
 * @param parentBorderWidth the border width of the wireframe's parent; 0 for the root
 * @param fonts the font the device drew each font family with; from the meta event
 * @param pageShown for a `web` wireframe: whether a page of it is shown
 */
export function render(
  wireframe: Wireframe,
  parentBorderWidth: number,
  isRoot: boolean,
  fonts: FontTable = {},
  pageShown = false,
): Rendered {
  const scrolls = isScrolling(wireframe);
  const box = [
    ...boxDeclarations(wireframe, parentBorderWidth, isRoot),
    ...surfaceDeclarations(wireframe, scrolls),
  ];
  const attributes: Attributes = {};
  const classes: string[] = isRoot ? ["rrm-root"] : ["rrm"];
  if (typeof wireframe.identifier === "string" && wireframe.identifier) {
    attributes["data-rrm-identifier"] = wireframe.identifier;
  }
  let tagName = "div";
  let inner: InnerSpec[] = [];
  let hasControl = false;

  if (isRoot) {
    tagName = "body";
  } else {
    switch (wireframe.type) {
      case "view": {
        classes.push("rrm-view");
        if (scrolls) {
          // rrweb's names for the scroll position of an element in a snapshot.
          const left = isNumber(wireframe.scrollX) ? wireframe.scrollX : 0;
          const top = isNumber(wireframe.scrollY) ? wireframe.scrollY : 0;
          if (left) attributes.rr_scrollLeft = left;
          if (top) attributes.rr_scrollTop = top;
          // The style sheet sizes an invisible box to the content, so the view scrolls as far as the device's did.
          const size = contentSizeDeclarations(wireframe);
          if (size.length) {
            classes.push("rrm-content-size");
            box.push(...size);
          }
        }
        break;
      }
      case "text": {
        classes.push("rrm-text");
        const built = textInner(wireframe, fonts);
        inner = built.inner;
        // The lines are known: the SDK recorded them, or the box has room for one line only.
        if (built.linesKnown || isOneLine(wireframe)) classes.push("rrm-lines");
        if (wireframe.masked === true) classes.push("rrm-masked");
        // Letters filled with a gradient take the box's background, so a box with a background of its own keeps its first color.
        const style = wireframe.style;
        const fill =
          style?.backgroundColor === undefined &&
          style?.backgroundGradient === undefined
            ? wireframe
            : undefined;
        box.push(...textDeclarations(style, false, fonts, fill));
        break;
      }
      case "input": {
        // An HTML input cannot hold children, and an input wireframe can. The
        // wireframe becomes a box that holds the control and the children.
        classes.push("rrm-input");
        if (wireframe.masked === true) classes.push("rrm-masked");
        inner = [inputControl(wireframe, fonts)];
        hasControl = true;
        break;
      }
      case "checkbox":
      case "radio":
      case "switch":
      case "slider":
      case "progress": {
        // A control can hold what it shows. The wireframe becomes a box that
        // holds the form element, which input events change, and the children.
        classes.push("rrm-holder");
        inner = [widget(wireframe)];
        hasControl = true;
        break;
      }
      case "image": {
        classes.push("rrm-image");
        const src =
          typeof wireframe.src === "string" && isDrawableSrc(wireframe.src)
            ? wireframe.src
            : null;
        if (src) {
          tagName = "img";
          attributes.src = src;
          attributes.alt = "";
          const fit =
            wireframe.fit === "cover" || wireframe.fit === "fill"
              ? wireframe.fit
              : "contain";
          if (fit !== "contain") box.push(`object-fit: ${fit}`);
        } else {
          const svg = drawingSvg(wireframe.vector, wireframe.fit, wireframe.id);
          if (svg) inner = [svg];
          else classes.push("rrm-image-empty");
        }
        break;
      }
      case "web": {
        // A web view whose page is recorded (specs/format/rrweb-mapping.md#web-views).
        // The page goes into the frame, which stays the first inner node so a
        // page can be put back in it. Until a page is shown it is a placeholder.
        classes.push("rrm-placeholder", "rrm-web");
        if (pageShown) classes.push("rrm-web-shown");
        attributes["data-rrm-label"] = "web";
        inner = [
          {
            kind: "element",
            tagName: "iframe",
            attributes: { class: "rrm-web-frame" },
            children: [],
          },
          { kind: "text", text: "web" },
        ];
        break;
      }
      case "placeholder":
      default: {
        // A type the converter does not know is drawn as a placeholder of
        // the same position and size (specs/format/versioning.md).
        classes.push("rrm-placeholder");
        const label =
          wireframe.type === "placeholder" &&
          typeof wireframe.label === "string"
            ? wireframe.label
            : "";
        if (label) {
          attributes["data-rrm-label"] = label;
          inner = [{ kind: "text", text: label }];
        }
        break;
      }
    }
  }

  attributes.class = classes.join(" ");
  attributes.style = css(box);
  return { tagName, attributes, inner, hasControl };
}

/**
 * True for a `src` the replay draws: an http or https address, or a PNG
 * `data:` URL made of Base64 letters only, which is how a small one-color
 * picture is recorded (specs/features/005-small-one-color-pictures.md).
 * Any other `data:` URL, and any other scheme, is not drawn.
 */
function isDrawableSrc(src: string): boolean {
  return (
    /^https?:\/\//i.test(src) ||
    /^data:image\/png;base64,[A-Za-z0-9+/]+={0,2}$/.test(src)
  );
}
