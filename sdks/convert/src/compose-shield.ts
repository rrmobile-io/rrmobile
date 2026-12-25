// Keeps the HTML that Compose writes beside its canvas out of rrweb's recording.

import { composeRootsIn, ELEMENT, page, SHADOW_ROOT } from "./compose-page.ts";
import type { PageElement, PageRoot } from "./compose-page.ts";
import { GUEST_HIDDEN_CLASS } from "./guest.ts";

/** rrweb's own default for `blockClass`. */
export const DEFAULT_BLOCK_CLASS = "rr-block";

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
export function shieldCompose(blockClass: string): Shield {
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
