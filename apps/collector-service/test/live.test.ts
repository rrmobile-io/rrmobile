import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import path from "node:path";

import { afterEach, beforeEach, describe, expect, it } from "vitest";

import { RECEIVING_MS, lastCheckpoint } from "../src/lib/live.ts";
import { devicesStream, liveStream } from "../src/server/live.server.ts";
import {
  appendEvents,
  deleteRecording,
  receivingRecordings,
  watchEvents,
} from "../src/server/storage.server.ts";
import type { RecordedEvent, RecordingMeta } from "../src/lib/types.ts";

const of = (type: number, timestamp = 0): RecordedEvent => ({
  type,
  timestamp,
  data: {},
});

const info = {
  version: 1,
  platform: "android",
  toolkit: "compose",
  sdk: "0.1.0",
};
const meta = (timestamp: number, href: string): RecordedEvent => ({
  type: 4,
  timestamp,
  data: { href, width: 400, height: 800, rrmobile: info },
});
const snapshot = (timestamp: number, text: string): RecordedEvent => ({
  type: 2,
  timestamp,
  data: {
    node: {
      id: 1,
      type: "view",
      x: 0,
      y: 0,
      width: 400,
      height: 800,
      children: [
        { id: 2, type: "text", x: 0, y: 0, width: 100, height: 20, text },
      ],
    },
    initialOffset: { top: 0, left: 0 },
  },
});
const custom = (timestamp: number, tag: string): RecordedEvent => ({
  type: 5,
  timestamp,
  data: { tag, payload: {} },
});

/** Reads server-sent events from a response, one at a time. */
function reader(response: Response) {
  const stream = response.body!.getReader();
  const decoder = new TextDecoder();
  let text = "";
  return {
    async next(): Promise<{
      name: string;
      data: {
        events: RecordedEvent[];
        closed: boolean;
        lead: number | null;
        id?: string;
        devices?: RecordingMeta[];
        error?: string;
      };
    }> {
      for (;;) {
        const end = text.indexOf("\n\n");
        if (end >= 0) {
          const block = text.slice(0, end);
          text = text.slice(end + 2);
          if (block.startsWith(":")) continue;
          const name = block.match(/^event: (.*)$/m)?.[1] ?? "";
          return {
            name,
            data: JSON.parse(block.match(/^data: (.*)$/m)?.[1] ?? "null"),
          };
        }
        const { value, done } = await stream.read();
        if (done) throw new Error("The stream ended.");
        text += decoder.decode(value, { stream: true });
      }
    },
    cancel: () => stream.cancel(),
  };
}

describe("lastCheckpoint", () => {
  it("is the meta event in front of the last full snapshot", () => {
    expect(lastCheckpoint([of(4), of(2), of(3), of(4), of(2), of(3)])).toBe(3);
  });

  it("is the full snapshot itself when no meta event is in front of it", () => {
    expect(lastCheckpoint([of(4), of(2), of(3), of(2), of(3)])).toBe(3);
  });

  it("is 0 when there is no full snapshot yet", () => {
    expect(lastCheckpoint([of(4), of(3)])).toBe(0);
    expect(lastCheckpoint([])).toBe(0);
  });
});

describe("watching a recording", () => {
  let dir = "";
  beforeEach(async () => {
    dir = await mkdtemp(path.join(tmpdir(), "collector-live-"));
    process.env.COLLECTOR_DATA_DIR = dir;
  });
  afterEach(async () => {
    await deleteRecording("rec");
    delete process.env.COLLECTOR_DATA_DIR;
    await rm(dir, { recursive: true, force: true });
  });

  it("gives what is stored, then every batch after it, and stops when asked", async () => {
    await appendEvents("rec", [of(4, 1), of(2, 2)], null);
    const seen: number[][] = [];
    const watched = await watchEvents("rec", (events) =>
      seen.push(events.map((event) => event.timestamp)),
    );
    expect(watched.events?.map((event) => event.timestamp)).toEqual([1, 2]);

    await appendEvents("rec", [of(3, 3)], null);
    await appendEvents("rec", [of(3, 4), of(3, 5)], null);
    expect(seen).toEqual([[3], [4, 5]]);

    watched.stop();
    await appendEvents("rec", [of(3, 6)], null);
    expect(seen).toEqual([[3], [4, 5]]);
  });

  it("watches nothing when there is no such recording", async () => {
    expect((await watchEvents("nobody", () => undefined)).events).toBeNull();
    expect(
      (await liveStream(new Request("http://localhost/x"), "nobody")).status,
    ).toBe(404);
  });

  it("streams a recording of rrweb's own events as it is", async () => {
    const page = { type: 0, id: 1, childNodes: [] };
    const rrweb = (timestamp: number): RecordedEvent[] => [
      {
        type: 4,
        timestamp,
        data: { href: "http://localhost/", width: 800, height: 600 },
      },
      {
        type: 2,
        timestamp,
        data: { node: page, initialOffset: { top: 0, left: 0 } },
      },
    ];
    const said: RecordedEvent = {
      type: 5,
      timestamp: 1,
      data: { tag: "recording-meta", payload: { eventFormat: "rrweb" } },
    };
    await appendEvents("rec", [said, ...rrweb(1)], null);
    const abort = new AbortController();
    const stream = reader(
      await liveStream(
        new Request("http://localhost/x", { signal: abort.signal }),
        "rec",
      ),
    );

    const start = await stream.next();
    expect(start.name).toBe("start");
    expect(start.data.events).toEqual(rrweb(1));

    const change: RecordedEvent = {
      type: 3,
      timestamp: 9,
      data: { source: 0, texts: [], attributes: [], removes: [], adds: [] },
    };
    await appendEvents("rec", [change], null);
    const next = await stream.next();
    expect(next.data.events).toEqual([change]);

    abort.abort();
    await stream.cancel();
  });

  it("streams rrweb events from the last checkpoint, then what arrives", async () => {
    await appendEvents(
      "rec",
      [
        custom(1, "recording-meta"),
        meta(1, "home"),
        snapshot(1, "one"),
        meta(5, "cart"),
        snapshot(5, "two"),
      ],
      null,
    );
    const abort = new AbortController();
    const response = await liveStream(
      new Request("http://localhost/x", { signal: abort.signal }),
      "rec",
    );
    expect(response.headers.get("content-type")).toContain("text/event-stream");
    const stream = reader(response);

    const start = await stream.next();
    expect(start.name).toBe("start");
    expect(start.data.closed).toBe(false);
    expect(typeof start.data.lead).toBe("number");
    expect(start.data.events.map((event) => event.type)).toEqual([4, 2]);
    expect((start.data.events[0]?.data as { href: string }).href).toBe("cart");

    await appendEvents("rec", [meta(9, "bag"), snapshot(9, "three")], null);
    const next = await stream.next();
    expect(next.name).toBe("events");
    expect(next.data.events.map((event) => event.type)).toEqual([4, 2]);
    // The events are stamped 9, and the service stored them now: the device's clock looks far behind.
    expect(next.data.lead).toBeLessThan(0);
    expect(next.data.lead).toBeGreaterThan(9 - Date.now() - 1000);

    // The uploader's own events are not part of the replay, but a close event is reported.
    await appendEvents("rec", [custom(10, "close-temporary")], null);
    const closed = await stream.next();
    expect(closed.data.closed).toBe(true);

    abort.abort();
    await stream.cancel();
  });
});

describe("the devices that are receiving", () => {
  let dir = "";
  beforeEach(async () => {
    dir = await mkdtemp(path.join(tmpdir(), "collector-devices-"));
    process.env.COLLECTOR_DATA_DIR = dir;
  });
  afterEach(async () => {
    for (const id of ["one", "two", "bad"]) await deleteRecording(id);
    delete process.env.COLLECTOR_DATA_DIR;
    await rm(dir, { recursive: true, force: true });
  });

  const ids = (recordings: RecordingMeta[] | undefined): string[] =>
    (recordings ?? []).map((recording) => recording.id);

  it("lists a recording that got events, until it is closed, deleted or quiet for half a minute", async () => {
    await appendEvents("one", [meta(1, "home"), snapshot(1, "one")], null);
    await appendEvents("two", [meta(1, "home"), snapshot(1, "two")], null);
    expect(ids(receivingRecordings()).sort()).toEqual(["one", "two"]);

    await appendEvents("one", [custom(2, "close-temporary")], null);
    expect(ids(receivingRecordings())).toEqual(["two"]);

    // A closed recording that gets events again is receiving again.
    await appendEvents("one", [of(3, 3)], null);
    expect(ids(receivingRecordings()).sort()).toEqual(["one", "two"]);

    await deleteRecording("one");
    expect(ids(receivingRecordings())).toEqual(["two"]);

    expect(ids(receivingRecordings(Date.now() + RECEIVING_MS - 1000))).toEqual([
      "two",
    ]);
    expect(receivingRecordings(Date.now() + RECEIVING_MS + 1000)).toEqual([]);
    // Once idle, it stays out until its next events.
    expect(receivingRecordings()).toEqual([]);
    await appendEvents("two", [of(3, 4)], null);
    expect(ids(receivingRecordings())).toEqual(["two"]);
  });

  it("streams every receiving recording in one answer, and drops one that is closed", async () => {
    await appendEvents(
      "one",
      [
        custom(1, "recording-meta"),
        meta(1, "home"),
        snapshot(1, "one"),
        meta(5, "cart"),
        snapshot(5, "two"),
      ],
      null,
    );
    const abort = new AbortController();
    const response = devicesStream(
      new Request("http://localhost/x", { signal: abort.signal }),
    );
    expect(response.headers.get("content-type")).toContain("text/event-stream");
    const stream = reader(response);

    // The list comes before the recording's events, so the page has a place for them.
    const listed = await stream.next();
    expect(listed.name).toBe("devices");
    expect(ids(listed.data.devices)).toEqual(["one"]);
    const start = await stream.next();
    expect(start.name).toBe("start");
    expect(start.data.id).toBe("one");
    expect(start.data.events.map((event) => event.type)).toEqual([4, 2]);
    expect((start.data.events[0]?.data as { href: string }).href).toBe("cart");

    // A second device joins while the page is open.
    await appendEvents("two", [meta(1, "home"), snapshot(1, "one")], null);
    const joined = await stream.next();
    expect(joined.name).toBe("devices");
    expect(ids(joined.data.devices).sort()).toEqual(["one", "two"]);
    const second = await stream.next();
    expect([second.name, second.data.id]).toEqual(["start", "two"]);

    await appendEvents("one", [meta(9, "bag"), snapshot(9, "three")], null);
    let next = await stream.next();
    // The list is sent again when a summary changed, about once a second; the events do not wait for it.
    while (next.name === "devices") next = await stream.next();
    expect([next.name, next.data.id]).toEqual(["events", "one"]);
    expect(next.data.events.map((event) => event.type)).toEqual([4, 2]);

    // A closed recording leaves the list at once.
    await appendEvents("two", [custom(10, "close-permanent")], null);
    let left = await stream.next();
    while (left.name !== "devices" || left.data.devices?.length !== 1)
      left = await stream.next();
    expect(ids(left.data.devices)).toEqual(["one"]);

    abort.abort();
    await stream.cancel();
  });

  it("reports a recording the converter refuses and carries on with the others", async () => {
    const said: RecordedEvent = {
      type: 5,
      timestamp: 1,
      data: { tag: "recording-meta", payload: { eventFormat: "pixels" } },
    };
    await appendEvents("bad", [said, meta(1, "home")], null);
    const abort = new AbortController();
    const stream = reader(
      devicesStream(
        new Request("http://localhost/x", { signal: abort.signal }),
      ),
    );

    expect((await stream.next()).name).toBe("devices");
    const failure = await stream.next();
    expect([failure.name, failure.data.id]).toEqual(["failure", "bad"]);
    expect(failure.data.error).toContain("pixels");

    await appendEvents("one", [meta(1, "home"), snapshot(1, "one")], null);
    let next = await stream.next();
    while (next.name === "devices") next = await stream.next();
    expect([next.name, next.data.id]).toEqual(["start", "one"]);

    abort.abort();
    await stream.cancel();
  });
});
