// The guest's side of the Compose plugin: one Compose canvas in rrweb's
// recording of its page. compose-plugin.ts says how the two work together.

import { guestOfCalls } from "./compose-calls.ts";
import {
  hub,
  MAX_FAILURES,
  put,
  screenEvent,
  screenOf,
  takeRange,
} from "./compose-hub.ts";
import type { Link } from "./compose-hub.ts";
import { composeRootsIn, page, SHADOW_ROOT } from "./compose-page.ts";
import type { PageElement, PageNode, PageObserver } from "./compose-page.ts";
import { DEFAULT_BLOCK_CLASS, shieldCompose } from "./compose-shield.ts";
import { GUEST_ID_BASE, GuestConverter } from "./guest.ts";
import type { GuestPlace } from "./guest.ts";
import { EventType } from "./types.ts";
import type { WireframeEvent } from "./types.ts";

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
