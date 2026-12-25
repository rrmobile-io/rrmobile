// What the Compose plugin and its guest use of the page they run in.
//
// The page (`document`, `MutationObserver`) is used only inside functions, so
// the package still loads in Node.

// Only what is used of the page is typed: the package has no DOM types.

export interface PageNode {
  nodeType: number;
  parentNode: PageNode | null;
  nextSibling: PageNode | null;
  isConnected: boolean;
  /** Of a shadow root: the element it belongs to. */
  host?: PageElement;
}

export interface PageElement extends PageNode {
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

export interface PageRoot extends PageNode {
  children: ArrayLike<PageElement>;
  querySelector(selector: string): PageElement | null;
  querySelectorAll(selector: string): ArrayLike<PageElement>;
}

export interface PageObserver {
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

export const page = globalThis as unknown as Page & Record<symbol, unknown>;
export const ELEMENT = 1;
export const SHADOW_ROOT = 11;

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
export function composeRootsIn(node: PageNode | undefined): PageRoot[] {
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
