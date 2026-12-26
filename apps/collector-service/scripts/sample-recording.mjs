// A made-up recording, as an uploader would send it: a shop, seen on a phone. All data is fake.
// send-sample.mjs sends it, and the packaged collector adds it with --sample.

import { randomUUID } from "node:crypto";

/** An ID for a new copy of the recording. */
export const sampleId = () => `sample-${randomUUID()}`;

const WIDTH = 411;
const HEIGHT = 891;
const start = Date.now() - 20_000;
const at = (ms) => start + ms;

// ------------------------------------------------------------ screens ------

const purple = "#6750a4";
const text = (id, x, y, width, height, value, style = {}, more = {}) => ({
  id,
  type: "text",
  x,
  y,
  width,
  height,
  text: value,
  style,
  ...more,
});

const product = (id, y, name, price, color) => ({
  id,
  type: "view",
  x: 16,
  y,
  width: 379,
  height: 96,
  style: { backgroundColor: "#ffffff", borderRadius: 16, elevation: 2 },
  children: [
    {
      id: id + 1,
      type: "image",
      x: 12,
      y: 12,
      width: 72,
      height: 72,
      style: { borderRadius: 12, backgroundColor: color },
    },
    text(id + 2, 100, 16, 200, 22, name, {
      fontSize: 16,
      fontWeight: 600,
      color: "#1d1b20",
    }),
    text(id + 3, 100, 42, 200, 20, price, { fontSize: 14, color: "#49454f" }),
    {
      id: id + 4,
      type: "view",
      x: 291,
      y: 30,
      width: 76,
      height: 36,
      identifier: `add_${id}`,
      style: { backgroundColor: purple, borderRadius: 18 },
      children: [
        text(id + 5, 0, 9, 76, 18, "Add", {
          fontSize: 13,
          fontWeight: 600,
          color: "#ffffff",
          textAlign: "center",
        }),
      ],
    },
  ],
});

const shopScreen = {
  id: 1,
  type: "root",
  width: WIDTH,
  height: HEIGHT,
  children: [
    {
      id: 2,
      type: "view",
      x: 0,
      y: 0,
      width: WIDTH,
      height: HEIGHT,
      style: { backgroundColor: "#f7f2fa" },
      children: [
        {
          id: 3,
          type: "view",
          x: 0,
          y: 0,
          width: WIDTH,
          height: 104,
          style: {
            backgroundGradient: {
              type: "linear",
              from: [0, 0],
              to: [1, 1],
              stops: [
                { offset: 0, color: "#6750a4" },
                { offset: 1, color: "#b69df8" },
              ],
            },
          },
          children: [
            text(4, 16, 48, 220, 34, "Corner Shop", {
              fontSize: 26,
              fontWeight: 700,
              color: "#ffffff",
            }),
            {
              id: 5,
              type: "view",
              x: 331,
              y: 46,
              width: 64,
              height: 36,
              identifier: "cart_button",
              style: {
                backgroundColor: "#ffffff33",
                borderRadius: 18,
                borderWidth: 1,
                borderColor: "#ffffff",
              },
              children: [
                text(6, 0, 8, 62, 18, "Cart 0", {
                  fontSize: 13,
                  fontWeight: 600,
                  color: "#ffffff",
                  textAlign: "center",
                }),
              ],
            },
          ],
        },
        {
          id: 10,
          type: "view",
          x: 0,
          y: 104,
          width: WIDTH,
          height: 787,
          scrollY: 0,
          children: [
            text(
              11,
              16,
              16,
              379,
              44,
              "Fresh today. Free delivery on orders over 20.00",
              { fontSize: 15, color: "#49454f", lineHeight: 22 },
              {
                lineBreaks: [13],
                spans: [
                  {
                    start: 13,
                    end: 26,
                    style: { fontWeight: 700, color: purple },
                  },
                ],
              },
            ),
            product(20, 76, "Sourdough loaf", "4.50", "#ffd8a8"),
            product(30, 188, "Oat milk, 1 l", "2.20", "#d0ebff"),
            product(40, 300, "Free-range eggs", "3.80", "#fff3bf"),
            product(50, 412, "Olive oil, 500 ml", "8.90", "#d8f5a2"),
            product(60, 524, "Dark chocolate", "2.95", "#e5dbff"),
            {
              id: 70,
              type: "placeholder",
              x: 16,
              y: 636,
              width: 379,
              height: 160,
              label: "map",
              style: { borderRadius: 16 },
            },
            product(80, 812, "Coffee beans", "11.00", "#ffc9c9"),
            product(90, 924, "Sea salt", "1.60", "#c5f6fa"),
            text(99, 16, 1040, 379, 20, "That is everything for today.", {
              fontSize: 13,
              color: "#79747e",
              textAlign: "center",
            }),
          ],
        },
      ],
    },
  ],
};

const field = (id, y, label, inputType, value, masked) => ({
  id,
  type: "input",
  x: 16,
  y,
  width: 379,
  height: 56,
  inputType,
  value,
  ...(masked ? { masked: true } : {}),
  style: {
    borderRadius: 8,
    borderWidth: 1,
    borderColor: "#79747e",
    fontSize: 16,
    color: "#1d1b20",
    backgroundColor: "#ffffff",
  },
  children: [
    text(id + 1, 12, -9, label.length * 7 + 10, 16, label, {
      fontSize: 12,
      color: purple,
      backgroundColor: "#f7f2fa",
    }),
  ],
});

const checkoutScreen = {
  id: 1,
  type: "root",
  width: WIDTH,
  height: HEIGHT,
  children: [
    {
      id: 100,
      type: "view",
      x: 0,
      y: 0,
      width: WIDTH,
      height: HEIGHT,
      style: { backgroundColor: "#f7f2fa" },
      children: [
        text(101, 16, 56, 300, 34, "Checkout", {
          fontSize: 26,
          fontWeight: 700,
          color: "#1d1b20",
        }),
        text(102, 16, 100, 379, 20, "Total: 6.70", {
          fontSize: 15,
          color: "#49454f",
        }),
        field(110, 148, "Email", "email", "", true),
        field(120, 228, "Card number", "number", "", true),
        {
          id: 130,
          type: "checkbox",
          x: 16,
          y: 310,
          width: 24,
          height: 24,
          checked: false,
        },
        text(131, 52, 312, 300, 20, "Save this card", {
          fontSize: 15,
          color: "#1d1b20",
        }),
        {
          id: 132,
          type: "switch",
          x: 16,
          y: 354,
          width: 52,
          height: 32,
          checked: true,
        },
        text(133, 80, 360, 300, 20, "Send me the receipt", {
          fontSize: 15,
          color: "#1d1b20",
        }),
        text(134, 16, 410, 300, 20, "Tip", { fontSize: 15, color: "#1d1b20" }),
        {
          id: 135,
          type: "slider",
          x: 16,
          y: 436,
          width: 379,
          height: 32,
          value: 0,
          min: 0,
          max: 20,
        },
        {
          id: 136,
          type: "progress",
          x: 16,
          y: 492,
          width: 379,
          height: 4,
          value: 0.5,
          shape: "linear",
        },
        {
          id: 140,
          type: "view",
          x: 16,
          y: 780,
          width: 379,
          height: 56,
          identifier: "pay_button",
          style: {
            backgroundColor: purple,
            borderRadius: 28,
            shadow: { color: "#00000040", offsetY: 2, blur: 6 },
          },
          children: [
            text(141, 0, 18, 379, 20, "Pay now", {
              fontSize: 14,
              fontWeight: 500,
              color: "#ffffff",
              textAlign: "center",
            }),
          ],
        },
      ],
    },
  ],
};

// ------------------------------------------------------------- events ------

const info = {
  version: 1,
  platform: "android",
  toolkit: "compose",
  sdk: "0.0.0-sample",
  appVersion: "1.0.0",
  appBuild: "100",
  osVersion: "17",
  density: 2.625,
  layoutDirection: "ltr",
};
const meta = (ms, href) => ({
  type: 4,
  timestamp: at(ms),
  data: { href, width: WIDTH, height: HEIGHT, rrmobile: info },
});
const snapshot = (ms, node) => ({
  type: 2,
  timestamp: at(ms),
  data: { node, initialOffset: { top: 0, left: 0 } },
});
const change = (ms, data) => ({
  type: 3,
  timestamp: at(ms),
  data: {
    source: 0,
    removes: [],
    adds: [],
    texts: [],
    attributes: [],
    ...data,
  },
});
const touch = (ms, type, id, x, y) => ({
  type: 3,
  timestamp: at(ms),
  data: { source: 2, type, id, x, y, pointerType: 2, pointerId: 0 },
});
const tap = (ms, id, x, y) => [
  touch(ms, 7, id, x, y),
  touch(ms + 90, 9, id, x + 1, y + 1),
];
const scroll = (ms, id, y) => ({
  type: 3,
  timestamp: at(ms),
  data: { source: 3, id, x: 0, y },
});
const input = (ms, id, value, isChecked = false) => ({
  type: 3,
  timestamp: at(ms),
  data: { source: 5, id, text: value, isChecked },
});

/** A finger dragging up the list, and the list following it. */
function drag(ms, fromScroll, toScroll) {
  const events = [touch(ms, 7, 10, 200, 700)];
  const steps = 12;
  const positions = [];
  for (let i = 1; i <= steps; i++) {
    const t = i / steps;
    const eased = 1 - (1 - t) * (1 - t);
    const y = 700 - 420 * eased;
    positions.push({
      x: 200,
      y: Math.round(y),
      id: 10,
      timeOffset: (i - steps) * 30,
    });
    events.push(
      scroll(
        ms + i * 30,
        10,
        Math.round(fromScroll + (toScroll - fromScroll) * eased),
      ),
    );
  }
  events.push({
    type: 3,
    timestamp: at(ms + steps * 30),
    data: { source: 6, positions },
  });
  events.push(touch(ms + steps * 30 + 20, 9, 10, 200, 280));
  return events;
}

const typing = (ms, id, length) =>
  Array.from({ length }, (_, i) => input(ms + i * 110, id, "*".repeat(i + 1)));

const recording = [
  meta(0, "Shop"),
  snapshot(4, shopScreen),
  {
    type: 5,
    timestamp: at(300),
    data: { tag: "shop-opened", payload: { products: 7 } },
  },

  // Add the first product: the button changes and the cart counts up.
  ...tap(1400, 24, 345, 230),
  change(1560, {
    texts: [
      { id: 25, value: "Added" },
      { id: 6, value: "Cart 1" },
    ],
    attributes: [
      { id: 24, attributes: { style: { backgroundColor: "#1d1b20" } } },
    ],
  }),

  // Add the second one.
  ...tap(2600, 34, 345, 342),
  change(2760, {
    texts: [
      { id: 35, value: "Added" },
      { id: 6, value: "Cart 2" },
    ],
    attributes: [
      { id: 34, attributes: { style: { backgroundColor: "#1d1b20" } } },
    ],
  }),

  // A banner slides in over the list, then leaves.
  change(3000, {
    adds: [
      {
        parentId: 2,
        nextId: null,
        node: {
          id: 200,
          type: "view",
          x: 16,
          y: 811,
          width: 379,
          height: 48,
          style: { backgroundColor: "#322f35", borderRadius: 8, elevation: 6 },
          children: [
            text(201, 16, 14, 347, 20, "Oat milk, 1 l is in your cart", {
              fontSize: 14,
              color: "#f5eff7",
            }),
          ],
        },
      },
    ],
  }),

  // Scroll down the list and back a little.
  ...drag(3800, 0, 420),
  change(4500, { removes: [{ parentId: 2, id: 200 }] }),
  ...drag(5200, 420, 620),
  {
    type: 8,
    timestamp: at(6000),
    data: { type: "timelineMarker", text: "Reached the end of the list" },
  },

  // Open the cart: a new screen is a meta event and a full snapshot.
  ...tap(6800, 5, 362, 64),
  meta(7100, "Checkout"),
  snapshot(7104, checkoutScreen),
  {
    type: 5,
    timestamp: at(7150),
    data: { tag: "checkout-started", payload: { cartSize: 2 } },
  },

  // Fill in the form. Typed values are masked before they leave the app.
  ...tap(7900, 110, 120, 176),
  { type: 3, timestamp: at(8000), data: { source: 2, type: 5, id: 110 } },
  {
    type: 6,
    timestamp: at(8200),
    data: {
      plugin: "rrmobile/keyboard@1",
      payload: { visible: true, height: 320 },
    },
  },
  ...typing(8400, 110, 14),
  { type: 3, timestamp: at(10100), data: { source: 2, type: 6, id: 110 } },
  ...tap(10200, 120, 120, 256),
  { type: 3, timestamp: at(10300), data: { source: 2, type: 5, id: 120 } },
  ...typing(10500, 120, 16),
  { type: 3, timestamp: at(12400), data: { source: 2, type: 6, id: 120 } },
  {
    type: 6,
    timestamp: at(12500),
    data: {
      plugin: "rrmobile/keyboard@1",
      payload: { visible: false, height: 0 },
    },
  },

  // Controls.
  ...tap(13000, 130, 28, 322),
  input(13100, 130, "", true),
  ...tap(13800, 132, 42, 370),
  input(13900, 132, "", false),
  touch(14600, 7, 135, 30, 452),
  ...[2, 4, 6, 8, 10].map((value, i) =>
    input(14700 + i * 80, 135, String(value)),
  ),
  touch(15200, 9, 135, 200, 452),
  change(15300, {
    texts: [{ id: 102, value: "Total: 7.70, with a tip of 1.00" }],
    attributes: [
      {
        id: 102,
        attributes: {
          spans: [
            { start: 7, end: 11, style: { fontWeight: 700, color: "#1d1b20" } },
          ],
        },
      },
      { id: 136, attributes: { value: 0.9 } },
    ],
  }),

  // Pay, and the app goes to the background.
  ...tap(16400, 140, 205, 808),
  change(16560, {
    texts: [{ id: 141, value: "Paid. Thank you!" }],
    attributes: [
      { id: 140, attributes: { style: { backgroundColor: "#2f9e44" } } },
      { id: 136, attributes: { value: 1 } },
    ],
  }),
  {
    type: 5,
    timestamp: at(16600),
    data: { tag: "order-paid", payload: { total: 7.7 } },
  },
  {
    type: 6,
    timestamp: at(18000),
    data: { plugin: "rrmobile/lifecycle@1", payload: { state: "background" } },
  },
];

// What an uploader adds: a recording-meta event first, a number on every
// other event, and a close event at the end.
const numbered = recording.map((event, sequenceId) => ({
  ...event,
  sequenceId,
}));
export const sampleEvents = [
  {
    type: 5,
    timestamp: at(0),
    data: {
      tag: "recording-meta",
      payload: {
        sample: true,
        sender: "send-sample.mjs",
        includePii: false,
        eventFormat: "wireframe",
      },
    },
  },
  ...numbered,
  {
    type: 5,
    timestamp: at(18050),
    data: { tag: "close-permanent", payload: {} },
    sequenceId: numbered.length,
  },
];
