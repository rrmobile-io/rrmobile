import { describe, expect, it } from "vitest";

import {
  ReplayReader,
  convertRecording,
  eventFormatOf,
} from "../src/server/convert.server.ts";
import type { RecordedEvent } from "../src/lib/types.ts";

const recordingMeta = (payload: Record<string, unknown>): RecordedEvent => ({
  type: 5,
  timestamp: 1,
  data: { tag: "recording-meta", payload },
});

// A wireframe-format recording, as an rrmobile SDK makes it.
const info = {
  version: 1,
  platform: "android",
  toolkit: "compose",
  sdk: "0.1.0",
};
const wireframe: RecordedEvent[] = [
  {
    type: 4,
    timestamp: 2,
    data: { href: "home", width: 400, height: 800, rrmobile: info },
  },
  {
    type: 2,
    timestamp: 3,
    data: {
      node: {
        id: 1,
        type: "view",
        x: 0,
        y: 0,
        width: 400,
        height: 800,
        children: [],
      },
      initialOffset: { top: 0, left: 0 },
    },
  },
];

// rrweb's own events, as rrweb makes them of a page.
const page = {
  type: 0,
  id: 1,
  childNodes: [
    { type: 2, id: 2, tagName: "html", attributes: {}, childNodes: [] },
  ],
};
const rrweb: RecordedEvent[] = [
  {
    type: 4,
    timestamp: 2,
    data: { href: "http://localhost/", width: 800, height: 600 },
  },
  {
    type: 2,
    timestamp: 3,
    data: { node: page, initialOffset: { top: 0, left: 0 } },
  },
  { type: 5, timestamp: 4, data: { tag: "checkout", payload: { step: 2 } } },
];

describe("what a recording says its events are", () => {
  it("is read from the metadata that comes before any event", () => {
    expect(
      eventFormatOf([recordingMeta({ eventFormat: "rrweb" }), ...rrweb]),
    ).toBe("rrweb");
    expect(
      eventFormatOf([
        recordingMeta({ eventFormat: "wireframe" }),
        ...wireframe,
      ]),
    ).toBe("wireframe");
  });

  it("is the wireframe format when the uploader does not say", () => {
    expect(
      eventFormatOf([
        recordingMeta({ domain: "com.example.app" }),
        ...wireframe,
      ]),
    ).toBe("wireframe");
    expect(eventFormatOf(wireframe)).toBe("wireframe");
    expect(
      eventFormatOf([recordingMeta({ eventFormat: 7 }), ...wireframe]),
    ).toBe("wireframe");
  });

  it("is not taken from metadata that an app adds later", () => {
    const later = [
      recordingMeta({ domain: "com.example.app" }),
      ...wireframe,
      recordingMeta({ eventFormat: "rrweb" }),
    ];
    expect(eventFormatOf(later)).toBe("wireframe");
  });

  it("is not known before the first event", () => {
    expect(eventFormatOf([])).toBeNull();
  });
});

describe("converting a recording", () => {
  it("runs the converter on a recording in the wireframe format", () => {
    const replay = convertRecording([
      recordingMeta({ eventFormat: "wireframe" }),
      ...wireframe,
    ]);
    expect(replay.error).toBeNull();
    const snapshot = replay.events.find((event) => event.type === 2);
    // rrweb's document, and no longer a wireframe.
    expect((snapshot?.data as { node: { type: unknown } }).node.type).toBe(0);
  });

  it("leaves rrweb's own events as they are, without the uploader's own", () => {
    const replay = convertRecording([
      recordingMeta({ eventFormat: "rrweb" }),
      ...rrweb,
    ]);
    expect(replay).toEqual({ events: rrweb, warnings: [], error: null });
  });

  it("refuses a recording in a format it does not know", () => {
    const replay = convertRecording([
      recordingMeta({ eventFormat: "pixels" }),
      ...rrweb,
    ]);
    expect(replay.events).toEqual([]);
    expect(replay.error).toContain('"pixels"');
  });
});

/** As rrweb's browser client sends a page: its own metadata, which says no `eventFormat`, rrweb's first events, and the page. */
const fromBrowserClient: RecordedEvent[] = [
  {
    type: 5,
    timestamp: 1,
    data: { tag: "recording-meta", payload: { domain: "localhost" } },
  },
  { type: 0, timestamp: 2, data: {} },
  {
    type: 4,
    timestamp: 3,
    data: { href: "http://localhost:4130/", width: 1280, height: 720 },
  },
  {
    type: 2,
    timestamp: 4,
    data: {
      node: { type: 0, id: 1, childNodes: [] },
      initialOffset: { top: 0, left: 0 },
    },
  },
  {
    type: 3,
    timestamp: 5,
    data: { source: 0, removes: [], adds: [], texts: [], attributes: [] },
  },
  {
    type: 4,
    timestamp: 6,
    data: { href: "shop/cart", width: 1280, height: 720 },
  },
];

describe("a recording that rrweb made itself, whose metadata does not say so", () => {
  it("is known by its first meta event, which has no rrmobile object", () => {
    expect(eventFormatOf(fromBrowserClient)).toBe("rrweb");
    // Not yet by the metadata alone.
    expect(eventFormatOf(fromBrowserClient.slice(0, 1))).toBeNull();
  });

  it("is kept as it is, without the uploader’s own events", () => {
    const replay = convertRecording(fromBrowserClient);
    expect(replay.error).toBeNull();
    expect(replay.warnings).toEqual([]);
    expect(replay.events).toEqual(fromBrowserClient.slice(1));
    // The same objects: nothing was converted.
    expect(replay.events[2]).toBe(fromBrowserClient[3]);
  });

  it("is told from the wireframe format by its first meta event", () => {
    const converted = convertRecording(wireframe).events;
    const page = (
      converted[1]?.data as { node: { type: number; childNodes: unknown[] } }
    ).node;
    // The converter answers a full snapshot with a whole page of its own.
    expect(page.type).toBe(0);
    expect(page.childNodes.length).toBeGreaterThan(0);
  });

  it("stays kept when its events arrive in pieces", () => {
    const reader = new ReplayReader();
    expect(reader.read(fromBrowserClient.slice(0, 3))).toEqual(
      fromBrowserClient.slice(1, 3),
    );
    expect(reader.read(fromBrowserClient.slice(3))).toEqual(
      fromBrowserClient.slice(3),
    );
  });
});
