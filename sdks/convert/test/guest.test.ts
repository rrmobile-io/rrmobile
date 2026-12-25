import { beforeEach, describe, expect, it } from "vitest";

import {
  COMPOSE_PLUGIN_NAME,
  GUEST_CLASS,
  GUEST_HIDDEN_CLASS,
  GUEST_ID_BASE,
  GuestConverter,
  composeGuest,
  composePlugin,
  guestStyleSheet,
  styleSheet,
} from "../src/index.ts";
import type {
  ElementNode,
  GuestPlace,
  RecordedEvent,
  RrwebMutationData,
  Wireframe,
  WireframeEvent,
} from "../src/index.ts";

// ------------------------------------------------------------- helpers -----

const meta = (href = "", timestamp = 1000): WireframeEvent => ({
  type: 4,
  timestamp,
  data: {
    href,
    width: 400,
    height: 800,
    rrmobile: { version: 1, platform: "kmp", toolkit: "compose", sdk: "0.1.0" },
  },
});

const text = (id: number, value: string): Wireframe => ({
  id,
  type: "text",
  x: 10,
  y: 10 * id,
  width: 200,
  height: 20,
  text: value,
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

const place: GuestPlace = {
  parentId: 7,
  nextId: 9,
  left: 0,
  top: 64,
  width: 400,
  height: 800,
};

const mutationOf = (event: RecordedEvent | undefined): RrwebMutationData => {
  expect(event?.type).toBe(3);
  return event?.data as RrwebMutationData;
};

// ------------------------------------------------------ GuestConverter -----

describe("a guest in another page", () => {
  it("turns a full snapshot into one UI change that adds a container at the place it is given", () => {
    const guest = new GuestConverter();
    expect(guest.convert(meta())).toEqual([]);
    const out = guest.convert(snapshot([text(2, "Sourdough loaf")]), place);
    expect(out).toHaveLength(1);
    const data = mutationOf(out[0]);
    expect(data.removes).toEqual([]);

    const [container, ...rest] = data.adds;
    expect(container?.parentId).toBe(7);
    expect(container?.nextId).toBe(9);
    const element = container?.node as ElementNode;
    expect(element.tagName).toBe("div");
    expect(element.attributes.class).toBe(GUEST_CLASS);
    expect(element.attributes.style).toContain(
      "position: absolute; left: 0px; top: 64px; width: 400px; height: 800px;",
    );
    expect(element.attributes.style).toContain("pointer-events: none");

    // Everything else is inside the container, a parent before what it holds, each node by itself.
    const known = new Set([element.id]);
    for (const add of rest) {
      expect(known.has(add.parentId)).toBe(true);
      expect(add.nextId).toBeNull();
      if (add.node.type === 2) expect(add.node.childNodes).toEqual([]);
      known.add(add.node.id);
    }
    const tags = rest.map((add) =>
      add.node.type === 2 ? add.node.tagName : "#text",
    );
    expect(tags.slice(0, 3)).toEqual(["style", "#text", "div"]);
    expect(tags).not.toContain("body");
    expect(tags).not.toContain("html");
    const root = rest[2]?.node as ElementNode;
    expect(root.attributes.class).toContain("rrm-root");
    expect(JSON.stringify(data)).toContain("Sourdough loaf");
  });

  it("keeps every node ID away from rrweb’s own", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    const first = mutationOf(
      guest.convert(snapshot([text(2, "One")]), place)[0],
    );
    for (const add of first.adds)
      expect(add.node.id).toBeGreaterThan(GUEST_ID_BASE);

    const second = mutationOf(
      guest.convert(
        change({
          adds: [{ parentId: 1, nextId: 2, node: text(3, "Two") }],
          texts: [{ id: 2, value: "One!" }],
          removes: [],
        }),
      )[0],
    );
    for (const add of second.adds) {
      expect(add.node.id).toBeGreaterThan(GUEST_ID_BASE);
      expect(add.parentId).toBeGreaterThan(GUEST_ID_BASE);
    }
    expect(second.adds[0]?.nextId).toBeGreaterThan(GUEST_ID_BASE);
    // A text change names the text node inside the wireframe's element.
    const changed = [
      ...second.texts.map((item) => item.id),
      ...second.attributes.map((item) => item.id),
    ];
    expect(changed.length).toBeGreaterThan(0);
    for (const id of changed) expect(id).toBeGreaterThan(GUEST_ID_BASE);

    const scroll = guest.convert({
      type: 3,
      timestamp: 2100,
      data: { source: 3, id: 1, x: 0, y: 40 },
    });
    expect((scroll.at(-1)?.data as { id: number }).id).toBeGreaterThan(
      GUEST_ID_BASE,
    );
  });

  it("takes an amount of its own for the IDs", () => {
    const guest = new GuestConverter({ idBase: 5000 });
    guest.convert(meta());
    const ids = mutationOf(
      guest.convert(snapshot([text(2, "One")]), place)[0],
    ).adds.map((add) => add.node.id);
    expect(Math.min(...ids)).toBeGreaterThan(5000);
    expect(Math.max(...ids)).toBeLessThan(GUEST_ID_BASE);
  });

  it("removes its container before it adds the next full snapshot", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    const first = mutationOf(
      guest.convert(snapshot([text(2, "One")]), place)[0],
    );
    const container = first.adds[0]?.node.id;
    const second = mutationOf(
      guest.convert(snapshot([text(2, "Two")], 3000), {
        ...place,
        parentId: 7,
      })[0],
    );
    expect(second.removes).toEqual([{ parentId: 7, id: container }]);
    expect(second.adds[0]?.node.id).toBe(container);
  });

  it("removes nothing after rrweb took a full snapshot of the page", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    guest.convert(snapshot([text(2, "One")]), place);
    guest.left();
    expect(guest.isPresent).toBe(false);
    // What changed while the page does not hold the container fits nowhere.
    expect(
      guest.convert(change({ texts: [{ id: 2, value: "Lost" }] })),
    ).toEqual([]);
    const again = mutationOf(
      guest.convert(snapshot([text(2, "Two")], 3000), {
        ...place,
        parentId: 21,
      })[0],
    );
    expect(again.removes).toEqual([]);
    expect(again.adds[0]?.parentId).toBe(21);
  });

  it("yields nothing for a full snapshot with no place, and nothing before the first one", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    expect(
      guest.convert(change({ texts: [{ id: 2, value: "Early" }] })),
    ).toEqual([]);
    expect(guest.convert(snapshot([text(2, "One")]))).toEqual([]);
    expect(guest.isPresent).toBe(false);
  });

  it("marks a container in a shadow root as rrweb marks one", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    const data = mutationOf(
      guest.convert(snapshot([]), { ...place, inShadowRoot: true })[0],
    );
    expect((data.adds[0]?.node as { isShadow?: boolean }).isShadow).toBe(true);
    expect(mutationOf(guest.remove(4000) ?? undefined).removes).toEqual([
      { parentId: 7, id: data.adds[0]?.node.id, isShadow: true },
    ]);
    expect(guest.isPresent).toBe(false);
    expect(guest.remove(4001)).toBeNull();
  });

  it("follows the element it stands for when that moves or changes its size", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    const container = mutationOf(guest.convert(snapshot([]), place)[0]).adds[0]
      ?.node.id;
    expect(guest.move(place, 2000)).toBeNull();
    const moved = mutationOf(
      guest.move({ ...place, width: 600 }, 2001) ?? undefined,
    );
    expect(moved.attributes).toHaveLength(1);
    expect(moved.attributes[0]?.id).toBe(container);
    expect(moved.attributes[0]?.attributes.style).toContain("width: 600px");
  });

  it("leaves the size of the page to rrweb, and passes what names no node", () => {
    const guest = new GuestConverter();
    guest.convert(meta());
    guest.convert(snapshot([]), place);
    expect(
      guest.convert({
        type: 3,
        timestamp: 2000,
        data: { source: 4, width: 800, height: 600 },
      }),
    ).toEqual([]);
    const custom: WireframeEvent = {
      type: 5,
      timestamp: 2001,
      data: { tag: "checkout", payload: { step: 2 } },
    };
    expect(guest.convert(custom)).toEqual([custom]);
  });
});

describe("the style sheet of a guest", () => {
  it("holds only inside the container", () => {
    const sheet = guestStyleSheet(styleSheet);
    const rules = sheet.split("\n").filter(Boolean);
    expect(rules.length).toBeGreaterThan(20);
    for (const rule of rules) {
      if (rule.startsWith("@")) continue;
      const selectors = rule.slice(0, rule.indexOf("{"));
      for (const selector of selectors.split(","))
        expect(selector.trim().startsWith(`.${GUEST_CLASS} `)).toBe(true);
      expect(selectors).not.toMatch(/(^|[\s,>])(html|body)\b/);
    }
    expect(sheet).toContain(`.${GUEST_CLASS} > .rrm-root {`);
    expect(sheet).toContain(
      `.${GUEST_CLASS} .rrm-checkbox, .${GUEST_CLASS} .rrm-radio {`,
    );
    expect(sheet).toContain("@keyframes rrm-turn");
  });
});

// ----------------------------------------------- the plugin and the guest ---

/** A stand-in for the page and for rrweb, as far as the plugin and the guest use them. */
function stage() {
  const ids = new Map<unknown, number>();
  const holder = {
    nodeType: 1,
    parentNode: null,
    nextSibling: null,
    isConnected: true,
  };
  const after = {
    nodeType: 1,
    parentNode: holder,
    nextSibling: null,
    isConnected: true,
  };
  const canvas = {
    nodeType: 1,
    parentNode: holder as unknown,
    nextSibling: after as unknown,
    isConnected: true,
    offsetLeft: 0,
    offsetTop: 64,
    offsetWidth: 400,
    offsetHeight: 800,
  };
  ids.set(holder, 7).set(canvas, 8).set(after, 9);
  const emitted: RecordedEvent[] = [];
  const errors: string[] = [];
  let clock = 5000;
  let requests = 0;
  const plugin = composePlugin();
  plugin.getMirror({
    nodeMirror: { getId: (node: unknown) => ids.get(node) ?? -1 },
  });
  /** rrweb's side: an event goes through the plugin's eventProcessor and then to `emit`. */
  const rrwebEmits = (event: Omit<RecordedEvent, "timestamp">) =>
    emitted.push(plugin.eventProcessor({ ...event, timestamp: clock++ }));
  const start = () =>
    plugin.observer(
      (payload) =>
        rrwebEmits({ type: 6, data: { plugin: plugin.name, payload } }),
      globalThis,
      {},
    );
  const guest = composeGuest({
    requestSnapshot: () => {
      requests += 1;
    },
    onError: (error) => errors.push(error.message),
    canvas: () => canvas,
  });
  return {
    ids,
    holder,
    canvas,
    emitted,
    errors,
    plugin,
    rrwebEmits,
    start,
    guest,
    requests: () => requests,
  };
}

/** Lets the microtasks that are queued run. */
const settled = async () => {
  for (let turn = 0; turn < 3; turn += 1) await Promise.resolve();
};

describe("the Compose plugin", () => {
  it("turns its own plugin event into the event it carries, and leaves every other event as it is", () => {
    const plugin = composePlugin();
    const carried = {
      type: 3,
      data: { source: 0, removes: [], adds: [], texts: [], attributes: [] },
    };
    const wrapped = {
      type: 6,
      data: { plugin: COMPOSE_PLUGIN_NAME, payload: carried },
      timestamp: 77,
    };
    const out = plugin.eventProcessor(wrapped);
    expect(out).toEqual({ ...carried, timestamp: 77 });
    // rrweb goes on to count the event it made: that one stays a plugin event.
    expect(wrapped.type).toBe(6);

    const other = {
      type: 6,
      data: { plugin: "rrweb/console@1", payload: {} },
      timestamp: 78,
    };
    expect(plugin.eventProcessor(other)).toBe(other);
    const page = { type: 3, data: { source: 1, positions: [] }, timestamp: 79 };
    expect(plugin.eventProcessor(page)).toBe(page);
  });

  it("adds the canvas once rrweb runs, and no plugin event reaches emit", () => {
    const { guest, start, emitted, requests, errors } = stage();
    // Nothing runs yet: what is pushed goes nowhere.
    guest.push(meta());
    guest.push(snapshot([text(2, "Early")]));
    expect(emitted).toEqual([]);
    expect(guest.isJoined).toBe(false);

    const stop = start();
    expect(guest.isJoined).toBe(true);
    expect(requests()).toBe(1);
    guest.push(meta());
    guest.push(snapshot([text(2, "Sourdough loaf")]));
    guest.push(change({ texts: [{ id: 2, value: "Rye loaf" }] }));
    expect(emitted.map((event) => event.type)).toEqual([3, 3]);
    expect(mutationOf(emitted[0]).adds[0]?.parentId).toBe(7);
    expect(mutationOf(emitted[0]).adds[0]?.nextId).toBe(9);
    expect(JSON.stringify(emitted[1])).toContain("Rye loaf");
    expect(
      emitted.every(
        (event) =>
          typeof event.timestamp === "number" && event.timestamp >= 5000,
      ),
    ).toBe(true);
    expect(errors).toEqual([]);

    guest.leave();
    expect(mutationOf(emitted[2]).removes).toHaveLength(1);
    guest.push(change({ texts: [{ id: 2, value: "After" }] }));
    expect(emitted).toHaveLength(3);
    stop();
  });

  it("hands the whole canvas over again after each full snapshot of rrweb’s", async () => {
    const { guest, start, emitted, rrwebEmits, requests, ids, holder } =
      stage();
    const stop = start();
    guest.push(meta());
    guest.push(snapshot([text(2, "One")]));
    expect(requests()).toBe(1);

    // rrweb checks out: its full snapshot has the page and nothing of the guest's, and its nodes have new IDs.
    ids.set(holder, 31);
    rrwebEmits({ type: 2, data: { node: {} } });
    await settled();
    expect(requests()).toBe(2);
    guest.push(change({ texts: [{ id: 2, value: "Between" }] }));
    guest.push(meta());
    guest.push(snapshot([text(2, "Two")], 6000));
    const again = mutationOf(emitted.at(-1));
    expect(again.removes).toEqual([]);
    expect(again.adds[0]?.parentId).toBe(31);
    expect(JSON.stringify(emitted)).not.toContain("Between");
    guest.leave();
    stop();
  });

  it("waits while rrweb has not recorded the canvas", () => {
    const { guest, start, emitted, ids, canvas, requests } = stage();
    ids.delete(canvas);
    const stop = start();
    guest.push(meta());
    guest.push(snapshot([text(2, "One")]));
    expect(emitted).toEqual([]);
    ids.set(canvas, 8);
    guest.push(snapshot([text(2, "One")]));
    expect(emitted).toHaveLength(1);
    expect(requests()).toBe(1);
    guest.leave();
    stop();
  });

  it("names a screen with a meta event of rrweb’s shape", () => {
    const { guest, start, emitted } = stage();
    const stop = start();
    guest.push(meta("shop/cart"));
    guest.push(meta("shop/cart"));
    expect(emitted).toHaveLength(1);
    expect(emitted[0]?.type).toBe(4);
    expect((emitted[0]?.data as { href: string }).href).toBe("shop/cart");
    expect(Object.keys(emitted[0]?.data as object).sort()).toEqual([
      "height",
      "href",
      "width",
    ]);
    guest.leave();
    stop();
  });

  it("takes the container out when the page moves the canvas", () => {
    const { guest, start, emitted, canvas, ids } = stage();
    const stop = start();
    guest.push(meta());
    guest.push(snapshot([text(2, "One")]));
    const elsewhere = {
      nodeType: 1,
      parentNode: null,
      nextSibling: null,
      isConnected: true,
    };
    ids.set(elsewhere, 40);
    canvas.parentNode = elsewhere;
    canvas.nextSibling = null;
    guest.push(change({ texts: [{ id: 2, value: "Moved" }] }));
    expect(mutationOf(emitted.at(-1)).removes).toEqual([
      { parentId: 7, id: mutationOf(emitted[0]).adds[0]?.node.id },
    ]);
    guest.push(snapshot([text(2, "Moved")], 7000));
    const added = mutationOf(emitted.at(-1));
    expect(added.removes).toEqual([]);
    expect(added.adds[0]?.parentId).toBe(40);
    expect(added.adds[0]?.nextId).toBeNull();
    guest.leave();
    stop();
  });

  it("reports an rrweb that does not run the plugin’s eventProcessor, and leaves after five failures", () => {
    const { guest, plugin, errors, emitted } = stage();
    // This rrweb gives the plugin event to emit as it is.
    const stop = plugin.observer(
      (payload) =>
        emitted.push({
          type: 6,
          data: { plugin: plugin.name, payload },
          timestamp: 1,
        }),
      globalThis,
      {},
    );
    guest.push(meta());
    for (let attempt = 0; attempt < 6; attempt += 1)
      guest.push(snapshot([text(2, "One")]));
    expect(errors).toHaveLength(5);
    expect(errors[0]).toContain("rrweb");
    expect(guest.isJoined).toBe(false);
    stop();
  });
});

// ------------------------------------------------ two canvases on a page -----

/** rrweb and a page with two canvases, each in an element of its own. */
function twoCanvases() {
  const ids = new Map<unknown, number>();
  const canvasIn = (parentId: number, top: number) => {
    const holder = {
      nodeType: 1,
      parentNode: null,
      nextSibling: null,
      isConnected: true,
    };
    const canvas = {
      nodeType: 1,
      parentNode: holder,
      nextSibling: null,
      isConnected: true,
      offsetLeft: 0,
      offsetTop: top,
      offsetWidth: 400,
      offsetHeight: 300,
    };
    ids.set(holder, parentId).set(canvas, parentId + 1);
    return canvas;
  };
  const emitted: RecordedEvent[] = [];
  const errors: string[] = [];
  let clock = 5000;
  const plugin = composePlugin();
  plugin.getMirror({
    nodeMirror: { getId: (node: unknown) => ids.get(node) ?? -1 },
  });
  const rrwebEmits = (event: Omit<RecordedEvent, "timestamp">) =>
    emitted.push(plugin.eventProcessor({ ...event, timestamp: clock++ }));
  const start = () =>
    plugin.observer(
      (payload) =>
        rrwebEmits({ type: 6, data: { plugin: plugin.name, payload } }),
      globalThis,
      {},
    );
  const guestFor = (canvas: unknown) => {
    const asked = { times: 0 };
    const guest = composeGuest({
      requestSnapshot: () => {
        asked.times += 1;
      },
      onError: (error) => errors.push(error.message),
      canvas: () => canvas,
    });
    return { guest, asked };
  };
  return { ids, canvasIn, emitted, errors, rrwebEmits, start, guestFor };
}

/** Every node ID a UI change adds, and the parents inside the guest's own container. */
const idsOf = (data: RrwebMutationData): number[] => [
  ...data.adds.map((add) => add.node.id),
  ...data.adds.slice(1).map((add) => add.parentId),
  ...data.texts.map((change) => change.id),
  ...data.removes.map((remove) => remove.id),
];

describe("two canvases on one page", () => {
  // Each test has a page of its own: the plugin and the guests meet in an object kept on the page.
  beforeEach(() => {
    delete (globalThis as Record<symbol, unknown>)[
      Symbol.for("rrmobile.compose")
    ];
  });

  it("are two guests: each adds its content after its own canvas, with node IDs of its own", () => {
    const { canvasIn, guestFor, start, emitted, errors } = twoCanvases();
    const shop = guestFor(canvasIn(7, 0));
    const cart = guestFor(canvasIn(20, 400));
    const stop = start();
    expect(shop.asked.times).toBe(1);
    expect(cart.asked.times).toBe(1);

    shop.guest.push(meta());
    shop.guest.push(snapshot([text(2, "Sourdough loaf")]));
    cart.guest.push(meta());
    cart.guest.push(snapshot([text(2, "Two items")]));
    expect(emitted).toHaveLength(2);
    const [first, second] = emitted.map(mutationOf);
    expect(first?.adds[0]?.parentId).toBe(7);
    expect(second?.adds[0]?.parentId).toBe(20);
    expect((first?.adds[0]?.node as ElementNode).attributes.style).toContain(
      "top: 0px",
    );
    expect((second?.adds[0]?.node as ElementNode).attributes.style).toContain(
      "top: 400px",
    );
    expect(JSON.stringify(first)).toContain("Sourdough loaf");
    expect(JSON.stringify(second)).toContain("Two items");

    // The same wireframe IDs, and no node ID in common: the second guest's start one range higher.
    for (const id of idsOf(first as RrwebMutationData)) {
      expect(id).toBeGreaterThanOrEqual(GUEST_ID_BASE);
      expect(id).toBeLessThan(2 * GUEST_ID_BASE);
    }
    for (const id of idsOf(second as RrwebMutationData)) {
      expect(id).toBeGreaterThanOrEqual(2 * GUEST_ID_BASE);
      expect(id).toBeLessThan(3 * GUEST_ID_BASE);
    }

    // A change in one canvas names only that guest's nodes.
    cart.guest.push(change({ texts: [{ id: 2, value: "Three items" }] }));
    const changed = mutationOf(emitted[2]);
    expect(changed.texts).toHaveLength(1);
    expect(changed.texts[0]?.id).toBeGreaterThanOrEqual(2 * GUEST_ID_BASE);
    expect(errors).toEqual([]);
    shop.guest.leave();
    cart.guest.leave();
    stop();
  });

  it("are both handed over again after a full snapshot of rrweb’s", async () => {
    const { canvasIn, guestFor, start, emitted, rrwebEmits } = twoCanvases();
    const shop = guestFor(canvasIn(7, 0));
    const cart = guestFor(canvasIn(20, 400));
    const stop = start();
    shop.guest.push(snapshot([text(2, "One")]));
    cart.guest.push(snapshot([text(2, "Two")]));
    rrwebEmits({ type: 2, data: { node: {} } });
    await settled();
    expect(shop.asked.times).toBe(2);
    expect(cart.asked.times).toBe(2);
    shop.guest.push(snapshot([text(2, "One")], 6000));
    cart.guest.push(snapshot([text(2, "Two")], 6001));
    const again = emitted.slice(-2).map(mutationOf);
    // rrweb's snapshot has nothing of the guests': nothing is removed first.
    expect(again.map((data) => data.removes)).toEqual([[], []]);
    expect(again.map((data) => data.adds[0]?.parentId)).toEqual([7, 20]);
    shop.guest.leave();
    cart.guest.leave();
    stop();
  });

  it("leave one by one, and a guest that left gives its node IDs to the next one", () => {
    const { canvasIn, guestFor, start, emitted } = twoCanvases();
    const shop = guestFor(canvasIn(7, 0));
    const cart = guestFor(canvasIn(20, 400));
    const stop = start();
    shop.guest.push(snapshot([text(2, "One")]));
    cart.guest.push(snapshot([text(2, "Two")]));
    const shopContainer = mutationOf(emitted[0]).adds[0]?.node.id;

    shop.guest.leave();
    expect(mutationOf(emitted.at(-1)).removes).toEqual([
      { parentId: 7, id: shopContainer },
    ]);
    expect(cart.guest.isJoined).toBe(true);
    cart.guest.push(change({ texts: [{ id: 2, value: "Still here" }] }));
    expect(JSON.stringify(emitted.at(-1))).toContain("Still here");

    // A canvas that comes later takes the range that is free again, and never the one still held.
    const later = guestFor(canvasIn(30, 800));
    later.guest.push(snapshot([text(2, "Later")]));
    const added = mutationOf(emitted.at(-1));
    expect(added.adds[0]?.parentId).toBe(30);
    expect(added.adds[0]?.node.id).toBe(shopContainer);
    later.guest.leave();
    cart.guest.leave();
    stop();
  });
});

// ------------------------------------------------- the guest of the calls -----

describe("a guest with no canvas", () => {
  beforeEach(() => {
    delete (globalThis as Record<symbol, unknown>)[
      Symbol.for("rrmobile.compose")
    ];
  });

  /** rrweb with the plugin, and the guest the SDK makes for its calls. */
  function calls() {
    const emitted: RecordedEvent[] = [];
    const errors: string[] = [];
    const joins: boolean[] = [];
    let clock = 9000;
    const plugin = composePlugin();
    const start = () =>
      plugin.observer(
        (payload) =>
          emitted.push(
            plugin.eventProcessor({
              type: 6,
              data: { plugin: plugin.name, payload },
              timestamp: clock++,
            }),
          ),
        globalThis,
        {},
      );
    const guest = composeGuest({
      onJoined: (joined) => joins.push(joined),
      onError: (error) => errors.push(error.message),
    });
    return { emitted, errors, joins, start, guest };
  }

  it("adds a plugin event under the plugin’s own name, a custom event and an annotation as rrweb has them", () => {
    const { guest, start, emitted, errors, joins } = calls();
    // Nothing runs yet: what is pushed goes nowhere.
    guest.push({
      type: 6,
      data: { plugin: "shop/cart@1", payload: { items: 1 } },
      timestamp: 1,
    });
    expect(emitted).toEqual([]);
    expect(joins).toEqual([]);

    const stop = start();
    expect(joins).toEqual([true]);
    guest.push({
      type: 6,
      data: { plugin: "shop/cart@1", payload: { items: 2 } },
      timestamp: 2,
    });
    guest.push({
      type: 5,
      data: { tag: "checkout", payload: { step: 1 } },
      timestamp: 3,
    });
    guest.push({
      type: 8,
      data: { type: "timelineMarker", text: "Paid" },
      timestamp: 4,
    });
    expect(emitted).toEqual([
      {
        type: 6,
        data: { plugin: "shop/cart@1", payload: { items: 2 } },
        timestamp: 9000,
      },
      {
        type: 5,
        data: { tag: "checkout", payload: { step: 1 } },
        timestamp: 9001,
      },
      {
        type: 8,
        data: { type: "timelineMarker", text: "Paid" },
        timestamp: 9002,
      },
    ]);
    expect(errors).toEqual([]);

    stop();
    expect(joins).toEqual([true, false]);
    guest.leave();
  });

  it("names a screen, again after rrweb starts anew, and takes nothing that names a node", () => {
    const { guest, start, emitted, errors } = calls();
    let stop = start();
    guest.push(meta("shop/cart"));
    guest.push(meta("shop/cart"));
    guest.push(meta(""));
    expect(emitted).toHaveLength(1);
    expect(emitted[0]?.type).toBe(4);
    expect(Object.keys(emitted[0]?.data as object).sort()).toEqual([
      "height",
      "href",
      "width",
    ]);

    // A canvas's events are its own guest's.
    guest.push(snapshot([text(2, "Not here")]));
    guest.push(change({ texts: [{ id: 2, value: "Nor here" }] }));
    expect(emitted).toHaveLength(1);

    stop();
    stop = start();
    guest.push(meta("shop/cart"));
    expect(emitted).toHaveLength(2);
    expect((emitted[1]?.data as { href: string }).href).toBe("shop/cart");
    expect(errors).toEqual([]);
    guest.leave();
    guest.push(meta("shop/paid"));
    expect(emitted).toHaveLength(2);
    stop();
  });

  it("holds no node IDs: the first canvas still has the first range", () => {
    const { canvasIn, guestFor, start, emitted } = twoCanvases();
    const forCalls = composeGuest({});
    const shop = guestFor(canvasIn(7, 0));
    const stop = start();
    shop.guest.push(snapshot([text(2, "One")]));
    const container = mutationOf(emitted[0]).adds[0]?.node.id as number;
    expect(container).toBeGreaterThanOrEqual(GUEST_ID_BASE);
    expect(container).toBeLessThan(2 * GUEST_ID_BASE);
    shop.guest.leave();
    forCalls.leave();
    stop();
  });
});

// ------------------------------------------- the toolkit's own elements -----

/** As much of a page as the plugin's shield reads: elements, one shadow root, and observers a test fires by hand. */
function composePage() {
  type Fake = {
    nodeType: number;
    tagName: string;
    id: string;
    children: Fake[];
    parentNode: Fake | null;
    shadowRoot: Fake | null;
    host?: Fake;
    textContent: string;
    classList: {
      names: Set<string>;
      contains(name: string): boolean;
      add(name: string): void;
    };
    contains(other: Fake): boolean;
    querySelector(selector: string): Fake | null;
    querySelectorAll(selector: string): Fake[];
  };
  const inside = (node: Fake): Fake[] =>
    node.children.flatMap((child) => [child, ...inside(child)]);
  const matches = (node: Fake, selector: string) =>
    selector === "*" ||
    (selector.startsWith("#")
      ? node.id === selector.slice(1)
      : node.tagName.toLowerCase() === selector);
  const node = (
    nodeType: number,
    tagName: string,
    children: Fake[] = [],
    id = "",
  ): Fake => {
    const names = new Set<string>();
    const made: Fake = {
      nodeType,
      tagName,
      id,
      children,
      parentNode: null,
      shadowRoot: null,
      textContent: "",
      classList: {
        names,
        contains: (name) => names.has(name),
        add: (name) => void names.add(name),
      },
      contains: (other) => other === made || inside(made).includes(other),
      querySelector: (selector) =>
        inside(made).find((each) => matches(each, selector)) ?? null,
      querySelectorAll: (selector) =>
        inside(made).filter((each) => matches(each, selector)),
    };
    for (const child of children) child.parentNode = made;
    return made;
  };
  const element = (tagName: string, children: Fake[] = [], id = "") =>
    node(1, tagName.toUpperCase(), children, id);

  // As Compose Multiplatform 1.13 builds it: a style sheet, the canvas with the tree for screen readers, and the field that takes typed text.
  const style = element("style");
  style.textContent = ".compose-backing-field { opacity: 0 }";
  const canvas = element("canvas");
  const screenReaderTree = element(
    "div",
    [element("div", [], "SHP-01")],
    "cmp_a11y_root",
  );
  const holder = element("div", [canvas, screenReaderTree]);
  const field = element("textarea");
  const root = node(11, "", [style, holder, field]);
  const host = element("div");
  host.shadowRoot = root;
  root.host = host;
  const document = node(9, "", [
    element("body", [element("compose-component", [host])]),
  ]);

  const observers: Array<(records: Array<{ addedNodes: Fake[] }>) => void> = [];
  class Observer {
    constructor(callback: (records: Array<{ addedNodes: Fake[] }>) => void) {
      observers.push(callback);
    }
    observe() {}
    disconnect() {}
  }
  const fire = () => observers.forEach((observer) => observer([]));
  return {
    document,
    Observer,
    fire,
    root,
    style,
    canvas,
    holder,
    screenReaderTree,
    field,
    element,
  };
}

describe("the toolkit’s own elements beside the canvas", () => {
  const page = globalThis as Record<string, unknown>;
  const blocked = (
    element: { classList: { contains(name: string): boolean } },
    blockClass: string,
  ) =>
    element.classList.contains(blockClass) &&
    element.classList.contains(GUEST_HIDDEN_CLASS);

  it("are blocked for rrweb as soon as the plugin is made, and stay blocked", () => {
    const made = composePage();
    page.document = made.document;
    page.MutationObserver = made.Observer;
    try {
      composePlugin({ blockClass: "private-one" });
      // The tree that holds every text of the screen, and the field that holds what a user types.
      expect(blocked(made.screenReaderTree, "private-one")).toBe(true);
      expect(blocked(made.field, "private-one")).toBe(true);
      // The canvas, what holds it and the style sheet are left as they are.
      expect(made.canvas.classList.names.size).toBe(0);
      expect(made.holder.classList.names.size).toBe(0);
      expect(made.style.classList.names.size).toBe(0);

      // Compose adds an element, and writes the classes of another again.
      const later = made.element("input");
      later.parentNode = made.root;
      made.root.children.push(later);
      made.screenReaderTree.classList.names.clear();
      made.fire();
      expect(blocked(later, "private-one")).toBe(true);
      expect(blocked(made.screenReaderTree, "private-one")).toBe(true);
    } finally {
      delete page.document;
      delete page.MutationObserver;
    }
  });

  it("are blocked under rrweb’s own class name when only Kotlin attaches", () => {
    const made = composePage();
    page.document = made.document;
    page.MutationObserver = made.Observer;
    try {
      composeGuest({ requestSnapshot: () => {} }).leave();
      expect(blocked(made.screenReaderTree, "rr-block")).toBe(true);
      expect(blocked(made.field, "rr-block")).toBe(true);
    } finally {
      delete page.document;
      delete page.MutationObserver;
    }
  });

  it("are blocked beside a second canvas as soon as its guest names it, under rrweb’s class and the page’s own", () => {
    const first = composePage();
    const second = composePage();
    page.document = first.document;
    page.MutationObserver = first.Observer;
    delete (globalThis as Record<symbol, unknown>)[
      Symbol.for("rrmobile.compose")
    ];
    try {
      const plugin = composePlugin({ blockClass: "private-two" });
      expect(blocked(first.screenReaderTree, "private-two")).toBe(true);
      // Compose made a second canvas in an element the page already had: no observer of the page was told.
      expect(second.screenReaderTree.classList.names.size).toBe(0);
      expect(second.field.classList.names.size).toBe(0);

      const guest = composeGuest({
        requestSnapshot: () => {},
        canvas: () => second.canvas,
      });
      expect(blocked(second.screenReaderTree, "rr-block")).toBe(true);
      expect(blocked(second.field, "rr-block")).toBe(true);
      expect(second.canvas.classList.names.size).toBe(0);
      expect(second.style.classList.names.size).toBe(0);

      // rrweb starts with the page's own class for a blocked element, which its plugin knows.
      const stop = plugin.observer(() => {}, globalThis, {});
      expect(blocked(second.screenReaderTree, "private-two")).toBe(true);
      expect(blocked(second.field, "private-two")).toBe(true);
      guest.leave();
      stop();
    } finally {
      delete page.document;
      delete page.MutationObserver;
    }
  });

  it("take no room in a replay: the guest’s style sheet hides the boxes rrweb records for them", () => {
    const converter = new GuestConverter();
    converter.convert(meta());
    const [added] = converter.convert(snapshot([text(2, "Hello")]), {
      parentId: 5,
      nextId: null,
      left: 0,
      top: 0,
      width: 400,
      height: 800,
    });
    const sheet = mutationOf(added)
      .adds.map((add) => add.node)
      .find(
        (node) => node.type === 3 && node.textContent.includes(".rrm-root"),
      );
    expect(sheet?.type === 3 && sheet.textContent).toContain(
      `.${GUEST_HIDDEN_CLASS} { display: none !important; }`,
    );
  });
});
