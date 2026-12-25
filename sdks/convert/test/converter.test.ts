import { describe, expect, it } from "vitest";

import {
  Converter,
  ConvertError,
  convertEvents,
  rrwebIdOf,
  styleSheet,
} from "../src/index.ts";
import type {
  Drawing,
  ElementNode,
  RrwebMutationData,
  SerializedNode,
  Wireframe,
  WireframeEvent,
} from "../src/index.ts";

// ------------------------------------------------------------- helpers -----

const meta = (version: unknown = 1): WireframeEvent => ({
  type: 4,
  timestamp: 1000,
  data: {
    href: "Checkout",
    width: 400,
    height: 800,
    rrmobile: {
      version,
      platform: "android",
      toolkit: "compose",
      sdk: "0.1.0",
    },
  },
});

const snapshot = (children: Wireframe[], timestamp = 1001): WireframeEvent => ({
  type: 2,
  timestamp,
  data: {
    node: { id: 1, type: "root", width: 400, height: 800, children },
    initialOffset: { top: 0, left: 0 },
  },
});

const change = (
  data: Record<string, unknown>,
  timestamp = 2000,
): WireframeEvent => ({
  type: 3,
  timestamp,
  data: {
    source: 0,
    removes: [],
    adds: [],
    texts: [],
    attributes: [],
    ...data,
  },
});

function find(node: SerializedNode, id: number): SerializedNode | undefined {
  if (node.id === id) return node;
  if (node.type === 0 || node.type === 2) {
    for (const child of node.childNodes) {
      const hit = find(child, id);
      if (hit) return hit;
    }
  }
  return undefined;
}

function element(node: SerializedNode, wireframeId: number): ElementNode {
  const hit = find(node, rrwebIdOf(wireframeId));
  if (!hit || hit.type !== 2)
    throw new Error(`No element for wireframe ${wireframeId}`);
  return hit;
}

function documentOf(events: WireframeEvent[]): SerializedNode {
  const converted = convertEvents(events);
  const full = converted.find((event) => event.type === 2);
  if (!full) throw new Error("No full snapshot");
  return (full.data as { node: SerializedNode }).node;
}

function allIds(node: SerializedNode, out: number[] = []): number[] {
  out.push(node.id);
  if (node.type === 0 || node.type === 2)
    node.childNodes.forEach((child) => allIds(child, out));
  return out;
}

const style = (node: ElementNode): string => String(node.attributes.style);

// ----------------------------------------------------------- snapshots -----

describe("full snapshot", () => {
  it("builds a page with one style sheet and the root as body", () => {
    const doc = documentOf([meta(), snapshot([])]);
    expect(doc.type).toBe(0);
    const body = element(doc, 1);
    expect(body.tagName).toBe("body");
    expect(style(body)).toContain("width: 400px");
    expect(style(body)).toContain("height: 800px");
    expect(style(body)).not.toContain("left");
    const styles = JSON.stringify(doc).match(/"tagName":"style"/g);
    expect(styles).toHaveLength(1);
  });

  it("places every wireframe by its position inside its parent", () => {
    const doc = documentOf([
      meta(),
      snapshot([
        {
          id: 14,
          type: "view",
          x: 16,
          y: 96,
          width: 379,
          height: 56,
          identifier: "pay_button",
          style: { backgroundColor: "#6750A4", borderRadius: 28 },
          children: [
            {
              id: 15,
              type: "text",
              x: 150,
              y: 18,
              width: 79,
              height: 20,
              text: "Pay now",
            },
          ],
        },
      ]),
    ]);
    const button = element(doc, 14);
    expect(button.tagName).toBe("div");
    expect(button.attributes["data-rrm-identifier"]).toBe("pay_button");
    expect(style(button)).toContain(
      "left: 16px; top: 96px; width: 379px; height: 56px",
    );
    expect(style(button)).toContain("background-color: #6750a4");
    expect(style(button)).toContain("border-radius: 28px");
    const label = element(doc, 15);
    expect(button.childNodes).toContain(label);
    expect(label.childNodes).toHaveLength(1);
    expect(label.childNodes[0]).toMatchObject({
      type: 3,
      textContent: "Pay now",
    });
  });

  it("writes children in order, so a later child is drawn over an earlier one", () => {
    const doc = documentOf([
      meta(),
      snapshot([
        { id: 2, type: "view", x: 0, y: 0, width: 10, height: 10 },
        { id: 3, type: "view", x: 0, y: 0, width: 10, height: 10 },
      ]),
    ]);
    expect(element(doc, 1).childNodes.map((node) => node.id)).toEqual([
      rrwebIdOf(2),
      rrwebIdOf(3),
    ]);
  });

  it("gives every node its own id", () => {
    const doc = documentOf([
      meta(),
      snapshot([
        { id: 2, type: "text", x: 0, y: 0, width: 10, height: 10, text: "a" },
        {
          id: 3,
          type: "input",
          x: 0,
          y: 0,
          width: 10,
          height: 10,
          inputType: "text",
          value: "b",
        },
        {
          id: 4,
          type: "placeholder",
          x: 0,
          y: 0,
          width: 10,
          height: 10,
          label: "map",
        },
      ]),
    ]);
    const ids = allIds(doc);
    expect(new Set(ids).size).toBe(ids.length);
  });

  it("gives the same wireframe the same rrweb id every time", () => {
    const events = [
      meta(),
      snapshot([
        { id: 7, type: "text", x: 0, y: 0, width: 10, height: 10, text: "a" },
      ]),
    ];
    expect(convertEvents(events)).toEqual(convertEvents(events));
    // A piece that starts at a later full snapshot numbers the wireframe the same way.
    const later = convertEvents([
      meta(),
      snapshot([{ id: 9, type: "view", x: 0, y: 0, width: 1, height: 1 }]),
      ...events,
    ]);
    expect(later.slice(2)).toEqual(convertEvents(events));
  });

  it("moves children back by the width of their parent’s border", () => {
    const doc = documentOf([
      meta(),
      snapshot([
        {
          id: 2,
          type: "view",
          x: 0,
          y: 0,
          width: 100,
          height: 100,
          style: { borderWidth: 2, borderColor: "#ff0000" },
          children: [
            { id: 3, type: "view", x: 10, y: 20, width: 5, height: 5 },
          ],
        },
      ]),
    ]);
    expect(style(element(doc, 2))).toContain(
      "border-width: 2px; border-color: #ff0000",
    );
    expect(style(element(doc, 3))).toContain("left: 8px; top: 18px");
  });
});

// ---------------------------------------------------------- wireframes -----

describe("IDs", () => {
  it("numbers its own nodes clear of the wireframes of a guest, which start at 1,000,000,000", () => {
    const base = 1_000_000_000;
    const texts: Wireframe[] = [];
    for (let index = 0; index < 40; index++) {
      texts.push({
        id: base + index,
        type: "text",
        x: 0,
        y: index * 20,
        width: 100,
        height: 20,
        text: `Line ${index}`,
      });
    }
    const ids = allIds(documentOf([meta(), snapshot(texts)]));
    expect(new Set(ids).size).toBe(ids.length);
  });
});

describe("wireframe types", () => {
  const one = (wireframe: Wireframe) =>
    element(documentOf([meta(), snapshot([wireframe])]), wireframe.id);
  const box = { x: 0, y: 0, width: 100, height: 40 };

  it("text: letter spacing, for the whole text and for a span", () => {
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "WIDE TRACKING",
      style: { letterSpacing: 6 },
      spans: [{ start: 0, end: 4, style: { letterSpacing: -0.25 } }],
    });
    expect(style(text)).toContain("letter-spacing: 6px");
    expect(JSON.stringify(text)).toContain("letter-spacing: -0.25px");
    expect(
      style(
        one({
          id: 2,
          type: "text",
          ...box,
          text: "x",
          style: { letterSpacing: 0 },
        }),
      ),
    ).not.toContain("letter-spacing");
  });

  it("text: letters filled with a gradient that reaches past the box", () => {
    const colorGradient = {
      type: "linear",
      stops: [
        { offset: 0, color: "#ff5533" },
        { offset: 1, color: "#121212" },
      ],
      from: [0, 0],
      to: [2, 1],
    };
    const text = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 100,
      height: 40,
      text: "Gradient text",
      style: { colorGradient },
    });
    const css = style(text);
    expect(css).toContain("background-image: linear-gradient(");
    expect(css).toContain("background-clip: text");
    expect(css).toContain("-webkit-text-fill-color: transparent");
    // The first color stays, for lines drawn on the text.
    expect(css).toContain("color: #ff5533");
    // The far end of the gradient lies past the end of the box.
    const last = /#121212 (-?[\d.]+)%/.exec(css);
    expect(Number(last?.[1])).toBeGreaterThan(100);
  });

  it("text: a gradient that cannot fill the letters is drawn as its first color", () => {
    const colorGradient = {
      type: "linear",
      stops: [
        { offset: 0, color: "#ff5533" },
        { offset: 1, color: "#121212" },
      ],
      from: [0, 0],
      to: [1, 1],
    };
    // The box has a background of its own, which the letters cannot take.
    const boxed = style(
      one({
        id: 2,
        type: "text",
        ...box,
        text: "x",
        style: { colorGradient, backgroundColor: "#ffffff" },
      }),
    );
    expect(boxed).toContain("color: #ff5533");
    expect(boxed).not.toContain("background-clip");
    // A color of its own wins over the gradient's first color.
    expect(
      style(
        one({
          id: 2,
          type: "text",
          ...box,
          text: "x",
          style: { colorGradient, color: "#000000" },
        }),
      ),
    ).toContain("color: #000000");
    // A span keeps its first color.
    const span = one({
      id: 2,
      type: "text",
      ...box,
      text: "abc",
      spans: [{ start: 0, end: 1, style: { colorGradient } }],
    });
    expect(JSON.stringify(span)).toContain("color: #ff5533");
    expect(JSON.stringify(span)).not.toContain("background-clip");
  });

  it("text: a shadow behind the letters, for the whole text and for a span", () => {
    const textShadow = {
      color: "#ff5533",
      offsetX: 1.5,
      offsetY: 1.5,
      blur: 3.9,
    };
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "Drop shadow",
      style: { textShadow },
      spans: [
        {
          start: 0,
          end: 4,
          style: { textShadow: { color: "#000000", blur: 2 } },
        },
      ],
    });
    expect(style(text)).toContain("text-shadow: 1.5px 1.5px 3.9px #ff5533");
    expect(style(text)).not.toContain("box-shadow");
    expect(JSON.stringify(text)).toContain("text-shadow: 0px 0px 2px #000000");
    // A shadow with no color that can be written is left out.
    expect(
      style(
        one({
          id: 2,
          type: "text",
          ...box,
          text: "x",
          style: { textShadow: { color: "url(x)", blur: 2 } },
        }),
      ),
    ).not.toContain("text-shadow");
  });

  it("text: one that the device cut at the edge of its box is cut there, a little past the sides", () => {
    const long = "The court sneaker returns in full-grain leather";
    const cut = style(
      one({
        id: 2,
        type: "text",
        ...box,
        height: 20,
        text: long,
        style: { clip: true },
      }),
    );
    // At the top and bottom, and 5% of the width, at most half an em, past the left and right: the replay's font can be a little wider.
    expect(cut).toContain("clip-path: inset(0 max(-5%, -0.5em))");
    expect(cut).not.toContain("overflow");
    expect(
      style(one({ id: 2, type: "text", ...box, height: 20, text: long })),
    ).not.toMatch(/overflow|clip-path/);
    // Rounded corners stay rounded.
    expect(
      style(
        one({
          id: 2,
          type: "text",
          ...box,
          text: long,
          style: { clip: true, borderRadius: [4, 4, 0, 0] },
        }),
      ),
    ).toContain("clip-path: inset(0 max(-5%, -0.5em) round 4px 4px 0px 0px)");
    // A view is cut at its edges.
    expect(
      style(one({ id: 2, type: "view", ...box, style: { clip: true } })),
    ).toContain("overflow: hidden");
  });

  it("text: a chip label that the replay draws a little wider than the device keeps its last letter", () => {
    // A Material chip on Android 17: the label's box is the room the chip has, and the recorder sets
    // `clip` because the label is laid out in a box a pixel wider. The replay's Roboto draws
    // "No marker" 69.7 wide, where the device drew it in 68.
    const chip = style(
      one({
        id: 2,
        type: "text",
        x: 32,
        y: 15.6,
        width: 68,
        height: 16.4,
        style: {
          fontWeight: 500,
          lineHeight: 16.4,
          letterSpacing: 0.5,
          clip: true,
        },
        text: "No marker",
        lineBreaks: [],
      }),
    );
    const [, percent, em] =
      /inset\(0 max\(-([\d.]+)%, -([\d.]+)em\)\)/.exec(chip) ?? [];
    expect(
      Math.min((68 * Number(percent)) / 100, 14 * Number(em)),
    ).toBeGreaterThan(69.7 - 68);
  });

  it("scrolling view: cuts its children off and carries its scroll position", () => {
    const view = one({ id: 2, type: "view", ...box, scrollY: 480 });
    expect(style(view)).toContain("overflow: hidden");
    expect(view.attributes.rr_scrollTop).toBe(480);
    expect(view.attributes.rr_scrollLeft).toBeUndefined();
  });

  it("scrolling view: reaches as far as its content, the room after its last child included", () => {
    const view = one({
      id: 2,
      type: "view",
      ...box,
      scrollY: 480,
      contentWidth: 100,
      contentHeight: 1066,
    });
    expect(view.attributes.class).toBe("rrm rrm-view rrm-content-size");
    expect(style(view)).toBe(
      "left: 0px; top: 0px; width: 100px; height: 40px; overflow: hidden; --rrm-content-width: 100px; --rrm-content-height: 1066px",
    );
    // The style sheet sizes an invisible box at the start of the content, at least 1 pixel each way.
    expect(styleSheet).toContain(
      '.rrm-content-size::before { content: ""; position: absolute; left: 0; top: 0; width: max(1px, var(--rrm-content-width)); height: max(1px, var(--rrm-content-height)); visibility: hidden; pointer-events: none; }',
    );
    // A missing one is 0, so a view inside does not take the size of the view around it.
    expect(
      style(
        one({ id: 2, type: "view", ...box, scrollY: 0, contentHeight: 1066 }),
      ),
    ).toContain("--rrm-content-width: 0px; --rrm-content-height: 1066px");
    // Moved back by the border, like the view's children.
    expect(
      style(
        one({
          id: 2,
          type: "view",
          ...box,
          scrollX: 10,
          contentWidth: 640,
          style: { borderWidth: 2 },
        }),
      ),
    ).toContain("--rrm-content-width: 638px; --rrm-content-height: 0px");
  });

  it("scrolling view: without a content size, or with one that cannot be used, it is drawn as before", () => {
    const plain = one({ id: 2, type: "view", ...box, scrollY: 480 });
    for (const size of [
      {},
      { contentWidth: 0, contentHeight: -5 },
      { contentWidth: "wide", contentHeight: null },
    ] as Partial<Wireframe>[]) {
      expect(
        one({ id: 2, type: "view", ...box, scrollY: 480, ...size }),
      ).toEqual(plain);
    }
    // A view that does not scroll has no content to reach.
    const still = one({ id: 2, type: "view", ...box, contentHeight: 1066 });
    expect(still.attributes.class).toBe("rrm rrm-view");
    expect(style(still)).not.toContain("--rrm");
  });

  it("text: breaks lines where the device did and nowhere else", () => {
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "Hello wide world",
      lineBreaks: [6, 11],
    });
    expect(text.attributes.class).toBe("rrm rrm-text rrm-lines");
    expect(text.childNodes[0]).toMatchObject({
      textContent: "Hello\nwide\nworld",
    });
  });

  it("text: with no line breaks, a box too low for a second line keeps the text on one line", () => {
    // The device showed it on one line. A wider font in the replay must not wrap it.
    const title = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 312.8,
      height: 67,
      style: { fontSize: 57, lineHeight: 64 },
      text: "displayLarge",
    });
    expect(title.attributes.class).toBe("rrm rrm-text rrm-lines");
    const plain = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 80,
      height: 16.4,
      text: "bodyMedium",
    });
    expect(plain.attributes.class).toBe("rrm rrm-text rrm-lines");
  });

  it("text: with no line breaks, a box with room for more lines wraps", () => {
    // An SDK that could not read the line breaks: the text wraps inside its box.
    const two = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 200,
      height: 48,
      style: { fontSize: 16, lineHeight: 24 },
      text: "Two lines of text here",
    });
    expect(two.attributes.class).toBe("rrm rrm-text");
    const plain = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 80,
      height: 33,
      text: "Two lines of text",
    });
    expect(plain.attributes.class).toBe("rrm rrm-text");
  });

  it("text: with an empty list of line breaks, a text stays on one line in a box of any height", () => {
    // The SDK read the lines and found one. A wider font in the replay must not wrap it.
    const single = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 67,
      height: 64.3,
      style: { fontSize: 17 },
      text: "One line.",
      lineBreaks: [],
    });
    expect(single.attributes.class).toBe("rrm rrm-text rrm-lines");
    expect(single.childNodes[0]).toMatchObject({ textContent: "One line." });
  });

  it("text: a text that gets an empty list of line breaks in a UI change stops wrapping, and wraps again without it", () => {
    const converter = new Converter();
    converter.convertAll([
      {
        type: 4,
        timestamp: 1,
        data: {
          href: "a",
          width: 400,
          height: 800,
          rrmobile: {
            version: 1,
            platform: "ios",
            toolkit: "swiftui",
            sdk: "t",
          },
        },
      },
      {
        type: 2,
        timestamp: 1,
        data: {
          node: {
            id: 1,
            type: "view",
            x: 0,
            y: 0,
            width: 400,
            height: 800,
            children: [
              {
                id: 2,
                type: "text",
                x: 0,
                y: 0,
                width: 100,
                height: 60,
                text: "Two lines",
                lineBreaks: [4],
              },
            ],
          },
          initialOffset: { top: 0, left: 0 },
        },
      },
    ]);
    const change = (attributes: Record<string, unknown>, timestamp: number) =>
      JSON.stringify(
        converter.convert({
          type: 3,
          timestamp,
          data: {
            source: 0,
            removes: [],
            adds: [],
            texts: [],
            attributes: [{ id: 2, attributes }],
          },
        }),
      );
    expect(change({ text: "One", lineBreaks: [] }, 2)).not.toContain('"class"');
    expect(change({ text: "Unknown lines", lineBreaks: null }, 3)).toContain(
      '"class":"rrm rrm-text"',
    );
    expect(change({ lineBreaks: [] }, 4)).toContain(
      '"class":"rrm rrm-text rrm-lines"',
    );
  });

  it("text: when its box grows past one line, a text with no line breaks wraps again", () => {
    const converter = new Converter();
    converter.convertAll([
      {
        type: 4,
        timestamp: 1,
        data: {
          href: "a",
          width: 400,
          height: 800,
          rrmobile: {
            version: 1,
            platform: "android",
            toolkit: "compose",
            sdk: "t",
          },
        },
      },
      {
        type: 2,
        timestamp: 1,
        data: {
          node: {
            id: 1,
            type: "view",
            x: 0,
            y: 0,
            width: 400,
            height: 800,
            children: [
              {
                id: 2,
                type: "text",
                x: 0,
                y: 0,
                width: 100,
                height: 20,
                text: "Short",
              },
            ],
          },
          initialOffset: { top: 0, left: 0 },
        },
      },
    ]);
    const [change] = converter.convert({
      type: 3,
      timestamp: 2,
      data: {
        source: 0,
        removes: [],
        adds: [],
        texts: [],
        attributes: [
          { id: 2, attributes: { height: 40, text: "Short no more" } },
        ],
      },
    });
    expect(JSON.stringify(change)).toContain('"class":"rrm rrm-text"');
  });

  it("fonts: a family is written with the font the device drew it with", () => {
    const converter = new Converter();
    const fonts = {
      "sans-serif": "Roboto",
      monospace: "Droid Sans Mono",
      serif: 'x"; } body { display: none',
      other: "Nope",
      cursive: "serif",
    };
    const texts = [
      {
        id: 2,
        type: "text",
        x: 0,
        y: 0,
        width: 100,
        height: 20,
        text: "default",
      },
      {
        id: 3,
        type: "text",
        x: 0,
        y: 20,
        width: 100,
        height: 20,
        text: "mono",
        style: { fontFamily: "monospace" },
      },
      {
        id: 4,
        type: "text",
        x: 0,
        y: 40,
        width: 100,
        height: 20,
        text: "own",
        style: { fontFamily: "Inter" },
      },
      {
        id: 5,
        type: "text",
        x: 0,
        y: 60,
        width: 100,
        height: 20,
        text: "cursive",
        style: { fontFamily: "cursive" },
      },
      {
        id: 6,
        type: "input",
        x: 0,
        y: 80,
        width: 100,
        height: 20,
        value: "typed",
        style: { fontFamily: "monospace" },
      },
    ];
    // The page alone: the meta event is passed on as it is, with the names as the SDK sent them.
    const out = JSON.stringify(
      converter
        .convertAll([
          {
            type: 4,
            timestamp: 1,
            data: {
              href: "a",
              width: 400,
              height: 800,
              rrmobile: {
                version: 1,
                platform: "android",
                toolkit: "compose",
                sdk: "t",
                fonts,
              },
            },
          },
          {
            type: 2,
            timestamp: 1,
            data: {
              node: {
                id: 1,
                type: "view",
                x: 0,
                y: 0,
                width: 400,
                height: 800,
                children: texts,
              },
              initialOffset: { top: 0, left: 0 },
            },
          },
        ])
        .filter((event) => event.type === 2),
    );
    // The default family, for every text that names none.
    expect(out).toContain(
      'body.rrm-root, .rrm-text, .rrm-control { font-family: \\"Roboto\\", sans-serif; }',
    );
    expect(
      out.match(/font-family: \\"Droid Sans Mono\\", monospace/g),
    ).toHaveLength(2);
    expect(out).toContain('font-family: \\"Inter\\", \\"Roboto\\", sans-serif');
    // A value that is a family, or a key that is not one, names no font. A name cannot carry CSS.
    expect(out).toContain("font-family: cursive");
    expect(out).not.toContain("Nope");
    expect(out).not.toContain('display: none"');
    expect(out).not.toContain('"; }');
  });

  it("fonts: a recording that names none gets the families alone", () => {
    const converter = new Converter();
    const out = JSON.stringify(
      converter.convertAll([
        {
          type: 4,
          timestamp: 1,
          data: {
            href: "a",
            width: 400,
            height: 800,
            rrmobile: {
              version: 1,
              platform: "android",
              toolkit: "compose",
              sdk: "t",
            },
          },
        },
        {
          type: 2,
          timestamp: 1,
          data: {
            node: {
              id: 1,
              type: "view",
              x: 0,
              y: 0,
              width: 400,
              height: 800,
              children: [
                {
                  id: 2,
                  type: "text",
                  x: 0,
                  y: 0,
                  width: 100,
                  height: 20,
                  text: "mono",
                  style: { fontFamily: "monospace" },
                },
              ],
            },
            initialOffset: { top: 0, left: 0 },
          },
        },
      ]),
    );
    expect(out).toContain("font-family: monospace");
    expect(out).not.toContain(
      "body.rrm-root, .rrm-text, .rrm-control { font-family",
    );
  });

  it("text: a justified text stretches every line but the last of a paragraph", () => {
    const text = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 120,
      height: 96,
      style: { textAlign: "justify" },
      text: "The court sneaker returns\nin leather.\n\nMade by hand.",
      lineBreaks: [10, 26, 38, 39],
      spans: [{ start: 4, end: 17, style: { fontWeight: 700 } }],
    });
    expect(text.attributes.class).toBe("rrm rrm-text rrm-lines");
    expect(style(text)).toContain("text-align: justify");
    const lines = text.childNodes as ElementNode[];
    expect(lines.map((line) => line.attributes.class)).toEqual([
      "rrm-line rrm-justify",
      "rrm-line",
      "rrm-line",
      "rrm-line",
      "rrm-line",
    ]);
    const content = (node: SerializedNode): string =>
      node.type === 3
        ? node.textContent
        : node.type === 2 && node.tagName === "br"
          ? "<br>"
          : node.type === 2
            ? node.childNodes.map(content).join("")
            : "";
    // The space and the newline at the end of a line are not drawn, so a stretched line ends at its last letter.
    expect(lines.map(content)).toEqual([
      "The court",
      "sneaker returns",
      "in leather.",
      "<br>",
      "Made by hand.",
    ]);
    // A span that runs over a line break is cut in two, one part in each line.
    expect(JSON.stringify(lines[0])).toContain("font-weight: 700");
    expect(JSON.stringify(lines[1])).toContain("font-weight: 700");
    expect(styleSheet).toContain(".rrm-line { display: block; }");
    expect(styleSheet).toContain(".rrm-justify { text-align-last: justify; }");
  });

  it("text: a justified text in paragraphs stretches its lines inside each paragraph", () => {
    const text = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 120,
      height: 96,
      style: { textAlign: "justify", paragraphSpacing: 6 },
      text: "One two\nThree four",
      lineBreaks: [4, 8, 14],
    });
    const paragraphs = text.childNodes as ElementNode[];
    expect(
      paragraphs.map((paragraph) => [
        paragraph.attributes.class,
        paragraph.attributes.style,
      ]),
    ).toEqual([
      ["rrm-paragraph", "margin-bottom: 6px"],
      ["rrm-paragraph", undefined],
    ]);
    const lines = paragraphs.map((paragraph) =>
      (paragraph.childNodes as ElementNode[]).map((line) => [
        line.attributes.class,
        (line.childNodes[0] as { textContent: string }).textContent,
      ]),
    );
    expect(lines).toEqual([
      [
        ["rrm-line rrm-justify", "One"],
        ["rrm-line", "two"],
      ],
      [
        ["rrm-line rrm-justify", "Three"],
        ["rrm-line", "four"],
      ],
    ]);
  });

  it("text: a justified text whose lines are not known, or that has one line, is written as before", () => {
    const wraps = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 120,
      height: 96,
      style: { textAlign: "justify" },
      text: "Several words that wrap",
    });
    expect(wraps.childNodes[0]).toMatchObject({
      type: 3,
      textContent: "Several words that wrap",
    });
    const single = one({
      id: 2,
      type: "text",
      ...box,
      style: { textAlign: "justify" },
      text: "One line",
      lineBreaks: [],
    });
    expect(single.childNodes[0]).toMatchObject({
      type: 3,
      textContent: "One line",
    });
  });

  it("text: a line break that is already a newline is not doubled", () => {
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "a\nb",
      lineBreaks: [2],
    });
    expect(text.childNodes[0]).toMatchObject({ textContent: "a\nb" });
  });

  it("text: spans become elements, split where they overlap", () => {
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "Hello world",
      spans: [
        { start: 0, end: 7, style: { fontWeight: 700 } },
        { start: 6, end: 11, style: { color: "#ff0000" }, link: true },
      ],
    });
    const parts = text.childNodes as ElementNode[];
    expect(
      parts.map(
        (part) => (part.childNodes[0] as { textContent: string }).textContent,
      ),
    ).toEqual(["Hello ", "w", "orld"]);
    expect(parts[0]?.attributes.style).toBe("font-weight: 700");
    expect(parts[1]?.attributes.style).toBe("color: #ff0000; font-weight: 700");
    expect(parts[1]?.attributes.class).toBe("rrm-link");
    expect(parts[2]?.attributes.style).toBe("color: #ff0000");
  });

  it("text: masked text is marked", () => {
    expect(
      one({ id: 2, type: "text", ...box, text: "****", masked: true })
        .attributes.class,
    ).toContain("rrm-masked");
  });

  it("input: a box that holds the control", () => {
    const input = one({
      id: 2,
      type: "input",
      ...box,
      inputType: "email",
      value: "*****",
      masked: true,
      style: { fontSize: 16 },
      children: [
        {
          id: 3,
          type: "text",
          x: 0,
          y: 0,
          width: 10,
          height: 10,
          text: "Email",
        },
      ],
    });
    expect(input.tagName).toBe("div");
    const [control, label] = input.childNodes as ElementNode[];
    expect(control).toMatchObject({
      tagName: "input",
      attributes: { type: "email", value: "*****", style: "font-size: 16px" },
    });
    expect(label?.id).toBe(rrwebIdOf(3));
  });

  it("input: textarea, select and number", () => {
    const control = (inputType: string) =>
      one({ id: 2, type: "input", ...box, inputType, value: "42" })
        .childNodes[0] as ElementNode;
    expect(control("textarea")).toMatchObject({
      tagName: "textarea",
      attributes: { value: "42" },
    });
    expect(control("select").tagName).toBe("select");
    expect(control("select").childNodes[0]).toMatchObject({
      tagName: "option",
      attributes: { selected: true },
    });
    expect(control("password").attributes.type).toBe("password");
    // A number input cannot show a masked value.
    expect(control("number").attributes.type).toBe("text");
  });

  it("controls: a box that holds the form element", () => {
    const widget = (wireframe: Wireframe) => {
      const holder = one(wireframe);
      expect(holder.tagName).toBe("div");
      expect(holder.attributes.class).toBe("rrm rrm-holder");
      return holder.childNodes[0] as ElementNode;
    };
    expect(
      widget({ id: 2, type: "checkbox", ...box, checked: true }),
    ).toMatchObject({
      tagName: "input",
      attributes: {
        type: "checkbox",
        checked: true,
        class: "rrm-widget rrm-checkbox",
      },
    });
    expect(
      widget({ id: 2, type: "radio", ...box, checked: false }).attributes,
    ).not.toHaveProperty("checked");
    expect(
      widget({ id: 2, type: "switch", ...box, checked: true, disabled: true })
        .attributes,
    ).toMatchObject({
      type: "checkbox",
      class: "rrm-widget rrm-switch",
      disabled: true,
    });
    expect(
      widget({ id: 2, type: "slider", ...box, value: 3, min: 0, max: 10 }),
    ).toMatchObject({
      tagName: "input",
      attributes: { type: "range", min: 0, max: 10, value: 3 },
    });
    expect(
      widget({ id: 2, type: "progress", ...box, value: 0.4, shape: "linear" }),
    ).toMatchObject({
      tagName: "progress",
      attributes: { value: 0.4 },
    });
    expect(
      widget({ id: 2, type: "progress", ...box, shape: "circular" }).attributes,
    ).not.toHaveProperty("value");
  });

  it("controls: a disabled switch with no children is dimmed, and follows a change of disabled", () => {
    const converter = new Converter();
    const [, full] = converter.convertAll([
      meta(),
      snapshot([
        { id: 2, type: "switch", ...box, checked: true, disabled: true },
      ]),
    ]);
    const [control] = element((full?.data as { node: SerializedNode }).node, 2)
      .childNodes as ElementNode[];
    expect(control?.attributes).toMatchObject({
      class: "rrm-widget rrm-switch",
      disabled: true,
    });
    // The converter draws the switch itself; the browser does not dim an element with no appearance of its own.
    expect(styleSheet).toContain(
      ".rrm-switch:disabled:only-child { opacity: 0.38; }",
    );
    // A switch that holds what the device drew is not dimmed again: its children show the device's colors.
    expect(styleSheet).not.toMatch(/\.rrm-switch:disabled[^:]/);
    const [enabled] = converter.convert(
      change({ attributes: [{ id: 2, attributes: { disabled: null } }] }),
    );
    expect((enabled?.data as RrwebMutationData).attributes).toEqual([
      { id: control?.id, attributes: { disabled: null } },
    ]);
  });

  it("controls: the box takes the style and holds the children after the form element", () => {
    const [, full] = convertEvents([
      meta(),
      snapshot([
        {
          id: 2,
          type: "radio",
          ...box,
          checked: true,
          style: { backgroundColor: "#ff0000", borderRadius: 16 },
          children: [
            {
              id: 3,
              type: "image",
              x: 0,
              y: 0,
              width: 20,
              height: 20,
              vector: { width: 20, height: 20, children: [] },
            },
          ],
        },
      ]),
    ]);
    const holder = element((full?.data as { node: SerializedNode }).node, 2);
    expect(holder.tagName).toBe("div");
    expect(holder.attributes.style).toContain("background-color: #ff0000");
    const [radio, image] = holder.childNodes as ElementNode[];
    expect(radio).toMatchObject({
      tagName: "input",
      attributes: { type: "radio", checked: true },
    });
    expect(radio?.attributes).not.toHaveProperty("style");
    expect(image?.id).toBe(rrwebIdOf(3));
    // The style sheet hides the form element when children follow it.
    expect(styleSheet).toContain(
      ".rrm-widget:not(:only-child) { opacity: 0; }",
    );
  });

  it("controls: a round progress indicator with no amount that holds a drawing turns", () => {
    const drawing = {
      id: 3,
      type: "image",
      x: 0,
      y: 0,
      width: 48,
      height: 48,
      vector: { width: 48, height: 48, children: [] },
    };
    const [, full] = convertEvents([
      meta(),
      snapshot([
        {
          id: 2,
          type: "progress",
          x: 0,
          y: 0,
          width: 48,
          height: 48,
          shape: "circular",
          children: [drawing],
        },
        {
          id: 4,
          type: "progress",
          x: 0,
          y: 60,
          width: 48,
          height: 48,
          shape: "circular",
          value: 0.4,
          children: [{ ...drawing, id: 5 }],
        },
      ]),
    ]);
    const node = (full?.data as { node: SerializedNode }).node;
    // The style sheet turns a holder whose round element shows no value and is followed by children.
    const [turning] = element(node, 2).childNodes as ElementNode[];
    expect(turning).toMatchObject({
      tagName: "progress",
      attributes: { class: "rrm-widget rrm-progress rrm-progress-circular" },
    });
    expect(turning?.attributes).not.toHaveProperty("value");
    const [still] = element(node, 4).childNodes as ElementNode[];
    expect(still?.attributes.value).toBe(0.4);
    expect(styleSheet).toContain(
      ".rrm-holder:has(> .rrm-progress-circular:indeterminate:not(:only-child)) { animation: rrm-turn 1.5s linear infinite; }",
    );
    expect(styleSheet).toContain(
      "@keyframes rrm-turn { to { rotate: 360deg; } }",
    );
  });

  it("image: an img with a URL, an empty box without one", () => {
    const withUrl = one({
      id: 2,
      type: "image",
      ...box,
      src: "https://example.com/a.png",
      fit: "cover",
    });
    expect(withUrl).toMatchObject({
      tagName: "img",
      attributes: { src: "https://example.com/a.png" },
    });
    expect(style(withUrl)).toContain("object-fit: cover");
    expect(one({ id: 2, type: "image", ...box })).toMatchObject({
      tagName: "div",
      attributes: { class: "rrm rrm-image rrm-image-empty" },
    });
    // An address of any other kind is not drawn.
    expect(
      one({ id: 2, type: "image", ...box, src: "file:///a.png" }).tagName,
    ).toBe("div");
  });

  it("image: a URL that does not load shows an empty image box, not the browser's broken picture", () => {
    // The browser draws an <img>'s ::before only when its picture did not load.
    const rule =
      /img\.rrm-image::before \{([^}]*)\}/.exec(styleSheet)?.[1] ?? "";
    expect(rule).toContain('content: ""');
    expect(rule).toContain("width: 100%; height: 100%");
    // Opaque, so the browser's sign does not show through, with the cross of an empty image box.
    expect(rule).toMatch(/background-color: #[0-9a-f]{6};/);
    expect(rule).toContain("linear-gradient(to top right");
    // An image box with no URL is a <div>, whose ::before would always be drawn.
    expect(styleSheet).not.toMatch(/(^|[\s,}])\.rrm-image::before/);
  });

  it("image: a PNG data URL of Base64 letters is drawn, any other data URL is not", () => {
    const png = "data:image/png;base64,iVBORw0KGgo+/AAA==";
    expect(
      one({ id: 2, type: "image", ...box, src: png, fit: "fill" }),
    ).toMatchObject({ tagName: "img", attributes: { src: png } });
    expect(
      one({
        id: 2,
        type: "image",
        ...box,
        src: "data:image/svg+xml;base64,AAAA",
      }).tagName,
    ).toBe("div");
    expect(
      one({ id: 2, type: "image", ...box, src: "data:text/html;base64,AAAA" })
        .tagName,
    ).toBe("div");
    expect(
      one({
        id: 2,
        type: "image",
        ...box,
        src: 'data:image/png;base64,AAAA" onerror="x',
      }).tagName,
    ).toBe("div");
    expect(
      one({ id: 2, type: "image", ...box, src: "data:image/png;base64,AA\nAA" })
        .tagName,
    ).toBe("div");
    expect(
      one({ id: 2, type: "image", ...box, src: "data:image/png,AAAA" }).tagName,
    ).toBe("div");
  });

  it("image: a vector drawing becomes an SVG that fills the box", () => {
    const image = one({
      id: 2,
      type: "image",
      ...box,
      fit: "cover",
      vector: {
        width: 24,
        height: 24,
        children: [
          {
            type: "path",
            d: "M2 2L22 22Z",
            fill: "#ff0000",
            fillRule: "evenodd",
          },
          {
            type: "group",
            transform: [0, 1, -1, 0, 24, 0],
            clip: "M0 0H12V12H0Z",
            children: [
              {
                type: "path",
                d: "M4 4H20",
                stroke: "#0000ff80",
                strokeWidth: 2,
                lineCap: "round",
                lineJoin: "bevel",
                trim: [0, 0.5, 0],
              },
            ],
          },
        ],
      },
    });
    expect(image.attributes.class).toBe("rrm rrm-image");
    const svg = image.childNodes[0] as ElementNode;
    expect(svg).toMatchObject({
      tagName: "svg",
      isSVG: true,
      attributes: {
        viewBox: "0 0 24 24",
        preserveAspectRatio: "xMidYMid slice",
      },
    });
    const [defs, filled, group] = svg.childNodes as ElementNode[];
    expect(defs).toMatchObject({ tagName: "defs", isSVG: true });
    const clip = defs?.childNodes[0] as ElementNode;
    expect(clip).toMatchObject({
      tagName: "clipPath",
      isSVG: true,
      attributes: { id: "rrm-2-clip-1" },
    });
    expect(filled).toMatchObject({
      tagName: "path",
      isSVG: true,
      attributes: { d: "M2 2L22 22Z", fill: "#ff0000", "fill-rule": "evenodd" },
    });
    expect(group).toMatchObject({
      tagName: "g",
      attributes: {
        transform: "matrix(0 1 -1 0 24 0)",
        "clip-path": "url(#rrm-2-clip-1)",
      },
    });
    expect(group?.childNodes[0]).toMatchObject({
      tagName: "path",
      isSVG: true,
      attributes: {
        fill: "none",
        stroke: "#0000ff80",
        "stroke-width": "2",
        "stroke-linecap": "round",
        "stroke-linejoin": "bevel",
        pathLength: 1,
        "stroke-dasharray": "0.5 0.5",
        "stroke-dashoffset": "0",
      },
    });
  });

  it("image: a tint colors every path and keeps each one’s transparency", () => {
    const image = one({
      id: 2,
      type: "image",
      ...box,
      vector: {
        width: 24,
        height: 24,
        tint: "#00ff0080",
        children: [
          { type: "path", d: "M0 0H24V24Z", fill: "#000000" },
          {
            type: "path",
            d: "M0 0H12V12Z",
            fill: "#ffffff80",
            stroke: "#123456",
          },
        ],
      },
    });
    const [first, second] = (image.childNodes[0] as ElementNode)
      .childNodes as ElementNode[];
    expect(first?.attributes.fill).toBe("#00ff0080");
    expect(second?.attributes).toMatchObject({
      fill: "#00ff0040",
      stroke: "#00ff0080",
    });
    expect(
      (image.childNodes[0] as ElementNode).attributes.preserveAspectRatio,
    ).toBe("xMidYMid meet");
  });

  it("image: a clip whose even-odd parts count as inside cuts a hole", () => {
    const clipped = (clipRule: unknown) => {
      const image = one({
        id: 2,
        type: "image",
        ...box,
        vector: {
          width: 24,
          height: 24,
          children: [
            {
              type: "group",
              clip: "M-1 -1H25V25H-1Z M12 8A4 4 0 1 0 12 16A4 4 0 1 0 12 8Z",
              clipRule,
              children: [{ type: "path", d: "M0 0H24V24H0Z", fill: "#000000" }],
            },
          ],
        } as Drawing,
      });
      const defs = (image.childNodes[0] as ElementNode)
        .childNodes[0] as ElementNode;
      expect(defs).toMatchObject({
        tagName: "defs",
        childNodes: [
          { tagName: "clipPath", attributes: { id: "rrm-2-clip-1" } },
        ],
      });
      return ((defs.childNodes[0] as ElementNode).childNodes[0] as ElementNode)
        .attributes;
    };
    expect(clipped("evenodd")).toEqual({
      d: "M-1 -1H25V25H-1Z M12 8A4 4 0 1 0 12 16A4 4 0 1 0 12 8Z",
      "clip-rule": "evenodd",
    });
    // `nonzero` is how SVG counts anyway, and any other value is left out.
    for (const other of [undefined, "nonzero", "evenodd; fill: red"])
      expect(clipped(other)["clip-rule"]).toBeUndefined();
  });

  it("image: a drawing with no size is an empty box", () => {
    const image = one({
      id: 2,
      type: "image",
      ...box,
      vector: { width: 0, height: 24, children: [] },
    });
    expect(image.attributes.class).toBe("rrm rrm-image rrm-image-empty");
    expect(image.childNodes).toHaveLength(0);
  });

  it("text: an inline box among the letters holds its wireframes", () => {
    const text = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 300,
      height: 48,
      text: "Adjust \uFFFC now\uFFFC",
      lineBreaks: [12],
      spans: [{ start: 0, end: 6, style: { fontWeight: 700 } }],
      inline: [
        {
          offset: 7,
          width: 20,
          height: 20,
          verticalAlign: "center",
          children: [
            {
              id: 9,
              type: "image",
              x: 0,
              y: 0,
              width: 20,
              height: 20,
              vector: {
                width: 24,
                height: 24,
                children: [{ type: "path", d: "M0 0H24", stroke: "#ff0000" }],
              },
            },
          ],
        },
        // A box whose character is not U+FFFC is not drawn.
        { offset: 0, width: 10, height: 10 },
        { offset: 12, width: 8, height: 4, verticalAlign: "top" },
      ],
    });
    const [bold, before, icon, middle, last] = text.childNodes;
    expect(bold).toMatchObject({ tagName: "span" });
    expect(before).toMatchObject({ type: 3, textContent: " " });
    expect(icon).toMatchObject({
      tagName: "span",
      attributes: { class: "rrm-inline" },
    });
    expect(style(icon as ElementNode)).toBe(
      "display: inline-block; position: relative; width: 20px; height: 20px; vertical-align: middle",
    );
    const image = (icon as ElementNode).childNodes[0] as ElementNode;
    expect(image).toMatchObject({
      tagName: "div",
      attributes: { class: "rrm rrm-image" },
    });
    expect(image.childNodes[0]).toMatchObject({ tagName: "svg", isSVG: true });
    // The line that begins with the second box.
    expect(middle).toMatchObject({ type: 3, textContent: " now\n" });
    expect(style(last as ElementNode)).toContain("vertical-align: top");
  });

  it("text: an inline box takes no height in a line the device kept at its height", () => {
    const inline = [
      { offset: 3, width: 44, height: 30 },
      { offset: 5, width: 10, height: 12, verticalAlign: "top" },
      { offset: 7, width: 10, height: 12, verticalAlign: "center" },
    ];
    const text = {
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 300,
      text: "In \uFFFC \uFFFC \uFFFC\nblue",
      inline,
      style: { fontSize: 15, lineHeight: 20 },
    };
    const boxes = (node: ElementNode) =>
      node.childNodes
        .filter(
          (child): child is ElementNode =>
            (child as ElementNode).attributes?.class === "rrm-inline",
        )
        .map(style);
    // Two lines of 20 in a box of 40.3: the device did not make the first line taller for the box of 30.
    expect(boxes(one({ ...text, height: 40.3, lineBreaks: [] }))).toEqual([
      "display: inline-block; position: relative; width: 44px; height: 30px; vertical-align: baseline; margin-top: -30px",
      "display: inline-block; position: relative; width: 10px; height: 12px; vertical-align: top; margin-bottom: -12px",
      "display: inline-block; position: relative; width: 10px; height: 12px; vertical-align: middle; margin-top: -6px; margin-bottom: -6px",
    ]);
    // A box of 55: the device made the line taller, and the browser does too.
    expect(boxes(one({ ...text, height: 55, lineBreaks: [] }))[0]).toBe(
      "display: inline-block; position: relative; width: 44px; height: 30px; vertical-align: baseline",
    );
    // Lines the SDK did not read: nothing says how high the device made them.
    expect(boxes(one({ ...text, height: 40.3 }))[0]).not.toContain("margin");
    // A text that is cut off: the device may have made the line taller and cut it.
    expect(
      boxes(
        one({
          ...text,
          height: 40.3,
          lineBreaks: [],
          style: { ...text.style, clip: true },
        }),
      )[0],
    ).not.toContain("margin");
  });

  /** What each paragraph of a text holds: its text, a span as [text, style], an inline box as 'box', an empty line as 'br'. */
  const paragraphsOf = (text: ElementNode) =>
    (text.childNodes as ElementNode[]).map((paragraph) => {
      expect(paragraph).toMatchObject({
        tagName: "div",
        attributes: { class: "rrm-paragraph" },
      });
      return paragraph.childNodes.map((node) => {
        if (node.type === 3) return node.textContent;
        if (node.type !== 2) return node.type;
        if (node.tagName === "br") return "br";
        if (node.attributes.class === "rrm-inline") return "box";
        return [
          (node.childNodes[0] as { textContent: string }).textContent,
          node.attributes.style,
        ];
      });
    });
  const spacingOf = (text: ElementNode) =>
    (text.childNodes as ElementNode[]).map(
      (paragraph) => paragraph.attributes.style,
    );

  it("text: with an indent or space after paragraphs, each paragraph is an element of its own", () => {
    const text = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 200,
      height: 120,
      text: "First one\nSecond\n\nFourth",
      style: { textIndent: 20, paragraphSpacing: 8 },
    });
    // Every paragraph takes the indent from the text.
    expect(style(text)).toContain("text-indent: 20px");
    // The newline that ends a paragraph is left out: the element ends the line. An empty paragraph keeps its line.
    expect(paragraphsOf(text)).toEqual([
      ["First one"],
      ["Second"],
      ["br"],
      ["Fourth"],
    ]);
    // Space after every paragraph but the last, where the text's box ends.
    expect(spacingOf(text)).toEqual([
      "margin-bottom: 8px",
      "margin-bottom: 8px",
      "margin-bottom: 8px",
      undefined,
    ]);
    // A newline at the very end starts no paragraph.
    const ending = one({
      id: 2,
      type: "text",
      ...box,
      text: "One\n",
      style: { paragraphSpacing: 8 },
    });
    expect(paragraphsOf(ending)).toEqual([["One"]]);
    expect(style(ending)).not.toContain("text-indent");
    // An indent alone: no space between the paragraphs.
    expect(
      spacingOf(
        one({
          id: 2,
          type: "text",
          ...box,
          text: "a\nb",
          style: { textIndent: -12 },
        }),
      ),
    ).toEqual([undefined, undefined]);
    expect(
      style(
        one({
          id: 2,
          type: "text",
          ...box,
          text: "a\nb",
          style: { textIndent: -12 },
        }),
      ),
    ).toContain("text-indent: -12px");
    // An inline box does not pass the indent on to what it holds.
    expect(styleSheet).toContain(".rrm-inline { text-indent: 0; }");
  });

  it("text: paragraphs break their lines where the device did, and do not double the break at their end", () => {
    // 11 starts the line after the newline, which lineBreaks lists as well.
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "Hello wide\nworld again",
      lineBreaks: [6, 11, 17],
      style: { paragraphSpacing: 4 },
    });
    expect(text.attributes.class).toBe("rrm rrm-text rrm-lines");
    expect(paragraphsOf(text)).toEqual([["Hello\nwide"], ["world\nagain"]]);
  });

  it("text: a span across the end of a paragraph is cut there, and one on the newline alone leaves nothing", () => {
    const bold = "font-weight: 700";
    const text = one({
      id: 2,
      type: "text",
      ...box,
      text: "abc def\nghi\njk",
      style: { paragraphSpacing: 6 },
      spans: [
        { start: 4, end: 10, style: { fontWeight: 700 } },
        { start: 11, end: 12, style: { color: "#ff0000" } },
      ],
    });
    expect(paragraphsOf(text)).toEqual([
      ["abc ", ["def", bold]],
      [["gh", bold], "i"],
      ["jk"],
    ]);
    // A span that ends on the newline, and one that begins after it.
    const touching = one({
      id: 2,
      type: "text",
      ...box,
      text: "ab\ncd",
      style: { textIndent: 8 },
      spans: [
        { start: 0, end: 3, link: true },
        { start: 3, end: 5, style: { fontStyle: "italic" } },
      ],
    });
    expect(paragraphsOf(touching)).toEqual([
      [["ab", undefined]],
      [["cd", "font-style: italic"]],
    ]);
    expect((touching.childNodes[0] as ElementNode).childNodes[0]).toMatchObject(
      { attributes: { class: "rrm-link" } },
    );
  });

  it("text: an inline box at either end of a paragraph stays in its paragraph", () => {
    const icon = { width: 16, height: 16 };
    const text = one({
      id: 2,
      type: "text",
      x: 0,
      y: 0,
      width: 200,
      height: 60,
      text: "\uFFFC Title\nBody \uFFFC\nAdjust now \uFFFC\nok",
      // 26 begins a line with the third box; 28 follows a newline.
      lineBreaks: [8, 15, 26, 28],
      style: { textIndent: 10 },
      inline: [
        { offset: 0, ...icon },
        { offset: 13, ...icon },
        { offset: 26, ...icon },
      ],
    });
    expect(paragraphsOf(text)).toEqual([
      ["box", " Title"],
      ["Body ", "box"],
      ["Adjust now \n", "box"],
      ["ok"],
    ]);
  });

  it("text: an indent or a space after paragraphs that cannot be used changes nothing", () => {
    const wireframe: Wireframe = {
      id: 2,
      type: "text",
      ...box,
      text: "a b\nc",
      lineBreaks: [4],
      spans: [{ start: 2, end: 5, style: { fontWeight: 700 } }],
    };
    const plain = one(wireframe);
    for (const extra of [
      { textIndent: 0, paragraphSpacing: 0 },
      { paragraphSpacing: -4 },
      { textIndent: "wide", paragraphSpacing: null },
    ]) {
      expect(one({ ...wireframe, style: extra as Wireframe["style"] })).toEqual(
        plain,
      );
    }
    // Neither is drawn from a span: a paragraph belongs to the whole text.
    const spanned = one({
      ...wireframe,
      spans: [
        { start: 0, end: 3, style: { textIndent: 20, paragraphSpacing: 8 } },
      ],
    });
    expect(JSON.stringify(spanned)).not.toContain("rrm-paragraph");
    expect(JSON.stringify(spanned)).not.toContain("text-indent");
  });

  it("input: the control takes the indent", () => {
    const control = one({
      id: 2,
      type: "input",
      ...box,
      inputType: "text",
      value: "x",
      style: { textIndent: 6, paragraphSpacing: 8 },
    }).childNodes[0] as ElementNode;
    expect(style(control)).toBe("text-indent: 6px");
  });

  it("placeholder: a labelled box, also for a type the converter does not know", () => {
    const placeholder = one({
      id: 2,
      type: "placeholder",
      ...box,
      label: "map",
    });
    expect(placeholder.attributes.class).toBe("rrm rrm-placeholder");
    expect(placeholder.childNodes[0]).toMatchObject({ textContent: "map" });
    const unknown = one({ id: 2, type: "hologram", ...box });
    expect(unknown.attributes.class).toBe("rrm rrm-placeholder");
    expect(style(unknown)).toContain("width: 100px; height: 40px");
  });
});

// --------------------------------------------------------------- style -----

describe("style", () => {
  const styled = (
    wireframeStyle: Wireframe["style"],
    extra: Partial<Wireframe> = {},
  ) =>
    style(
      element(
        documentOf([
          meta(),
          snapshot([
            {
              id: 2,
              type: "view",
              x: 0,
              y: 0,
              width: 200,
              height: 100,
              style: wireframeStyle,
              ...extra,
            },
          ]),
        ]),
        2,
      ),
    );

  it("surface properties", () => {
    const css = styled({
      opacity: 0.5,
      borderRadius: [4, 8, 0, 0],
      clip: true,
      shadow: { color: "#00000040", offsetY: 2, blur: 6 },
      transform: { rotation: 45, scaleX: 2, originX: 0, originY: 0 },
    });
    expect(css).toContain("opacity: 0.5");
    expect(css).toContain("border-radius: 4px 8px 0px 0px");
    expect(css).toContain("overflow: hidden");
    expect(css).toContain("box-shadow: 0px 2px 6px #00000040");
    expect(css).toContain("transform: rotate(45deg) scale(2, 1)");
    expect(css).toContain("transform-origin: 0% 0%");
  });

  it("a blur behind the box and a blur of the box, each with half the number", () => {
    const backdrop = styled({
      backdropBlur: 40,
      backgroundColor: "#ffffffb3",
      borderRadius: 22,
    });
    expect(backdrop).toContain("backdrop-filter: blur(20px)");
    expect(backdrop).toContain("-webkit-backdrop-filter: blur(20px)");
    expect(backdrop).toContain("background-color: #ffffffb3");
    expect(backdrop).not.toMatch(/(^|[^-])filter: blur/);
    const own = styled({ blur: 12 });
    expect(own).toContain("filter: blur(6px)");
    expect(own).not.toContain("backdrop-filter");
    for (const none of [
      { backdropBlur: 0, blur: 0 },
      { backdropBlur: -3, blur: -1 },
      { backdropBlur: "x", blur: null },
    ]) {
      expect(styled(none as never)).not.toContain("blur(");
    }
  });

  it("elevation gets the two shadows the converter chooses for that height", () => {
    // The shadow of the light above the screen, then the faint one all around.
    expect(styled({ elevation: 4 })).toContain(
      "box-shadow: 0 3px 6px rgba(0, 0, 0, 0.19), 0 0 1px 1px rgba(0, 0, 0, 0.02)",
    );
    expect(styled({ elevation: 0 })).not.toContain("box-shadow");
  });

  it("a linear gradient from top to bottom", () => {
    const css = styled({
      backgroundGradient: {
        type: "linear",
        from: [0.5, 0],
        to: [0.5, 1],
        stops: [
          { offset: 0, color: "#ff0000" },
          { offset: 1, color: "#0000ff" },
        ],
      },
    });
    expect(css).toContain(
      "background-image: linear-gradient(180deg, #ff0000 0%, #0000ff 100%)",
    );
  });

  it("a linear gradient between two points inside the box keeps its stops at those points", () => {
    const css = styled({
      backgroundGradient: {
        type: "linear",
        from: [0.25, 0.5],
        to: [0.75, 0.5],
        stops: [
          { offset: 0, color: "#ff0000" },
          { offset: 1, color: "#0000ff" },
        ],
      },
    });
    expect(css).toContain("linear-gradient(90deg, #ff0000 25%, #0000ff 75%)");
  });

  it("a radial gradient", () => {
    const css = styled({
      backgroundGradient: {
        type: "radial",
        center: [0.5, 0.5],
        radius: 40,
        stops: [
          { offset: 0, color: "#ffffff" },
          { offset: 1, color: "#000000" },
        ],
      },
    });
    expect(css).toContain(
      "radial-gradient(circle 40px at 50% 50%, #ffffff 0%, #000000 100%)",
    );
  });

  it("text properties", () => {
    const doc = documentOf([
      meta(),
      snapshot([
        {
          id: 2,
          type: "text",
          x: 0,
          y: 0,
          width: 10,
          height: 10,
          text: "a",
          style: {
            color: "#112233",
            fontSize: 18,
            fontWeight: 500,
            fontStyle: "italic",
            fontFamily: "Roboto",
            textAlign: "center",
            lineHeight: 24,
            textDecoration: "underline line-through",
          },
        },
      ]),
    ]);
    expect(style(element(doc, 2))).toContain(
      'color: #112233; font-size: 18px; font-weight: 500; font-style: italic; font-family: "Roboto", sans-serif; text-align: center; line-height: 24px; text-decoration: underline line-through',
    );
  });

  /** A text with this style, and a span over its first letter with the other. */
  const texted = (whole: Wireframe["style"], span: Wireframe["style"] = {}) => {
    const text = element(
      documentOf([
        meta(),
        snapshot([
          {
            id: 2,
            type: "text",
            x: 0,
            y: 0,
            width: 200,
            height: 20,
            text: "Outlined",
            style: whole,
            spans: [{ start: 0, end: 1, style: span }],
          },
        ]),
      ]),
      2,
    );
    return {
      whole: style(text),
      span: String((text.childNodes[0] as ElementNode).attributes.style ?? ""),
    };
  };

  it("lines drawn in their own style, color and thickness, after the lines", () => {
    const { whole, span } = texted(
      {
        textDecoration: "underline",
        textDecorationStyle: "wavy",
        textDecorationColor: "#FF0000",
        textDecorationThickness: 1.5,
      },
      {
        textDecoration: "line-through",
        textDecorationStyle: "double",
        textDecorationColor: "#0000ff80",
        textDecorationThickness: 3,
      },
    );
    expect(whole).toContain(
      "text-decoration: underline; text-decoration-style: wavy; text-decoration-color: #ff0000; text-decoration-thickness: 1.5px",
    );
    expect(span).toBe(
      "text-decoration: line-through; text-decoration-style: double; text-decoration-color: #0000ff80; text-decoration-thickness: 3px",
    );
    for (const lineStyle of ["dotted", "dashed"])
      expect(texted({ textDecorationStyle: lineStyle }).whole).toContain(
        `text-decoration-style: ${lineStyle}`,
      );
    // Solid is how CSS draws them anyway.
    expect(
      texted({ textDecoration: "underline", textDecorationStyle: "solid" })
        .whole,
    ).not.toContain("text-decoration-style");
  });

  it("outlined letters, with the fill left out by a color with no alpha", () => {
    const { whole, span } = texted(
      { color: "#00000000", textStroke: { width: 1.5, color: "#FF5533" } },
      { textStroke: { width: 0.75, color: "#000000" } },
    );
    expect(whole).toContain("color: #00000000");
    expect(whole).toContain("-webkit-text-stroke: 1.5px #ff5533");
    expect(span).toBe("-webkit-text-stroke: 0.75px #000000");
  });

  it("letter width and small capitals, for the whole text and for a span", () => {
    const { whole, span } = texted(
      { fontStretch: 75, fontVariant: "small-caps" },
      { fontStretch: 100, fontVariant: "all-small-caps" },
    );
    expect(whole).toContain("font-stretch: 75%; font-variant-caps: small-caps");
    // A span can bring back the normal width.
    expect(span).toBe("font-stretch: 100%; font-variant-caps: all-small-caps");
  });

  it("a span raised or lowered from the baseline, by a part of its size, that keeps its line as high", () => {
    expect(texted({}, { baselineShift: 0.5 }).span).toBe(
      "vertical-align: 0.5em; line-height: 0",
    );
    expect(texted({}, { baselineShift: -0.25 }).span).toBe(
      "vertical-align: -0.25em; line-height: 0",
    );
    expect(texted({}, { baselineShift: 0 }).span).toBe("");
    expect(texted({}, { baselineShift: 0.001 }).span).toBe("");
  });

  it("a whole text raised or lowered, drawn by a span over all of it, which a span of its own overrides", () => {
    const text = element(
      documentOf([
        meta(),
        snapshot([
          {
            id: 2,
            type: "text",
            x: 0,
            y: 0,
            width: 200,
            height: 20,
            text: "H2O",
            style: { baselineShift: 0.3 },
            spans: [{ start: 1, end: 2, style: { baselineShift: -0.2 } }],
          },
        ]),
      ]),
      2,
    );
    expect(style(text)).not.toContain("vertical-align");
    expect(text.childNodes).toMatchObject([
      {
        attributes: { style: "vertical-align: 0.3em; line-height: 0" },
        childNodes: [{ textContent: "H" }],
      },
      {
        attributes: { style: "vertical-align: -0.2em; line-height: 0" },
        childNodes: [{ textContent: "2" }],
      },
      {
        attributes: { style: "vertical-align: 0.3em; line-height: 0" },
        childNodes: [{ textContent: "O" }],
      },
    ]);
  });

  it("raised letters in a text whose device made their line taller have no line height of their own", () => {
    const text = element(
      documentOf([
        meta(),
        snapshot([
          {
            id: 2,
            type: "text",
            x: 0,
            y: 0,
            width: 200,
            height: 36,
            text: "m2",
            shiftGrowsLines: true,
            spans: [
              {
                start: 1,
                end: 2,
                style: { baselineShift: 0.5, backgroundColor: "#ffff00" },
              },
            ],
          },
        ]),
      ]),
      2,
    );
    expect((text.childNodes[1] as ElementNode).attributes.style).toBe(
      "vertical-align: 0.5em; background-color: #ffff00",
    );
  });

  it("a new text style value that is not what the format allows is left out", () => {
    const { whole, span } = texted(
      {
        textDecorationStyle: "groove",
        textDecorationColor: "red",
        textDecorationThickness: 0,
        textStroke: { width: 0, color: "#000000" },
        fontStretch: -50,
        fontVariant: "petite-caps",
      } as Wireframe["style"],
      {
        textStroke: { width: 2, color: "url(x)" },
        baselineShift: "up",
        fontStretch: "75%",
        textDecorationThickness: -1,
      } as unknown as Wireframe["style"],
    );
    expect(whole).toBe("left: 0px; top: 0px; width: 200px; height: 20px");
    expect(span).toBe("");
    expect(
      texted({ textStroke: { color: "#000000" } } as Wireframe["style"]).whole,
    ).not.toContain("stroke");
  });

  it("a value that is not what the format allows is left out", () => {
    const css = styled({
      backgroundColor: "red; background: url(x)",
      fontFamily: 'a"; color: red',
    } as Wireframe["style"]);
    expect(css).not.toContain("url(");
    expect(css).not.toContain("background");
  });
});

// ---------------------------------------------------------- UI changes -----

describe("UI change", () => {
  const start = () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([
        {
          id: 12,
          type: "view",
          x: 0,
          y: 0,
          width: 400,
          height: 400,
          children: [
            { id: 14, type: "view", x: 0, y: 0, width: 10, height: 10 },
            {
              id: 15,
              type: "text",
              x: 0,
              y: 20,
              width: 100,
              height: 20,
              text: "Total: 40.00",
            },
            { id: 40, type: "view", x: 0, y: 40, width: 10, height: 10 },
          ],
        },
      ]),
    ]);
    return converter;
  };
  const mutation = (converter: Converter, data: Record<string, unknown>) => {
    const [event] = converter.convert(change(data));
    return event?.data as RrwebMutationData;
  };

  it("removes by rrweb id", () => {
    const out = mutation(start(), { removes: [{ parentId: 12, id: 40 }] });
    expect(out.removes).toEqual([
      { parentId: rrwebIdOf(12), id: rrwebIdOf(40) },
    ]);
  });

  it("adds a wireframe and everything inside it, one node at a time", () => {
    const out = mutation(start(), {
      adds: [
        {
          parentId: 12,
          nextId: 15,
          node: {
            id: 57,
            type: "view",
            x: 16,
            y: 300,
            width: 120,
            height: 20,
            children: [
              {
                id: 58,
                type: "text",
                x: 0,
                y: 0,
                width: 120,
                height: 20,
                text: "3 items",
              },
            ],
          },
        },
      ],
    });
    expect(out.adds).toHaveLength(3);
    expect(out.adds[0]).toMatchObject({
      parentId: rrwebIdOf(12),
      nextId: rrwebIdOf(15),
      node: { id: rrwebIdOf(57), tagName: "div", childNodes: [] },
    });
    expect(out.adds[1]).toMatchObject({
      parentId: rrwebIdOf(57),
      nextId: null,
      node: { id: rrwebIdOf(58), childNodes: [] },
    });
    expect(out.adds[2]).toMatchObject({
      parentId: rrwebIdOf(58),
      nextId: null,
      node: { type: 3, textContent: "3 items" },
    });
  });

  it("adds that name each other are placed in any order", () => {
    const converter = start();
    const out = mutation(converter, {
      adds: [
        {
          parentId: 12,
          nextId: 61,
          node: { id: 60, type: "view", x: 0, y: 0, width: 1, height: 1 },
        },
        {
          parentId: 12,
          nextId: null,
          node: { id: 61, type: "view", x: 0, y: 0, width: 1, height: 1 },
        },
      ],
    });
    expect(out.adds.map((add) => add.node.id)).toEqual([
      rrwebIdOf(61),
      rrwebIdOf(60),
    ]);
    expect(out.adds[1]?.nextId).toBe(rrwebIdOf(61));
  });

  it("a new text is one text change on the text node", () => {
    const converter = start();
    const out = mutation(converter, {
      texts: [{ id: 15, value: "Total: 42.00" }],
    });
    expect(out.texts).toHaveLength(1);
    expect(out.texts[0]?.value).toBe("Total: 42.00");
    expect(out.texts[0]?.id).not.toBe(rrwebIdOf(15));
    expect(out.removes).toEqual([]);
    expect(out.adds).toEqual([]);
  });

  it("a text that gets spans is written again", () => {
    const out = mutation(start(), {
      texts: [{ id: 15, value: "Total: 42.00" }],
      attributes: [
        {
          id: 15,
          attributes: {
            spans: [{ start: 7, end: 12, style: { fontWeight: 700 } }],
          },
        },
      ],
    });
    expect(out.removes).toHaveLength(1);
    expect(out.removes[0]?.parentId).toBe(rrwebIdOf(15));
    expect(out.adds.map((add) => add.node.type)).toEqual([3, 2, 3]);
  });

  it("changed properties become a new style, and null removes a property", () => {
    const converter = start();
    const moved = mutation(converter, {
      attributes: [{ id: 14, attributes: { y: 220, style: { opacity: 0.5 } } }],
    });
    expect(moved.attributes).toEqual([
      {
        id: rrwebIdOf(14),
        attributes: {
          style:
            "left: 0px; top: 220px; width: 10px; height: 10px; opacity: 0.5",
        },
      },
    ]);
    const cleared = mutation(converter, {
      attributes: [{ id: 14, attributes: { style: { opacity: null } } }],
    });
    expect(cleared.attributes[0]?.attributes.style).toBe(
      "left: 0px; top: 220px; width: 10px; height: 10px",
    );
  });

  it("a wireframe that is added again without being removed has moved", () => {
    const out = mutation(start(), {
      adds: [
        {
          parentId: 1,
          nextId: null,
          node: { id: 40, type: "view", x: 0, y: 0, width: 10, height: 10 },
        },
      ],
    });
    expect(out.removes).toEqual([
      { parentId: rrwebIdOf(12), id: rrwebIdOf(40) },
    ]);
    expect(out.adds[0]).toMatchObject({
      parentId: rrwebIdOf(1),
      node: { id: rrwebIdOf(40) },
    });
  });

  it("a view added already scrolled is followed by a scroll event", () => {
    const converter = start();
    const events = converter.convert(
      change({
        adds: [
          {
            parentId: 12,
            nextId: null,
            node: {
              id: 70,
              type: "view",
              x: 0,
              y: 0,
              width: 10,
              height: 10,
              scrollY: 30,
            },
          },
        ],
      }),
    );
    expect(events).toHaveLength(2);
    expect(events[1]).toMatchObject({
      type: 3,
      data: { source: 3, id: rrwebIdOf(70), x: 0, y: 30 },
    });
  });

  it("a scrolling view whose content changes size gets the new size, and loses it with null", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([
        {
          id: 2,
          type: "view",
          x: 0,
          y: 0,
          width: 100,
          height: 200,
          scrollY: 300,
          contentHeight: 800,
        },
      ]),
    ]);
    const grown = mutation(converter, {
      attributes: [
        { id: 2, attributes: { contentHeight: 1266, contentWidth: 100 } },
      ],
    });
    expect(grown.attributes).toEqual([
      {
        id: rrwebIdOf(2),
        attributes: {
          style:
            "left: 0px; top: 0px; width: 100px; height: 200px; overflow: hidden; --rrm-content-width: 100px; --rrm-content-height: 1266px",
        },
      },
    ]);
    const gone = mutation(converter, {
      attributes: [
        { id: 2, attributes: { contentHeight: null, contentWidth: null } },
      ],
    });
    expect(gone.attributes).toEqual([
      {
        id: rrwebIdOf(2),
        attributes: {
          class: "rrm rrm-view",
          style:
            "left: 0px; top: 0px; width: 100px; height: 200px; overflow: hidden",
        },
      },
    ]);
    const back = mutation(converter, {
      attributes: [{ id: 2, attributes: { contentHeight: 900 } }],
    });
    expect(back.attributes[0]?.attributes).toMatchObject({
      class: "rrm rrm-view rrm-content-size",
    });
  });

  it("a text that gets a space after its paragraphs is written again in paragraphs", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([
        {
          id: 2,
          type: "text",
          x: 0,
          y: 0,
          width: 100,
          height: 60,
          text: "One\nTwo",
          lineBreaks: [4],
        },
      ]),
    ]);
    const added = (out: RrwebMutationData) =>
      out.adds.map(({ node }) =>
        node.type === 2
          ? node.tagName
          : node.type === 3
            ? node.textContent
            : node.type,
      );
    const out = mutation(converter, {
      attributes: [{ id: 2, attributes: { style: { paragraphSpacing: 10 } } }],
    });
    expect(out.removes).toHaveLength(1);
    expect(added(out)).toEqual(["div", "One", "div", "Two"]);
    expect(out.adds[0]).toMatchObject({
      parentId: rrwebIdOf(2),
      node: {
        attributes: { class: "rrm-paragraph", style: "margin-bottom: 10px" },
      },
    });
    // A new text in the same paragraphs is written again too.
    const changed = mutation(converter, {
      texts: [{ id: 2, value: "One\nThree" }],
    });
    expect(added(changed)).toEqual(["div", "One", "div", "Three"]);
  });

  it("an image that gets a URL becomes another element", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([{ id: 2, type: "image", x: 0, y: 0, width: 10, height: 10 }]),
    ]);
    const out = mutation(converter, {
      attributes: [{ id: 2, attributes: { src: "https://example.com/a.png" } }],
    });
    expect(out.removes).toEqual([{ parentId: rrwebIdOf(1), id: rrwebIdOf(2) }]);
    expect(out.adds[0]).toMatchObject({
      node: { id: rrwebIdOf(2), tagName: "img" },
    });
  });

  it("an image whose drawing changes gets a new SVG", () => {
    const converter = new Converter();
    const drawing = (d: string): Drawing => ({
      width: 24,
      height: 24,
      children: [{ type: "path", d, fill: "#000000" }],
    });
    converter.convertAll([
      meta(),
      snapshot([
        {
          id: 2,
          type: "image",
          x: 0,
          y: 0,
          width: 24,
          height: 24,
          vector: drawing("M0 0H24Z"),
        },
      ]),
    ]);
    const out = mutation(converter, {
      attributes: [{ id: 2, attributes: { vector: drawing("M0 0V24Z") } }],
    });
    expect(out.removes).toHaveLength(1);
    expect(out.adds[0]).toMatchObject({
      parentId: rrwebIdOf(2),
      node: { tagName: "svg", isSVG: true, childNodes: [] },
    });
    expect(out.adds[1]).toMatchObject({
      node: { tagName: "path", isSVG: true, attributes: { d: "M0 0V24Z" } },
    });
  });

  it("warns about a wireframe it does not know and carries on", () => {
    const warnings: string[] = [];
    const converter = new Converter({
      onWarning: (message) => warnings.push(message),
    });
    converter.convertAll([meta(), snapshot([])]);
    const [event] = converter.convert(
      change({
        removes: [{ parentId: 1, id: 99 }],
        texts: [{ id: 98, value: "x" }],
      }),
    );
    expect(event?.data).toMatchObject({ removes: [], texts: [] });
    expect(warnings).toHaveLength(2);
  });
});

// ------------------------------------------------------- other events -----

describe("events", () => {
  const start = () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([
        {
          id: 12,
          type: "view",
          x: 0,
          y: 0,
          width: 400,
          height: 400,
          scrollY: 0,
        },
        {
          id: 31,
          type: "input",
          x: 0,
          y: 0,
          width: 100,
          height: 40,
          inputType: "text",
          value: "",
        },
        {
          id: 32,
          type: "checkbox",
          x: 0,
          y: 0,
          width: 20,
          height: 20,
          checked: false,
        },
      ]),
    ]);
    return converter;
  };
  const touch = (
    type: number,
    x: number,
    y: number,
    timestamp: number,
    pointerId = 0,
  ): WireframeEvent => ({
    type: 3,
    timestamp,
    data: { source: 2, type, id: 12, x, y, pointerType: 2, pointerId },
  });

  it("passes meta, custom, annotation, plugin and viewport resize on unchanged", () => {
    const events: WireframeEvent[] = [
      meta(),
      {
        type: 5,
        timestamp: 1,
        data: { tag: "checkout-started", payload: { cartSize: 3 } },
      },
      {
        type: 8,
        timestamp: 2,
        data: { type: "timelineMarker", text: "Checkout started" },
      },
      {
        type: 6,
        timestamp: 3,
        data: {
          plugin: "rrmobile/lifecycle@1",
          payload: { state: "background" },
        },
      },
      { type: 6, timestamp: 3, data: { plugin: "someone/else@7", payload: 1 } },
      { type: 3, timestamp: 4, data: { source: 4, width: 891, height: 411 } },
    ];
    expect(convertEvents(events)).toEqual(events);
  });

  it("refuses a format version it does not read", () => {
    expect(() => convertEvents([meta(2)])).toThrow(ConvertError);
    expect(() => convertEvents([meta("1")])).toThrow(/version 1/);
  });

  it("adds a click after a tap and drops pointerId", () => {
    const converter = start();
    expect(converter.convert(touch(7, 120, 640, 5000))).toEqual([
      {
        type: 3,
        timestamp: 5000,
        data: {
          source: 2,
          type: 7,
          id: rrwebIdOf(12),
          x: 120,
          y: 640,
          pointerType: 2,
        },
      },
    ]);
    const out = converter.convert(touch(9, 122, 641, 5100));
    expect(out).toHaveLength(2);
    expect(out[1]).toEqual({
      type: 3,
      timestamp: 5100,
      data: {
        source: 2,
        type: 2,
        id: rrwebIdOf(12),
        x: 122,
        y: 641,
        pointerType: 2,
      },
    });
  });

  it("adds no click after a long press, a drag or a cancelled touch", () => {
    const converter = start();
    converter.convert(touch(7, 120, 640, 5000));
    expect(converter.convert(touch(9, 120, 640, 5500))).toHaveLength(1);
    converter.convert(touch(7, 120, 640, 6000));
    expect(converter.convert(touch(9, 120, 600, 6100))).toHaveLength(1);
    converter.convert(touch(7, 120, 640, 7000));
    expect(converter.convert(touch(10, 120, 640, 7050))).toHaveLength(1);
  });

  it("keeps the first finger and drops the others", () => {
    const converter = start();
    expect(converter.convert(touch(7, 10, 10, 5000, 1))).toEqual([]);
    const [move] = converter.convert({
      type: 3,
      timestamp: 5200,
      data: {
        source: 6,
        positions: [
          { x: 1, y: 2, id: 12, timeOffset: -50 },
          { x: 3, y: 4, id: 12, timeOffset: -40, pointerId: 1 },
        ],
      },
    });
    expect(move?.data).toEqual({
      source: 6,
      positions: [{ x: 1, y: 2, id: rrwebIdOf(12), timeOffset: -50 }],
    });
  });

  it("shows a mouse as a mouse", () => {
    const converter = start();
    const mouse = (
      type: number,
      x: number,
      y: number,
      timestamp: number,
    ): WireframeEvent => ({
      type: 3,
      timestamp,
      data: { source: 2, type, id: 12, x, y, pointerType: 0, pointerId: 0 },
    });
    const move = (source: number, timestamp: number): WireframeEvent => ({
      type: 3,
      timestamp,
      data: { source, positions: [{ x: 1, y: 2, id: 12, timeOffset: -50 }] },
    });
    const moved = {
      positions: [{ x: 1, y: 2, id: rrwebIdOf(12), timeOffset: -50 }],
    };

    // A mouse that moves, with a button down or not, is a mouse move in the format too.
    expect(converter.convert(move(1, 4000))).toEqual([
      { type: 3, timestamp: 4000, data: { source: 1, ...moved } },
    ]);
    // A press is rrweb's MouseDown.
    expect(converter.convert(mouse(7, 120, 640, 5000))).toEqual([
      {
        type: 3,
        timestamp: 5000,
        data: {
          source: 2,
          type: 1,
          id: rrwebIdOf(12),
          x: 120,
          y: 640,
          pointerType: 0,
        },
      },
    ]);
    expect(converter.convert(move(1, 5050))).toEqual([
      { type: 3, timestamp: 5050, data: { source: 1, ...moved } },
    ]);
    // A release is rrweb's MouseUp, with a click after it.
    expect(converter.convert(mouse(9, 122, 641, 5100))).toEqual([
      {
        type: 3,
        timestamp: 5100,
        data: {
          source: 2,
          type: 0,
          id: rrwebIdOf(12),
          x: 122,
          y: 641,
          pointerType: 0,
        },
      },
      {
        type: 3,
        timestamp: 5100,
        data: {
          source: 2,
          type: 2,
          id: rrwebIdOf(12),
          x: 122,
          y: 641,
          pointerType: 0,
        },
      },
    ]);
    // A press that the system takes away ends as a MouseUp, with no click.
    converter.convert(mouse(7, 120, 640, 6000));
    expect(
      converter
        .convert(mouse(10, 120, 640, 6050))
        .map((event) => (event.data as { type: number }).type),
    ).toEqual([0]);
    // A finger's way stays a touch move.
    converter.convert(touch(7, 10, 10, 7000));
    expect(converter.convert(move(6, 7050))).toEqual([
      { type: 3, timestamp: 7050, data: { source: 6, ...moved } },
    ]);
  });

  it("translates the id of a scroll", () => {
    const converter = start();
    expect(
      converter.convert({
        type: 3,
        timestamp: 1,
        data: { source: 3, id: 12, x: 0, y: 480 },
      }),
    ).toEqual([
      {
        type: 3,
        timestamp: 1,
        data: { source: 3, id: rrwebIdOf(12), x: 0, y: 480 },
      },
    ]);
  });

  it("sends input, focus and blur to the control inside an input", () => {
    const converter = new Converter();
    const [, full] = converter.convertAll([
      meta(),
      snapshot([
        {
          id: 31,
          type: "input",
          x: 0,
          y: 0,
          width: 100,
          height: 40,
          inputType: "text",
          value: "",
        },
      ]),
    ]);
    const control = element((full?.data as { node: SerializedNode }).node, 31)
      .childNodes[0] as ElementNode;
    const [input] = converter.convert({
      type: 3,
      timestamp: 1,
      data: { source: 5, id: 31, text: "*****", isChecked: false },
    });
    expect(input?.data).toEqual({
      source: 5,
      id: control.id,
      text: "*****",
      isChecked: false,
    });
    const [focus] = converter.convert({
      type: 3,
      timestamp: 2,
      data: { source: 2, type: 5, id: 31 },
    });
    expect(focus?.data).toEqual({ source: 2, type: 5, id: control.id });
  });

  it("sends the input of a checkbox to its form element, with children or without", () => {
    const converter = new Converter();
    const [, full] = converter.convertAll([
      meta(),
      snapshot([
        {
          id: 32,
          type: "checkbox",
          x: 0,
          y: 0,
          width: 20,
          height: 20,
          checked: false,
        },
        {
          id: 33,
          type: "checkbox",
          x: 0,
          y: 30,
          width: 40,
          height: 40,
          checked: false,
          children: [
            { id: 34, type: "image", x: 8, y: 8, width: 24, height: 24 },
          ],
        },
      ]),
    ]);
    const node = (full?.data as { node: SerializedNode }).node;
    for (const id of [32, 33]) {
      const widget = element(node, id).childNodes[0] as ElementNode;
      const [input, ...rest] = converter.convert({
        type: 3,
        timestamp: 1,
        data: { source: 5, id, text: "", isChecked: true },
      });
      expect(rest).toEqual([]);
      expect(input?.data).toEqual({
        source: 5,
        id: widget.id,
        text: "",
        isChecked: true,
      });
    }
  });

  it("keeps fields beside the envelope, such as sequenceId", () => {
    const [full] = convertEvents([{ ...snapshot([]), sequenceId: 7 }]);
    expect(full?.sequenceId).toBe(7);
  });

  it("does not change the events it is given", () => {
    const events = [
      meta(),
      snapshot([
        {
          id: 2,
          type: "text",
          x: 0,
          y: 0,
          width: 1,
          height: 1,
          text: "a",
          style: { color: "#000000" },
        },
      ]),
      change({
        attributes: [{ id: 2, attributes: { style: { color: "#ffffff" } } }],
      }),
    ];
    const copy = JSON.parse(JSON.stringify(events));
    convertEvents(events);
    expect(events).toEqual(copy);
  });
});

// ------------------------------------------------------------ web views -----

describe("web views", () => {
  const webView: Wireframe = {
    id: 31,
    type: "web",
    x: 0,
    y: 100,
    width: 400,
    height: 300,
    identifier: "help_page",
  };

  const web = (
    payload: Record<string, unknown>,
    timestamp = 3000,
  ): WireframeEvent => ({
    type: 6,
    timestamp,
    data: { plugin: "rrmobile/web@1", payload },
  });

  const pageEvent = (
    type: number,
    data: unknown,
    timestamp = 50,
  ): Record<string, unknown> => ({ type, data, timestamp });

  const pageDocument = {
    type: 0,
    id: 1,
    childNodes: [
      { type: 1, id: 2, name: "html", publicId: "", systemId: "" },
      {
        type: 2,
        id: 3,
        tagName: "html",
        attributes: {},
        childNodes: [
          {
            type: 2,
            id: 4,
            tagName: "body",
            attributes: {},
            childNodes: [
              {
                type: 2,
                id: 5,
                tagName: "input",
                attributes: { value: "***" },
                childNodes: [],
              },
            ],
          },
        ],
      },
    ],
  };

  const pageSnapshot = (timestamp = 3000) =>
    web(
      {
        id: 31,
        event: pageEvent(2, {
          node: pageDocument,
          initialOffset: { top: 0, left: 0 },
        }),
      },
      timestamp,
    );

  const frameOf = (node: SerializedNode): ElementNode => {
    const frame = element(node, 31).childNodes[0];
    if (!frame || frame.type !== 2) throw new Error("No frame");
    return frame;
  };

  const mutationData = (event: { data: unknown } | undefined) =>
    event?.data as RrwebMutationData & { isAttachIframe?: boolean };

  it("is a placeholder labelled web holding a hidden frame until a page arrives", () => {
    const doc = documentOf([meta(), snapshot([webView])]);
    const div = element(doc, 31);
    expect(div.tagName).toBe("div");
    expect(div.attributes.class).toBe("rrm rrm-placeholder rrm-web");
    expect(div.attributes["data-rrm-label"]).toBe("web");
    expect(frameOf(doc).tagName).toBe("iframe");
    expect(div.childNodes[1]).toMatchObject({ type: 3, textContent: "web" });
    expect(styleSheet).toContain(
      ".rrm-web.rrm-web-shown > .rrm-web-frame { display: block; }",
    );
  });

  it("puts the page in the frame with IDs of its own, and shows the frame", () => {
    const converter = new Converter();
    const [, full] = converter.convertAll([meta(), snapshot([webView])]);
    const doc = (full?.data as { node: SerializedNode }).node;
    const out = converter.convert(pageSnapshot());
    expect(out).toHaveLength(2);
    const [shown, attach] = out;
    expect(mutationData(shown).attributes).toEqual([
      {
        id: rrwebIdOf(31),
        attributes: { class: "rrm rrm-placeholder rrm-web rrm-web-shown" },
      },
    ]);
    expect(attach?.timestamp).toBe(3000);
    const data = mutationData(attach);
    expect(data.isAttachIframe).toBe(true);
    expect(data.adds).toHaveLength(1);
    expect(data.adds[0]?.parentId).toBe(frameOf(doc).id);
    const page = data.adds[0]?.node as SerializedNode;
    const pageIds = allIds(page);
    expect(new Set(pageIds).size).toBe(5);
    for (const id of pageIds) expect(allIds(doc)).not.toContain(id);
    expect(page.type).toBe(0);
    // Every node but the document says which document it belongs to.
    expect(
      (find(page, pageIds[1] as number) as { rootId?: number }).rootId,
    ).toBe(page.id);
  });

  it("leaves out the page meta, Load, DomContentLoaded and viewport resize events", () => {
    const converter = new Converter();
    converter.convertAll([meta(), snapshot([webView]), pageSnapshot()]);
    expect(
      converter.convert(
        web({
          id: 31,
          event: pageEvent(4, {
            href: "https://example.test/",
            width: 400,
            height: 300,
          }),
        }),
      ),
    ).toEqual([]);
    expect(converter.convert(web({ id: 31, event: pageEvent(1, {}) }))).toEqual(
      [],
    );
    expect(converter.convert(web({ id: 31, event: pageEvent(0, {}) }))).toEqual(
      [],
    );
    expect(
      converter.convert(
        web({
          id: 31,
          event: pageEvent(3, { source: 4, width: 1, height: 1 }),
        }),
      ),
    ).toEqual([]);
  });

  it("translates the IDs of the page events and gives them the time of the web page event", () => {
    const converter = new Converter();
    const out = converter.convertAll([
      meta(),
      snapshot([webView]),
      pageSnapshot(),
    ]);
    const page = mutationData(out[out.length - 1]).adds[0]
      ?.node as SerializedNode;
    const [inputId, bodyId] = [5, 4].map(
      (own) => allIds(page)[[1, 2, 3, 4, 5].indexOf(own)] as number,
    );
    const [input] = converter.convert(
      web(
        {
          id: 31,
          event: pageEvent(
            3,
            { source: 5, id: 5, text: "****", isChecked: false },
            77,
          ),
        },
        4000,
      ),
    );
    expect(input).toEqual({
      type: 3,
      timestamp: 4000,
      data: { source: 5, id: inputId, text: "****", isChecked: false },
    });
    const [added] = converter.convert(
      web({
        id: 31,
        event: pageEvent(3, {
          source: 0,
          removes: [{ parentId: 4, id: 5 }],
          adds: [
            {
              parentId: 4,
              nextId: null,
              node: { type: 3, id: 6, textContent: "Hello" },
            },
          ],
          texts: [],
          attributes: [{ id: 4, attributes: { class: "ready" } }],
        }),
      }),
    );
    const data = mutationData(added);
    expect(data.removes).toEqual([{ parentId: bodyId, id: inputId }]);
    expect(data.attributes).toEqual([
      { id: bodyId, attributes: { class: "ready" } },
    ]);
    expect(data.adds[0]).toMatchObject({
      parentId: bodyId,
      nextId: null,
      node: { type: 3, textContent: "Hello", rootId: page.id },
    });
    expect(allIds(page)).not.toContain(data.adds[0]?.node.id);
  });

  it("shows the placeholder again when the page left", () => {
    const converter = new Converter();
    converter.convertAll([meta(), snapshot([webView]), pageSnapshot()]);
    const [hidden] = converter.convert(web({ id: 31, left: true }, 5000));
    expect(hidden?.timestamp).toBe(5000);
    expect(mutationData(hidden).attributes).toEqual([
      {
        id: rrwebIdOf(31),
        attributes: { class: "rrm rrm-placeholder rrm-web" },
      },
    ]);
    // Its events stop there.
    expect(
      converter.convert(
        web({ id: 31, event: pageEvent(3, { source: 3, id: 1, x: 0, y: 10 }) }),
      ),
    ).toEqual([]);
  });

  it("puts the page back after every full snapshot of the app, with its changes since", () => {
    const converter = new Converter();
    converter.convertAll([meta(), snapshot([webView]), pageSnapshot()]);
    converter.convert(
      web({ id: 31, event: pageEvent(3, { source: 3, id: 1, x: 0, y: 10 }) }),
    );
    converter.convert(
      web({
        id: 31,
        event: pageEvent(3, { source: 5, id: 5, text: "*", isChecked: false }),
      }),
    );
    converter.convert(
      web({ id: 31, event: pageEvent(3, { source: 3, id: 1, x: 0, y: 40 }) }),
    );
    const out = converter.convert(snapshot([webView], 9000));
    expect(
      out.map((event) => [
        event.type,
        (event.data as { source?: number }).source,
      ]),
    ).toEqual([
      [2, undefined],
      [3, 0],
      [3, 5],
      [3, 3],
    ]);
    for (const event of out) expect(event.timestamp).toBe(9000);
    const doc = (out[0]?.data as { node: SerializedNode }).node;
    expect(element(doc, 31).attributes.class).toBe(
      "rrm rrm-placeholder rrm-web rrm-web-shown",
    );
    expect(mutationData(out[1]).adds[0]?.parentId).toBe(frameOf(doc).id);
    // Only the last scroll of the document is kept.
    expect((out[3]?.data as { y: number }).y).toBe(40);
  });

  it("does not put back a page that left", () => {
    const converter = new Converter();
    converter.convertAll([
      meta(),
      snapshot([webView]),
      pageSnapshot(),
      web({ id: 31, left: true }),
    ]);
    expect(converter.convert(snapshot([webView], 9000))).toHaveLength(1);
  });

  it("keeps a page whose web view is not on the screen and puts it in when it comes", () => {
    const converter = new Converter();
    converter.convertAll([meta(), snapshot([])]);
    expect(converter.convert(pageSnapshot())).toEqual([]);
    expect(
      converter.convert(
        web({
          id: 31,
          event: pageEvent(3, {
            source: 5,
            id: 5,
            text: "**",
            isChecked: false,
          }),
        }),
      ),
    ).toEqual([]);
    const out = converter.convert(
      change({ adds: [{ parentId: 1, nextId: null, node: webView }] }, 6000),
    );
    expect(
      out.map(
        (event) =>
          (event.data as { source?: number; isAttachIframe?: boolean })
            .isAttachIframe ?? (event.data as { source?: number }).source,
      ),
    ).toEqual([0, true, 5]);
    const add = mutationData(out[0]).adds.find(
      (item) => item.node.id === rrwebIdOf(31),
    );
    expect((add?.node as ElementNode).attributes.class).toContain(
      "rrm-web-shown",
    );
  });

  it("numbers the page again when a UI change builds its web view again", () => {
    // rrweb's player keeps the IDs of a document that went away with its frame, and builds
    // nothing for a document whose ID it already knows. So the new frame would stay empty.
    const converter = new Converter();
    const first = converter.convertAll([
      meta(),
      snapshot([webView]),
      pageSnapshot(),
    ]);
    const firstIds = allIds(
      mutationData(first[first.length - 1]).adds[0]?.node as SerializedNode,
    );
    converter.convert(
      web({
        id: 31,
        event: pageEvent(3, { source: 5, id: 5, text: "*", isChecked: false }),
      }),
    );
    const out = converter.convert(
      change(
        {
          removes: [{ parentId: 1, id: 31 }],
          adds: [{ parentId: 1, nextId: null, node: webView }],
        },
        6000,
      ),
    );
    const attach = out.find((event) => mutationData(event).isAttachIframe);
    const secondIds = allIds(
      mutationData(attach).adds[0]?.node as SerializedNode,
    );
    expect(secondIds).toHaveLength(firstIds.length);
    for (const id of secondIds) expect(firstIds).not.toContain(id);
    // The changes since the page's full snapshot, and the page's later events, use the new IDs.
    const input = out[out.length - 1]?.data as { source: number; id: number };
    expect(input.source).toBe(5);
    expect(secondIds).toContain(input.id);
    const [later] = converter.convert(
      web({
        id: 31,
        event: pageEvent(3, { source: 5, id: 5, text: "**", isChecked: false }),
      }),
    );
    expect((later?.data as { id: number }).id).toBe(input.id);
  });

  it("shows nothing of a page before its full snapshot", () => {
    const converter = new Converter();
    converter.convertAll([meta(), snapshot([webView])]);
    expect(
      converter.convert(
        web({
          id: 31,
          event: pageEvent(3, {
            source: 5,
            id: 5,
            text: "*",
            isChecked: false,
          }),
        }),
      ),
    ).toEqual([]);
  });

  it("numbers a page again at each of its full snapshots", () => {
    const converter = new Converter();
    const first = converter.convertAll([
      meta(),
      snapshot([webView]),
      pageSnapshot(),
    ]);
    const second = converter.convert(pageSnapshot(3500));
    const before = allIds(
      mutationData(first[first.length - 1]).adds[0]?.node as SerializedNode,
    );
    const after = allIds(
      mutationData(second[second.length - 1]).adds[0]?.node as SerializedNode,
    );
    expect(after).toHaveLength(before.length);
    for (const id of after) expect(before).not.toContain(id);
  });

  it("does not change the page events it is given", () => {
    const events = [
      meta(),
      snapshot([webView]),
      pageSnapshot(),
      web({
        id: 31,
        event: pageEvent(3, {
          source: 0,
          removes: [],
          adds: [
            {
              parentId: 4,
              nextId: null,
              node: { type: 3, id: 6, textContent: "a" },
            },
          ],
          texts: [],
          attributes: [],
        }),
      }),
    ];
    const copy = JSON.parse(JSON.stringify(events));
    convertEvents(events);
    expect(events).toEqual(copy);
  });
});
