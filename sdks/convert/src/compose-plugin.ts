// The record plugin of rrweb's that lets a Compose Multiplatform canvas join
// rrweb's recording of its page, and the guest's side of it
// (specs/format/rrweb-mapping.md#a-guest-in-another-page).
//
// rrweb sees the canvas as one empty element. The Kotlin Multiplatform SDK
// reads what Compose draws on it into wireframes, and hands them to a guest
// made here. The guest converts them and hands the rrweb events to the plugin,
// which puts them into rrweb's stream:
//
// - rrweb gives a plugin a callback, and wraps what the callback is given as a
//   plugin event with rrweb's own clock;
// - the same plugin's `eventProcessor` sees that plugin event before `emit`
//   does, and answers with the event it carries.
//
// The plugin and the guest find each other in the page, and not through an
// import: a page may start rrweb in a bundle of its own, with a copy of this
// package of its own, long before the app's Kotlin code has loaded.
//
// A page may hold more than one Compose canvas. Each has a guest of its own,
// with a range of node IDs to itself, and they share the one plugin. One more
// guest stands for no canvas: it takes what the app's calls add, and what the
// SDK's own record plugins report.
//
// This file uses the page (`document`, `MutationObserver`) only inside its
// functions, so the package still loads in Node.

import { GUEST_HIDDEN_CLASS, GUEST_ID_BASE, GuestConverter } from "./guest.ts";
import type { GuestPlace } from "./guest.ts";
import { EventType } from "./types.ts";
import type { RecordedEvent, WireframeEvent } from "./types.ts";

/** The plugin's name in rrweb. No event with it reaches `emit`. */
export const COMPOSE_PLUGIN_NAME = "rrmobile/compose@1";

/** rrweb's own default for `blockClass`. */
const DEFAULT_BLOCK_CLASS = "rr-block";

// ------------------------------------------------------------ the page -----
// Only what is used of the page is typed: the package has no DOM types.

interface PageNode {
  nodeType: number;
  parentNode: PageNode | null;
  nextSibling: PageNode | null;
  isConnected: boolean;
  /** Of a shadow root: the element it belongs to. */
  host?: PageElement;
}

interface PageElement extends PageNode {
  tagName: string;
  textContent: string | null;
  shadowRoot: PageRoot | null;
  children: ArrayLike<PageElement>;
  classList: { add(name: string): void; contains(name: string): boolean };
  contains(node: PageNode): boolean;
  querySelector(selector: string): PageElement | null;
  querySelectorAll(selector: string): ArrayLike<PageElement>;
  offsetLeft: number;
  offsetTop: number;
  offsetWidth: number;
  offsetHeight: number;
}

interface PageRoot extends PageNode {
  children: ArrayLike<PageElement>;
  querySelector(selector: string): PageElement | null;
  querySelectorAll(selector: string): ArrayLike<PageElement>;
}

interface PageObserver {
  observe(node: PageNode, options: Record<string, unknown>): void;
  disconnect(): void;
}

interface Page {
  document?: PageRoot;
  MutationObserver?: new (
    callback: (records: Array<{ addedNodes: ArrayLike<PageNode> }>) => void,
  ) => PageObserver;
  ResizeObserver?: new (callback: () => void) => PageObserver;
  innerWidth?: number;
  innerHeight?: number;
  console?: { warn(...args: unknown[]): void };
  // Timers are the same in a browser and in Node, and in neither's types here.
  setTimeout(task: () => void, ms: number): unknown;
  clearTimeout(timer: unknown): void;
  queueMicrotask?: (task: () => void) => void;
}

const page = globalThis as unknown as Page & Record<symbol, unknown>;
const ELEMENT = 1;
const SHADOW_ROOT = 11;

// ------------------------------------------------ Compose's own elements ---

/**
 * Whether a shadow root is the one Compose Multiplatform makes for its
 * canvas. Compose 1.13 puts the canvas there with two things of its own: a
 * copy of the screen's texts for screen readers, in an element with the ID
 * `cmp_a11y_root`, and a style sheet for the hidden field that takes what is
 * typed, with the class `compose-backing-field`.
 */
function isComposeRoot(root: PageRoot): boolean {
  if (!root.querySelector("canvas")) return false;
  if (root.querySelector("#cmp_a11y_root")) return true;
  return Array.from(root.querySelectorAll("style")).some((style) =>
    (style.textContent ?? "").includes("compose-backing-field"),
  );
}

/** The shadow roots of Compose canvases in a part of the page. */
function composeRootsIn(node: PageNode | undefined): PageRoot[] {
  const out: PageRoot[] = [];
  if (!node) return out;
  const look = (element: PageElement) => {
    const root = element.shadowRoot;
    if (!root) return;
    if (isComposeRoot(root)) out.push(root);
    // A canvas may sit in a shadow root inside another one.
    Array.from(root.querySelectorAll("*")).forEach(look);
  };
  if (node.nodeType === ELEMENT) look(node as PageElement);
  const all = (node as Partial<PageRoot>).querySelectorAll;
  if (typeof all === "function") Array.from(all.call(node, "*")).forEach(look);
  return out;
}

/**
 * Keeps Compose's own elements out of rrweb's recording.
 *
 * Next to its canvas Compose keeps every text of the screen as invisible
 * HTML, for screen readers, and a hidden field that holds what a user types.
 * rrweb would record both as they are, also where the app masks them: the
 * markers and the masking options of the SDK hold for what the reader reads,
 * and not for this HTML. So every element in the canvas's shadow root that is
 * not the canvas, does not hold it and is not a style sheet gets rrweb's class
 * for a blocked element. rrweb then records its size and nothing inside it,
 * and no input in it. What the screen shows comes from the reader alone.
 *
 * It starts when the plugin is made, which is before rrweb takes its first
 * full snapshot, and it watches the page for a canvas that comes later. It
 * also starts when Kotlin attaches, with rrweb's own name for the class, for
 * a page whose rrweb has no plugin: nothing can be added to that recording,
 * and Compose's own HTML still stays out of it from then on.
 *
 * A page may hold more than one Compose canvas. Each one a guest names is
 * covered as soon as the guest knows it, whatever else the page holds.
 */
function shieldCompose(blockClass: string): Shield {
  // One for the page and each class: a plugin is made anew each time a recording starts.
  const known = shields.get(blockClass);
  if (known) {
    known.scan();
    return known;
  }
  const made = makeShield(blockClass);
  // Where there is no page yet, nothing is kept: the next call looks again.
  if (!made) return { scan: () => {}, cover: () => {} };
  shields.set(blockClass, made);
  return made;
}

interface Shield {
  /** Looks for a Compose canvas in the page, while none is known. */
  scan(): void;
  /**
   * Covers the shadow root of a canvas that the SDK names as Compose's. The
   * SDK has the canvas from Compose itself, so the root is not looked at
   * first: one whose tree for screen readers is turned off is covered too.
   */
  cover(canvas: unknown): void;
}

const shields = new Map<string, Shield>();

function makeShield(blockClass: string): Shield | null {
  const Observer = page.MutationObserver;
  const document = page.document;
  if (!Observer || !document) return null;

  const guarded = new Set<PageRoot>();
  // Compose may write an element's classes again; the class is put back.
  const classes = new Observer(() => guarded.forEach(guard));
  const levels = new Observer(() => guarded.forEach(guard));

  const mark = (element: PageElement, canvas: PageElement) => {
    if (element === canvas || element.contains(canvas)) return;
    if (element.tagName === "STYLE" || element.tagName === "LINK") return;
    if (
      element.classList.contains(blockClass) &&
      element.classList.contains(GUEST_HIDDEN_CLASS)
    )
      return;
    element.classList.add(blockClass);
    element.classList.add(GUEST_HIDDEN_CLASS);
    classes.observe(element, { attributes: true, attributeFilter: ["class"] });
  };

  function guard(root: PageRoot): void {
    const canvas = root.querySelector("canvas");
    if (!canvas) return;
    for (let level = canvas.parentNode; level; level = level.parentNode) {
      Array.from((level as PageRoot).children).forEach((child) =>
        mark(child, canvas),
      );
      // A new child of this level, such as the field that appears when a text field takes the focus.
      levels.observe(level, { childList: true });
      if (level === root) break;
    }
  }

  const add = (root: PageRoot) => {
    guarded.add(root);
    guard(root);
  };
  // The whole page is walked only until a canvas is known: one that comes later is seen by the observer below,
  // or named by its guest.
  const scan = () => {
    if (!guarded.size) composeRootsIn(document).forEach(add);
  };
  const cover = (canvas: unknown) => {
    const element = canvas as Partial<PageElement> | null | undefined;
    if (
      !element ||
      element.nodeType !== ELEMENT ||
      element.tagName !== "CANVAS"
    )
      return;
    let level = element.parentNode ?? null;
    while (level && level.nodeType !== SHADOW_ROOT) level = level.parentNode;
    if (level && !guarded.has(level as PageRoot)) add(level as PageRoot);
  };

  // rrweb's own observer is made after this one, so this one is told first.
  new Observer((records) => {
    for (const record of records)
      Array.from(record.addedNodes).forEach((node) =>
        composeRootsIn(node).forEach(add),
      );
  }).observe(document, { childList: true, subtree: true });
  scan();
  return { scan, cover };
}

// ------------------------------------------------------------- the hub -----

/** What a plugin in a running rrweb offers a guest. */
interface Link {
  /** Puts one event into rrweb's stream. False when rrweb did not take it. */
  emit(event: { type: number; data: unknown }): boolean;
  /** rrweb's ID of a node of the page, or -1 when rrweb has not recorded it. */
  idOf(node: unknown): number;
}

/**
 * Where a plugin and a guest meet. It is kept on the page, under a symbol
 * every copy of this package finds, and its shape is a contract between
 * versions of the package: change `version` when it changes.
 */
interface Hub {
  version: number;
  link: Link | null;
  /** Told `link` when a plugin starts or stops, and `snapshot` after each full snapshot of rrweb's. */
  listeners: Array<(what: "link" | "snapshot") => void>;
  /**
   * Which ranges of node IDs the guests of the page hold, by their number: two
   * canvases are two guests, and no two may give a node the same ID. It is
   * made by the first guest that needs one, so a hub that a plugin made alone
   * has none.
   */
  ranges?: boolean[];
}

const HUB_KEY = Symbol.for("rrmobile.compose");
const HUB_VERSION = 1;

/** The page's hub, or null when another version of this package made one this version cannot use. */
function hub(): Hub | null {
  const existing = page[HUB_KEY] as Hub | undefined;
  if (existing) return existing.version === HUB_VERSION ? existing : null;
  const made: Hub = { version: HUB_VERSION, link: null, listeners: [] };
  page[HUB_KEY] = made;
  return made;
}

const tell = (target: Hub, what: "link" | "snapshot") =>
  target.listeners.slice().forEach((listener) => listener(what));

/**
 * The converter numbers the nodes of one guest below GUEST_ID_BASE, so each
 * guest has that many IDs of its own: the first from GUEST_ID_BASE on, the
 * second from twice that on. JavaScript counts whole numbers up to 2^53.
 */
const MAX_GUESTS = Math.floor(Number.MAX_SAFE_INTEGER / GUEST_ID_BASE) - 1;

/** The lowest range of node IDs that no guest of the page holds, or -1 when all are held. */
function takeRange(target: Hub): number {
  const ranges = (target.ranges ??= []);
  let index = ranges.indexOf(false);
  if (index === -1) index = ranges.length;
  if (index >= MAX_GUESTS) return -1;
  ranges[index] = true;
  return index;
}

const later = (task: () => void) => {
  if (typeof page.queueMicrotask === "function") page.queueMicrotask(task);
  else void Promise.resolve().then(task);
};

// ---------------------------------------------------------- the plugin -----

export interface ComposePluginOptions {
  /**
   * rrweb's `blockClass`, when the page gives rrweb another one than
   * `rr-block`. A name, and not a pattern: the plugin puts it on Compose's own
   * elements beside the canvas, so that rrweb keeps what they hold out of the
   * recording.
   */
  blockClass?: string;
}

/* eslint-disable @typescript-eslint/no-explicit-any -- rrweb's own types, which differ by version */

/**
 * An rrweb record plugin. Its members are typed loosely, so that it fits
 * rrweb's `RecordPlugin` of each version without this package importing rrweb.
 */
export interface ComposePlugin {
  name: string;
  options: ComposePluginOptions;
  observer: (
    callback: (payload: unknown) => void,
    window: any,
    options: any,
  ) => () => void;
  eventProcessor: (event: any) => any;
  getMirror: (mirrors: any) => void;
}

/* eslint-enable @typescript-eslint/no-explicit-any */

/**
 * The record plugin that adds a Compose Multiplatform canvas to rrweb's
 * recording of the page. Give it to rrweb, or to rrweb's browser client, among
 * its `plugins`, and attach from Kotlin with `RRMobile.attach(options)`:
 *
 * ```js
 * record({ emit, plugins: [composePlugin()] })
 * ```
 *
 * Until Kotlin attaches, the canvas is the empty element rrweb records, and
 * the plugin adds no event.
 */
export function composePlugin(
  options: ComposePluginOptions = {},
): ComposePlugin {
  const shared = hub();
  const shield = shieldCompose(options.blockClass || DEFAULT_BLOCK_CLASS);
  let mirror: { getId(node: unknown): number } | null = null;
  let callback: ((payload: unknown) => void) | null = null;
  // Set by eventProcessor while rrweb handles an event of the guest's.
  let carried = false;

  const link: Link = {
    emit(event) {
      if (!callback) return false;
      carried = false;
      callback({ type: event.type, data: event.data });
      return carried;
    },
    idOf(node) {
      shield.scan();
      // A guest asks for its canvas by name: Compose's own elements beside it are covered under this rrweb's class.
      shield.cover(node);
      const id = mirror?.getId(node);
      return typeof id === "number" ? id : -1;
    },
  };

  return {
    name: COMPOSE_PLUGIN_NAME,
    options,
    getMirror(mirrors: { nodeMirror?: { getId(node: unknown): number } }) {
      mirror = mirrors?.nodeMirror ?? null;
    },
    observer(given, window) {
      // rrweb also calls this for each frame of the page it records. The canvas is in none of them.
      if (!shared || window !== globalThis) return () => {};
      callback = given;
      shared.link = link;
      tell(shared, "link");
      return () => {
        if (callback !== given) return;
        callback = null;
        if (shared.link !== link) return;
        shared.link = null;
        tell(shared, "link");
      };
    },
    eventProcessor(event: RecordedEvent) {
      if (!event || typeof event !== "object") return event;
      if (event.type === EventType.FullSnapshot && shared) {
        // rrweb's full snapshot has nothing of the guest's. It is told once rrweb has emitted this one.
        later(() => {
          if (shared.link === link) tell(shared, "snapshot");
        });
        return event;
      }
      const data = event.data as {
        plugin?: unknown;
        payload?: { type?: unknown; data?: unknown };
      } | null;
      if (
        event.type !== EventType.Plugin ||
        data?.plugin !== COMPOSE_PLUGIN_NAME
      )
        return event;
      const payload = data.payload;
      if (!payload || typeof payload.type !== "number") return event;
      carried = true;
      // A new object: rrweb goes on to count the event it made, which is a plugin event.
      return {
        type: payload.type,
        data: payload.data,
        timestamp: event.timestamp,
      };
    },
  };
}

// ----------------------------------------------------------- the guest -----

export interface ComposeGuestOptions {
  /**
   * Called when the guest needs the whole screen: a full snapshot in the
   * wireframe format, with its meta event first, given to `push` soon. It is
   * called again, less and less often, until the snapshot could be placed.
   *
   * Left out, the guest stands for no canvas. It takes what names no node,
   * which is a custom event, an annotation, a plugin event and the name of a
   * screen, and nothing else. The SDK makes one such guest for its calls,
   * beside one guest for each canvas.
   */
  requestSnapshot?: () => void;
  /**
   * Told when a running rrweb gets the plugin, and when it stops. While none
   * runs, what is pushed goes nowhere, so the screen need not be read.
   */
  onJoined?: (joined: boolean) => void;
  /** Told what failed. The guest goes on, and leaves after five failures in a row. */
  onError?: (error: Error) => void;
  /**
   * The canvas, when the caller knows it. Left out, the first Compose canvas
   * of the page is taken. A page with two canvases has two guests, and each
   * names its own: a guest has a range of node IDs to itself.
   */
  canvas?: () => unknown;
}

export interface ComposeGuest {
  /** One wireframe-format event of the canvas, in the order the SDK made them. */
  push(event: WireframeEvent): void;
  /** Whether a running rrweb has the plugin, so that what is pushed can enter its recording. */
  readonly isJoined: boolean;
  /** Leaves the recording: the canvas is the empty element again, and nothing more is added. */
  leave(): void;
}

const FIRST_RETRY_MS = 250;
const LAST_RETRY_MS = 5000;
const MAX_FAILURES = 5;

/** Puts one event into rrweb's stream, or throws when this rrweb does not take it from a plugin. */
function put(link: Link, event: RecordedEvent): void {
  if (link.emit(event)) return;
  // rrweb took the event and the plugin did not see it: this rrweb does not run a plugin's eventProcessor as 2.4 does.
  throw new Error(
    "This version of rrweb does not let the plugin put events into its stream. The canvas does not join.",
  );
}

/**
 * The app named a screen: rrweb's own meta event has the page's address, so
 * this one has the name. Null for a meta event that names none.
 */
function screenOf(event: WireframeEvent): string | null {
  const name = (event.data as { href?: unknown } | null)?.href;
  return typeof name === "string" && name ? name : null;
}

const screenEvent = (name: string, timestamp: number): RecordedEvent => ({
  type: EventType.Meta,
  data: {
    href: name,
    width: page.innerWidth ?? 0,
    height: page.innerHeight ?? 0,
  },
  timestamp,
});

/**
 * The guest that stands for no canvas: what the SDK's calls add to the
 * recording, whichever canvas the app shows. It converts nothing and holds no
 * node ID.
 */
function guestOfCalls(
  shared: Hub,
  options: ComposeGuestOptions,
  report: (error: unknown) => void,
): ComposeGuest {
  let gone = false;
  let failures = 0;
  let screen: string | null = null;

  const joined = (now: boolean) => {
    try {
      options.onJoined?.(now);
    } catch (error) {
      report(error);
    }
  };
  const onHub = (what: "link" | "snapshot") => {
    if (gone || what !== "link") return;
    // A new start of rrweb is told the screen's name again.
    screen = null;
    joined(shared.link !== null);
  };
  const leave = () => {
    if (gone) return;
    gone = true;
    const index = shared.listeners.indexOf(onHub);
    if (index !== -1) shared.listeners.splice(index, 1);
  };
  shared.listeners.push(onHub);
  if (shared.link) joined(true);

  return {
    get isJoined() {
      return !gone && shared.link !== null;
    },
    push(event) {
      const link = shared.link;
      if (gone || !link || !event || typeof event !== "object") return;
      try {
        switch (event.type) {
          case EventType.Meta: {
            const name = screenOf(event);
            if (name === null || name === screen) break;
            screen = name;
            put(link, screenEvent(name, event.timestamp));
            break;
          }
          case EventType.Custom:
          case EventType.Plugin:
          case EventType.Annotation:
            put(link, {
              type: event.type,
              data: event.data,
              timestamp: event.timestamp,
            });
            break;
          default:
          // What names a node belongs to a canvas, and has no place here.
        }
        failures = 0;
      } catch (error) {
        failures += 1;
        report(error);
        if (failures >= MAX_FAILURES) leave();
      }
    },
    leave,
  };
}

/**
 * The guest's side, for the Kotlin Multiplatform SDK, and not for an app.
 * It may be made before rrweb starts, and joins again each time rrweb does.
 * One guest stands for one canvas.
 */
export function composeGuest(options: ComposeGuestOptions): ComposeGuest {
  const shared = hub();
  const report = (error: unknown) =>
    options.onError?.(
      error instanceof Error ? error : new Error(String(error)),
    );
  if (!shared) {
    report(
      new Error(
        "The page holds a plugin of another version of @rrmobile/convert. The canvas does not join.",
      ),
    );
    return { push: () => {}, isJoined: false, leave: () => {} };
  }

  const shield = shieldCompose(DEFAULT_BLOCK_CLASS);
  const requestSnapshot = options.requestSnapshot;
  if (typeof requestSnapshot !== "function")
    return guestOfCalls(shared, options, report);

  const range = takeRange(shared);
  if (range === -1) {
    report(
      new Error(
        "The page holds more Compose canvases than their node IDs can be told apart. This one does not join.",
      ),
    );
    return { push: () => {}, isJoined: false, leave: () => {} };
  }
  const converter = new GuestConverter({
    idBase: (range + 1) * GUEST_ID_BASE,
    onWarning: (message) => page.console?.warn(`rrmobile: ${message}`),
  });
  let gone = false;
  let wanted = false;
  let delay = FIRST_RETRY_MS;
  let timer: unknown;
  let failures = 0;
  let screen: string | null = null;
  let canvas: PageElement | null = null;
  let parent: PageNode | null = null;
  let parentId = -1;
  let boxChanged = true;
  let sizes: PageObserver | null = null;

  const findCanvas = (): PageElement | null => {
    const given = options.canvas?.() as PageElement | null | undefined;
    if (given) return given;
    if (canvas?.isConnected) return canvas;
    return composeRootsIn(page.document)[0]?.querySelector("canvas") ?? null;
  };

  /**
   * Keeps Compose's own elements beside a canvas the caller names out of the
   * recording: under rrweb's own class, and under the class of the rrweb that
   * runs, which its plugin knows. A second canvas of a page is found this way.
   */
  const cover = () => {
    const given = options.canvas?.();
    if (!given) return;
    shield.cover(given);
    shared.link?.idOf(given);
  };

  /** Where the canvas is in rrweb's recording of the page, or null while rrweb has not recorded it. */
  const place = (
    link: Link,
  ): (GuestPlace & { canvas: PageElement; parent: PageNode }) | null => {
    const found = findCanvas();
    const holder = found?.parentNode;
    if (!found || !holder || !found.isConnected) return null;
    const inShadowRoot = holder.nodeType === SHADOW_ROOT && !!holder.host;
    const id = link.idOf(inShadowRoot ? holder.host : holder);
    // rrweb gives no ID to what the page blocks, or to what it has not emitted yet.
    if (id <= 0 || link.idOf(found) <= 0) return null;
    let nextId: number | null = null;
    for (
      let sibling = found.nextSibling;
      sibling;
      sibling = sibling.nextSibling
    ) {
      const siblingId = link.idOf(sibling);
      if (siblingId > 0) {
        nextId = siblingId;
        break;
      }
    }
    return {
      canvas: found,
      parent: holder,
      parentId: id,
      nextId,
      inShadowRoot,
      left: found.offsetLeft,
      top: found.offsetTop,
      width: found.offsetWidth,
      height: found.offsetHeight,
    };
  };

  const watch = (element: PageElement) => {
    if (element === canvas) return;
    sizes?.disconnect();
    sizes = null;
    canvas = element;
    const Observer = page.ResizeObserver;
    if (!Observer) return;
    sizes = new Observer(() => {
      boxChanged = true;
    });
    sizes.observe(element, {});
  };

  const request = () => {
    page.clearTimeout(timer);
    if (gone || !shared.link) return;
    try {
      requestSnapshot();
    } catch (error) {
      report(error);
    }
    timer = page.setTimeout(() => {
      if (!wanted) return;
      delay = Math.min(delay * 2, LAST_RETRY_MS);
      request();
    }, delay);
  };
  const ask = () => {
    wanted = true;
    delay = FIRST_RETRY_MS;
    request();
  };

  const emit = put;

  const joined = (now: boolean) => {
    try {
      options.onJoined?.(now);
    } catch (error) {
      report(error);
    }
  };
  const onHub = (what: "link" | "snapshot") => {
    if (gone) return;
    cover();
    if (what === "link") joined(shared.link !== null);
    if (!shared.link) {
      page.clearTimeout(timer);
      return;
    }
    if (what === "link") screen = null;
    // rrweb's full snapshot has the page as it is, and nothing of the guest's.
    converter.left();
    ask();
  };
  shared.listeners.push(onHub);
  cover();
  if (shared.link) {
    joined(true);
    ask();
  }

  const leave = () => {
    if (gone) return;
    gone = true;
    page.clearTimeout(timer);
    sizes?.disconnect();
    const index = shared.listeners.indexOf(onHub);
    if (index !== -1) shared.listeners.splice(index, 1);
  };

  const handle = (link: Link, event: WireframeEvent) => {
    switch (event.type) {
      case EventType.Meta: {
        converter.convert(event);
        const name = screenOf(event);
        if (name === null || name === screen) return;
        screen = name;
        emit(link, screenEvent(name, event.timestamp));
        return;
      }
      case EventType.FullSnapshot: {
        cover();
        const at = place(link);
        if (!at) {
          if (!wanted) ask();
          return;
        }
        // The canvas is under another element than before: the old container goes with a remove of its own.
        if (converter.isPresent && at.parentId !== parentId)
          leaveOldParent(link, event.timestamp);
        for (const converted of converter.convert(event, at))
          emit(link, converted);
        watch(at.canvas);
        parent = at.parent;
        parentId = at.parentId;
        boxChanged = false;
        wanted = false;
        page.clearTimeout(timer);
        return;
      }
      case EventType.IncrementalSnapshot: {
        if (!converter.isPresent) {
          if (!wanted) ask();
          return;
        }
        const still =
          canvas?.isConnected &&
          canvas.parentNode === parent &&
          link.idOf(parentIdNode()) === parentId;
        if (!still) {
          // The page took the canvas out, or moved it. The whole canvas is handed over again where it is now.
          leaveOldParent(link, event.timestamp);
          ask();
          return;
        }
        if (boxChanged && canvas) {
          boxChanged = false;
          const moved = converter.move(
            {
              left: canvas.offsetLeft,
              top: canvas.offsetTop,
              width: canvas.offsetWidth,
              height: canvas.offsetHeight,
            },
            event.timestamp,
          );
          if (moved) emit(link, moved);
        }
        for (const converted of converter.convert(event)) emit(link, converted);
        return;
      }
      default:
        for (const converted of converter.convert(event)) emit(link, converted);
    }
  };

  /** The node whose rrweb ID the container was added under. */
  const parentIdNode = (): PageNode | null =>
    parent?.nodeType === SHADOW_ROOT && parent.host ? parent.host : parent;

  /** Takes the container out of its old parent, where rrweb still has that parent, and forgets it. */
  const leaveOldParent = (link: Link, timestamp: number) => {
    const removal =
      link.idOf(parentIdNode()) === parentId
        ? converter.remove(timestamp)
        : null;
    converter.left();
    if (removal) emit(link, removal);
  };

  return {
    get isJoined() {
      return !gone && shared.link !== null;
    },
    push(event) {
      const link = shared.link;
      if (gone || !link || !event || typeof event !== "object") return;
      try {
        handle(link, event);
        failures = 0;
      } catch (error) {
        failures += 1;
        report(error);
        if (failures >= MAX_FAILURES) leave();
        else ask();
      }
    },
    leave() {
      if (gone) return;
      const link = shared.link;
      // Whether nothing of this guest is left in a recording that runs.
      let cleared = !link || !converter.isPresent;
      try {
        const removal = link && converter.remove(Date.now());
        if (link && removal) cleared = link.emit(removal);
      } catch (error) {
        report(error);
      }
      leave();
      // The range goes to the next guest only then: a container that stayed would meet that guest's node IDs.
      if (cleared && shared.ranges) shared.ranges[range] = false;
    },
  };
}
