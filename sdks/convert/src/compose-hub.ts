// Where the Compose plugin and its guests meet, and what a guest puts into
// rrweb's stream through it.

import { page } from "./compose-page.ts";
import { GUEST_ID_BASE } from "./guest.ts";
import { EventType } from "./types.ts";
import type { RecordedEvent, WireframeEvent } from "./types.ts";

/** What a plugin in a running rrweb offers a guest. */
export interface Link {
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
export interface Hub {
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
export function hub(): Hub | null {
  const existing = page[HUB_KEY] as Hub | undefined;
  if (existing) return existing.version === HUB_VERSION ? existing : null;
  const made: Hub = { version: HUB_VERSION, link: null, listeners: [] };
  page[HUB_KEY] = made;
  return made;
}

export const tell = (target: Hub, what: "link" | "snapshot") =>
  target.listeners.slice().forEach((listener) => listener(what));

/**
 * The converter numbers the nodes of one guest below GUEST_ID_BASE, so each
 * guest has that many IDs of its own: the first from GUEST_ID_BASE on, the
 * second from twice that on. JavaScript counts whole numbers up to 2^53.
 */
const MAX_GUESTS = Math.floor(Number.MAX_SAFE_INTEGER / GUEST_ID_BASE) - 1;

/** The lowest range of node IDs that no guest of the page holds, or -1 when all are held. */
export function takeRange(target: Hub): number {
  const ranges = (target.ranges ??= []);
  let index = ranges.indexOf(false);
  if (index === -1) index = ranges.length;
  if (index >= MAX_GUESTS) return -1;
  ranges[index] = true;
  return index;
}

export const later = (task: () => void) => {
  if (typeof page.queueMicrotask === "function") page.queueMicrotask(task);
  else void Promise.resolve().then(task);
};

/** After this many failures in a row a guest leaves. */
export const MAX_FAILURES = 5;

/** Puts one event into rrweb's stream, or throws when this rrweb does not take it from a plugin. */
export function put(link: Link, event: RecordedEvent): void {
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
export function screenOf(event: WireframeEvent): string | null {
  const name = (event.data as { href?: unknown } | null)?.href;
  return typeof name === "string" && name ? name : null;
}

export const screenEvent = (
  name: string,
  timestamp: number,
): RecordedEvent => ({
  type: EventType.Meta,
  data: {
    href: name,
    width: page.innerWidth ?? 0,
    height: page.innerHeight ?? 0,
  },
  timestamp,
});
