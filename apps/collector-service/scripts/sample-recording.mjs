// A made-up recording, as an uploader would send it: a shop, seen on a phone. All data is fake.
// send-sample.mjs sends it, and the packaged collector adds it with --sample.

import { randomUUID } from "node:crypto";

import {
  HEIGHT,
  WIDTH,
  checkoutScreen,
  shopScreen,
  text,
} from "./sample-screens.mjs";

/** An ID for a new copy of the recording. */
export const sampleId = () => `sample-${randomUUID()}`;

const start = Date.now() - 20_000;
const at = (ms) => start + ms;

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
