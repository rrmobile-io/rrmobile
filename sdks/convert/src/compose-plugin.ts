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
// compose-guest.ts has the guest of a canvas, compose-calls.ts the one that
// stands for no canvas, and compose-hub.ts where they meet the plugin.

import { hub, later, tell } from "./compose-hub.ts";
import type { Link } from "./compose-hub.ts";
import { DEFAULT_BLOCK_CLASS, shieldCompose } from "./compose-shield.ts";
import { EventType } from "./types.ts";
import type { RecordedEvent } from "./types.ts";

/** The plugin's name in rrweb. No event with it reaches `emit`. */
export const COMPOSE_PLUGIN_NAME = "rrmobile/compose@1";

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
