// Wireframe-format events in, rrweb events out (specs/format/rrweb-mapping.md).
//
// Most events pass through. The converter rebuilds the two that hold
// wireframes, a full snapshot and a UI change, and translates the wireframe
// IDs in the others. To do that it keeps a copy of the wireframe tree, so one
// converter reads one recording, in order, starting at a full snapshot.

import { canHaveChildren, isScrolling, render } from "./render.ts";
import type { InnerSpec, Rendered } from "./render.ts";
import { borderWidthOf, isNumber } from "./style.ts";
import { fontTable } from "./style.ts";
import type { FontTable } from "./style.ts";
import { styleSheetFor } from "./stylesheet.ts";
import { Page, WEB_PLUGIN } from "./web.ts";
import { EventType, IncrementalSource, MouseInteractions } from "./types.ts";
import type {
  ElementNode,
  RrwebAdd,
  RrwebEvent,
  RrwebMutationData,
  RrwebRemove,
  SerializedNode,
  Wireframe,
  WireframeEvent,
} from "./types.ts";

/** The wireframe format versions this converter reads. */
export const SUPPORTED_FORMAT_VERSIONS: readonly number[] = [1];

// rrweb IDs. The nodes of the page itself have fixed IDs, and a wireframe's
// element always gets the same ID, so a recording can be converted in pieces.
// Nodes inside an element that no wireframe stands for, such as a text node,
// are numbered from INNER_ID_BASE, starting again at every full snapshot.
const DOCUMENT_ID = 1;
const DOCTYPE_ID = 2;
const HTML_ID = 3;
const HEAD_ID = 4;
const STYLE_ID = 5;
const STYLE_TEXT_ID = 6;
const WIREFRAME_ID_BASE = 16;
// The nodes of recorded web pages (specs/format/rrweb-mapping.md#web-views).
// They are numbered from here on through the whole recording, so no two pages
// share an ID, also when a page is put back after a full snapshot of the app.
const PAGE_ID_BASE = 2 ** 40;
// Above every wireframe ID: a guest of a native SDK, such as a Flutter or a
// Compose screen, numbers its wireframes from 1,000,000,000 on
// (specs/format/rrweb-mapping.md#ids, rule 7).
const INNER_ID_BASE = 2 ** 41;

/** A tap: a finger that comes up this soon and this close to where it went down. */
const TAP_MAX_MS = 500;
/** rrweb's `PointerTypes.Mouse`. */
const POINTER_MOUSE = 0;
const TAP_MAX_DISTANCE = 10;

/** The rrweb ID of the element that stands for a wireframe. */
export const rrwebIdOf = (wireframeId: number): number =>
  WIREFRAME_ID_BASE + wireframeId;

/** Thrown when a recording cannot be converted at all, such as one in a format version the converter does not read. */
export class ConvertError extends Error {
  constructor(message: string) {
    super(message);
    this.name = "ConvertError";
  }
}

export interface ConvertOptions {
  /**
   * Called when an event refers to something the converter does not know,
   * such as a wireframe that was never added. The event is converted as far
   * as it can be, or left out.
   */
  onWarning?: (message: string, event: WireframeEvent) => void;
}

interface InnerNode {
  id: number;
  spec: InnerSpec;
  children: InnerNode[];
}

interface Entry {
  /** The wireframe's own properties, kept up to date. Its children are in `children`. */
  wireframe: Wireframe;
  parentId: number | null;
  children: number[];
  rendered: Rendered;
  inner: InnerNode[];
}

interface ScrollPosition {
  id: number;
  x: number;
  y: number;
}

const isId = (value: unknown): value is number =>
  Number.isInteger(value) && (value as number) >= 1;
const list = <T>(value: unknown): T[] =>
  Array.isArray(value) ? (value as T[]) : [];
const emptyMutation = (): RrwebMutationData => ({
  source: 0,
  removes: [],
  adds: [],
  texts: [],
  attributes: [],
});
const isEmptyMutation = (m: RrwebMutationData): boolean =>
  !m.removes.length &&
  !m.adds.length &&
  !m.texts.length &&
  !m.attributes.length;

function ownProperties(wireframe: Wireframe): Wireframe {
  // eslint-disable-next-line @typescript-eslint/no-unused-vars -- named only to leave it out of `own`
  const { children: _children, ...own } = wireframe;
  if (own.style && typeof own.style === "object") own.style = { ...own.style };
  return own as Wireframe;
}

function sameSpecs(a: InnerSpec[], b: InnerSpec[]): boolean {
  return JSON.stringify(a) === JSON.stringify(b);
}

function diffAttributes(
  before: Record<string, string | number | true>,
  after: Record<string, string | number | true>,
): Record<string, string | number | true | null> {
  const changed: Record<string, string | number | true | null> = {};
  for (const [key, value] of Object.entries(after)) {
    if (before[key] !== value) changed[key] = value;
  }
  for (const key of Object.keys(before)) {
    if (!(key in after)) changed[key] = null;
  }
  return changed;
}

function serializeInner(node: InnerNode): SerializedNode {
  if (node.spec.kind === "text")
    return { type: 3, id: node.id, textContent: node.spec.text };
  const element: ElementNode = {
    type: 2,
    id: node.id,
    tagName: node.spec.tagName,
    attributes: { ...node.spec.attributes },
    childNodes: node.children.map(serializeInner),
  };
  if (node.spec.svg) element.isSVG = true;
  return element;
}

/** rrweb adds each node by itself, parent first. */
function flatten(
  node: SerializedNode,
  parentId: number,
  nextId: number | null,
  adds: RrwebAdd[],
): void {
  if (node.type !== 2) {
    adds.push({ parentId, nextId, node });
    return;
  }
  adds.push({ parentId, nextId, node: { ...node, childNodes: [] } });
  for (const child of node.childNodes) flatten(child, node.id, null, adds);
}

function applyAttributes(wireframe: Wireframe, attributes: unknown): void {
  if (!attributes || typeof attributes !== "object") return;
  for (const [key, value] of Object.entries(
    attributes as Record<string, unknown>,
  )) {
    if (key === "id" || key === "type" || key === "children") continue;
    if (key === "style") {
      if (value === null) {
        delete wireframe.style;
      } else if (typeof value === "object") {
        const style = { ...(wireframe.style ?? {}) };
        for (const [name, styleValue] of Object.entries(
          value as Record<string, unknown>,
        )) {
          if (styleValue === null) delete style[name];
          else style[name] = styleValue;
        }
        wireframe.style = style;
      }
      continue;
    }
    if (value === null) delete wireframe[key];
    else wireframe[key] = value;
  }
}

export class Converter {
  private readonly entries = new Map<number, Entry>();
  private readonly onWarning: ConvertOptions["onWarning"];
  private rootId: number | null = null;
  private nextInnerId = INNER_ID_BASE;
  private touchStart: { x: number; y: number; timestamp: number } | null = null;
  private current: WireframeEvent | null = null;
  /** The font the device drew each font family with, from the latest meta event. */
  private fonts: FontTable = {};
  /** The page each `web` wireframe shows, by wireframe id, from the page's last full snapshot on. */
  private readonly pages = new Map<number, Page>();
  private readonly pageIds = {
    nextNode: PAGE_ID_BASE,
    nextStyle: 1,
    node: () => this.pageIds.nextNode++,
    style: () => this.pageIds.nextStyle++,
  };
  /** The `web` wireframes whose element the event being converted built. Their pages are put in after it. */
  private builtWeb: number[] = [];

  constructor(options: ConvertOptions = {}) {
    this.onWarning = options.onWarning;
  }

  /**
   * Converts one event. Events MUST be given in the order they were recorded.
   * The answer is usually one rrweb event; it is empty for an event the replay
   * cannot use, and longer when the converter adds one, such as the click
   * after a tap. The given event is not changed.
   */
  convert(event: WireframeEvent): RrwebEvent[] {
    if (!event || typeof event !== "object") return [];
    this.current = event;
    this.builtWeb = [];
    const out = this.convertOne(event);
    // A web view's element is new and its frame empty: its page goes back in.
    for (const id of this.builtWeb)
      out.push(...this.putPage(id, event.timestamp));
    return out;
  }

  private convertOne(event: WireframeEvent): RrwebEvent[] {
    switch (event.type) {
      case EventType.Meta:
        this.readMeta(event);
        return [event];
      case EventType.FullSnapshot:
        return this.fullSnapshot(event);
      case EventType.IncrementalSnapshot:
        return this.incremental(event);
      case EventType.Plugin:
        if ((event.data as { plugin?: unknown } | null)?.plugin === WEB_PLUGIN)
          return this.webPage(event);
        return [event];
      default:
        // Custom and annotation events, and anything a later format adds.
        return [event];
    }
  }

  /** Converts a list of events in order. */
  convertAll(events: Iterable<WireframeEvent>): RrwebEvent[] {
    const out: RrwebEvent[] = [];
    for (const event of events) out.push(...this.convert(event));
    return out;
  }

  // ---------------------------------------------------------------- meta ---

  /** Reads what a meta event says about the recording: its format version and the device's fonts. */
  private readMeta(event: WireframeEvent): void {
    const info = (
      event.data as { rrmobile?: { version?: unknown; fonts?: unknown } } | null
    )?.rrmobile;
    if (!info || typeof info !== "object") return;
    if (!SUPPORTED_FORMAT_VERSIONS.includes(info.version as number)) {
      throw new ConvertError(
        `This recording uses wireframe format version ${String(info.version)}. ` +
          `This converter reads version ${SUPPORTED_FORMAT_VERSIONS.join(", ")}.`,
      );
    }
    this.fonts = fontTable(info.fonts);
  }

  // ------------------------------------------------------- full snapshot ---

  private fullSnapshot(event: WireframeEvent): RrwebEvent[] {
    const root = (event.data as { node?: Wireframe } | null)?.node;
    if (!root || typeof root !== "object" || !isId(root.id)) {
      this.warn("A full snapshot has no root wireframe. It was left out.");
      return [];
    }
    this.entries.clear();
    this.nextInnerId = INNER_ID_BASE;
    this.rootId = root.id;
    const body = this.build(root, null, 0, null);
    const node: SerializedNode = {
      type: 0,
      id: DOCUMENT_ID,
      childNodes: [
        { type: 1, id: DOCTYPE_ID, name: "html", publicId: "", systemId: "" },
        {
          type: 2,
          id: HTML_ID,
          tagName: "html",
          attributes: {},
          childNodes: [
            {
              type: 2,
              id: HEAD_ID,
              tagName: "head",
              attributes: {},
              childNodes: [
                {
                  type: 2,
                  id: STYLE_ID,
                  tagName: "style",
                  attributes: {},
                  childNodes: [
                    {
                      type: 3,
                      id: STYLE_TEXT_ID,
                      textContent: styleSheetFor(this.fonts),
                      isStyle: true,
                    },
                  ],
                },
              ],
            },
            body,
          ],
        },
      ],
    };
    return [{ ...event, data: { node, initialOffset: { top: 0, left: 0 } } }];
  }

  /**
   * Remembers a wireframe and everything inside it, and builds its element.
   * `removes` is given while a UI change is converted: a wireframe that is
   * added while the converter still has it is removed from the page first.
   */
  private build(
    wireframe: Wireframe,
    parentId: number | null,
    parentBorderWidth: number,
    removes: RrwebRemove[] | null,
  ): ElementNode {
    const isRoot = parentId === null;
    const own = ownProperties(wireframe);
    const rendered = render(
      own,
      parentBorderWidth,
      isRoot,
      this.fonts,
      this.pageShown(own),
    );
    const inner = rendered.inner.map((spec) => this.innerNode(spec));
    const entry: Entry = {
      wireframe: own,
      parentId,
      children: [],
      rendered,
      inner,
    };
    this.entries.set(own.id, entry);
    if (own.type === "web" && !isRoot) this.builtWeb.push(own.id);

    const childNodes: SerializedNode[] = inner.map(serializeInner);
    const children = list<Wireframe>(wireframe.children);
    if (children.length && !canHaveChildren(own) && !isRoot) {
      this.warn(
        `Wireframe ${own.id} is a ${own.type} and has children. They were left out.`,
      );
    } else {
      const border = borderWidthOf(own);
      for (const child of children) {
        if (!child || typeof child !== "object" || !isId(child.id)) {
          this.warn(
            `Wireframe ${own.id} has a child without a valid id. It was left out.`,
          );
          continue;
        }
        const existing = this.entries.get(child.id);
        if (existing) {
          if (!removes || existing.parentId === null) {
            this.warn(
              `Wireframe id ${child.id} is used twice. The second one was left out.`,
            );
            continue;
          }
          removes.push({
            parentId: rrwebIdOf(existing.parentId),
            id: rrwebIdOf(child.id),
          });
          this.forget(child.id);
        }
        entry.children.push(child.id);
        childNodes.push(this.build(child, own.id, border, removes));
      }
    }
    return {
      type: 2,
      id: rrwebIdOf(own.id),
      tagName: rendered.tagName,
      attributes: { ...rendered.attributes },
      childNodes,
    };
  }

  private innerNode(spec: InnerSpec): InnerNode {
    const id = this.nextInnerId++;
    const children =
      spec.kind === "element"
        ? spec.children.map((child) => this.innerNode(child))
        : [];
    return { id, spec, children };
  }

  /** Forgets a wireframe and everything inside it. */
  private forget(id: number): void {
    const entry = this.entries.get(id);
    if (!entry) return;
    if (entry.parentId !== null) {
      const siblings = this.entries.get(entry.parentId)?.children;
      const index = siblings ? siblings.indexOf(id) : -1;
      if (siblings && index !== -1) siblings.splice(index, 1);
    }
    const drop = (wireframeId: number) => {
      const current = this.entries.get(wireframeId);
      if (!current) return;
      this.entries.delete(wireframeId);
      current.children.forEach(drop);
    };
    drop(id);
  }

  // --------------------------------------------------------- incremental ---

  private incremental(event: WireframeEvent): RrwebEvent[] {
    const source = (event.data as { source?: unknown } | null)?.source;
    switch (source) {
      case IncrementalSource.Mutation:
        return this.mutation(event);
      case IncrementalSource.MouseInteraction:
        return this.interaction(event);
      case IncrementalSource.TouchMove:
      case IncrementalSource.MouseMove:
        return this.touchMove(event);
      case IncrementalSource.Scroll:
        return this.scroll(event);
      case IncrementalSource.Input:
        return this.input(event);
      default:
        // A viewport resize, and anything a later format adds.
        return [event];
    }
  }

  // ------------------------------------------------------------ UI change ---

  private mutation(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as {
      removes?: unknown;
      adds?: unknown;
      texts?: unknown;
      attributes?: unknown;
    };
    const out = emptyMutation();
    const scrolls: ScrollPosition[] = [];

    for (const remove of list<{ id?: unknown }>(data.removes)) {
      const entry = isId(remove?.id) ? this.entries.get(remove.id) : undefined;
      if (!entry || entry.parentId === null) {
        this.warn(
          `A UI change removes wireframe ${String(remove?.id)}, which is not on the screen.`,
        );
        continue;
      }
      out.removes.push({
        parentId: rrwebIdOf(entry.parentId),
        id: rrwebIdOf(remove.id as number),
      });
      this.forget(remove.id as number);
    }

    // An add may name a sibling or a parent that a later add in the same event
    // brings, so the adds are tried until no more of them fit.
    type Add = { parentId?: unknown; nextId?: unknown; node?: Wireframe };
    let pending = list<Add>(data.adds).filter((add) => {
      if (
        add &&
        typeof add === "object" &&
        add.node &&
        typeof add.node === "object" &&
        isId(add.node.id)
      )
        return true;
      this.warn(
        "A UI change adds a wireframe without a valid id. It was left out.",
      );
      return false;
    });
    const place = (add: Add, force: boolean): boolean => {
      const parent = isId(add.parentId)
        ? this.entries.get(add.parentId)
        : undefined;
      if (!parent) {
        if (force)
          this.warn(
            `A UI change adds wireframe ${add.node?.id} to wireframe ${String(add.parentId)}, which is not on the screen. It was left out.`,
          );
        return force;
      }
      let nextId = isId(add.nextId) ? add.nextId : null;
      if (nextId !== null && !parent.children.includes(nextId)) {
        if (!force) return false;
        this.warn(
          `A UI change puts wireframe ${add.node?.id} before wireframe ${nextId}, which is not in the same parent. It was put last.`,
        );
        nextId = null;
      }
      this.addWireframe(parent, add.node as Wireframe, nextId, out, scrolls);
      return true;
    };
    for (let before = -1; pending.length && pending.length !== before;) {
      before = pending.length;
      pending = pending.filter((add) => !place(add, false));
    }
    pending.forEach((add) => place(add, true));

    const dirty = new Set<number>();
    for (const change of list<{ id?: unknown; value?: unknown }>(data.texts)) {
      const entry = isId(change?.id) ? this.entries.get(change.id) : undefined;
      if (!entry) {
        this.warn(
          `A UI change sets the text of wireframe ${String(change?.id)}, which is not on the screen.`,
        );
        continue;
      }
      entry.wireframe.text =
        typeof change.value === "string" ? change.value : "";
      dirty.add(change.id as number);
    }
    for (const change of list<{ id?: unknown; attributes?: unknown }>(
      data.attributes,
    )) {
      const entry = isId(change?.id) ? this.entries.get(change.id) : undefined;
      if (!entry) {
        this.warn(
          `A UI change sets properties of wireframe ${String(change?.id)}, which is not on the screen.`,
        );
        continue;
      }
      const border = borderWidthOf(entry.wireframe);
      applyAttributes(entry.wireframe, change.attributes);
      dirty.add(change.id as number);
      // Children are placed inside the border, so a new width moves them.
      if (borderWidthOf(entry.wireframe) !== border)
        entry.children.forEach((child) => dirty.add(child));
    }
    for (const id of dirty) this.update(id, out, scrolls);

    return [
      { ...event, data: out },
      ...this.scrollEvents(scrolls, event.timestamp),
    ];
  }

  private addWireframe(
    parent: Entry,
    wireframe: Wireframe,
    nextId: number | null,
    out: RrwebMutationData,
    scrolls: ScrollPosition[],
  ): void {
    const parentId = parent.wireframe.id;
    if (!canHaveChildren(parent.wireframe)) {
      this.warn(
        `A UI change adds wireframe ${wireframe.id} to wireframe ${parentId}, which is a ${parent.wireframe.type} and cannot have children.`,
      );
    }
    const existing = this.entries.get(wireframe.id);
    if (existing) {
      if (existing.parentId === null) {
        this.warn(
          `A UI change adds the root wireframe ${wireframe.id} again. It was left out.`,
        );
        return;
      }
      // Added without being removed first: the wireframe moved.
      out.removes.push({
        parentId: rrwebIdOf(existing.parentId),
        id: rrwebIdOf(wireframe.id),
      });
      this.forget(wireframe.id);
    }
    const element = this.build(
      wireframe,
      parentId,
      borderWidthOf(parent.wireframe),
      out.removes,
    );
    const index = nextId === null ? -1 : parent.children.indexOf(nextId);
    if (index === -1) parent.children.push(wireframe.id);
    else parent.children.splice(index, 0, wireframe.id);
    flatten(
      element,
      rrwebIdOf(parentId),
      index === -1 ? null : rrwebIdOf(nextId as number),
      out.adds,
    );
    this.collectScrolls(wireframe.id, scrolls);
  }

  /** A view that is added already scrolled needs a scroll event: rrweb reads the scroll position of a node only from a full snapshot. */
  private collectScrolls(id: number, scrolls: ScrollPosition[]): void {
    const entry = this.entries.get(id);
    if (!entry) return;
    const { wireframe } = entry;
    if (isScrolling(wireframe)) {
      const x = isNumber(wireframe.scrollX) ? wireframe.scrollX : 0;
      const y = isNumber(wireframe.scrollY) ? wireframe.scrollY : 0;
      if (x || y) scrolls.push({ id: rrwebIdOf(id), x, y });
    }
    entry.children.forEach((child) => this.collectScrolls(child, scrolls));
  }

  private scrollEvents(
    scrolls: ScrollPosition[],
    timestamp: number,
  ): RrwebEvent[] {
    return scrolls.map((scroll) => ({
      type: EventType.IncrementalSnapshot,
      data: {
        source: IncrementalSource.Scroll,
        id: scroll.id,
        x: scroll.x,
        y: scroll.y,
      },
      timestamp,
    }));
  }

  /** Renders a wireframe again after its properties changed and writes what is different. */
  private update(
    id: number,
    out: RrwebMutationData,
    scrolls: ScrollPosition[],
  ): void {
    const entry = this.entries.get(id);
    if (!entry) return;
    const parent =
      entry.parentId === null ? undefined : this.entries.get(entry.parentId);
    const next = render(
      entry.wireframe,
      parent ? borderWidthOf(parent.wireframe) : 0,
      entry.parentId === null,
      this.fonts,
      this.pageShown(entry.wireframe),
    );
    const previous = entry.rendered;

    if (next.tagName !== previous.tagName && parent) {
      // The wireframe became another element, such as an image that got a URL.
      const wireframe = this.toWireframe(id);
      const position = parent.children.indexOf(id);
      const nextId = parent.children[position + 1] ?? null;
      out.removes.push({
        parentId: rrwebIdOf(parent.wireframe.id),
        id: rrwebIdOf(id),
      });
      this.forget(id);
      this.addWireframe(parent, wireframe, nextId, out, scrolls);
      return;
    }

    const changed = diffAttributes(previous.attributes, next.attributes);
    if ("rr_scrollLeft" in changed || "rr_scrollTop" in changed) {
      // A scroll position travels as a scroll event, not as an attribute.
      delete changed.rr_scrollLeft;
      delete changed.rr_scrollTop;
      scrolls.push({
        id: rrwebIdOf(id),
        x: isNumber(entry.wireframe.scrollX) ? entry.wireframe.scrollX : 0,
        y: isNumber(entry.wireframe.scrollY) ? entry.wireframe.scrollY : 0,
      });
    }
    if (Object.keys(changed).length)
      out.attributes.push({ id: rrwebIdOf(id), attributes: changed });

    this.updateInner(entry, next, out);
    entry.rendered = next;
  }

  private updateInner(
    entry: Entry,
    next: Rendered,
    out: RrwebMutationData,
  ): void {
    if (sameSpecs(entry.rendered.inner, next.inner)) return;
    const elementId = rrwebIdOf(entry.wireframe.id);
    const only = entry.inner.length === 1 ? entry.inner[0] : undefined;
    const replacement = next.inner.length === 1 ? next.inner[0] : undefined;
    if (only && replacement) {
      if (only.spec.kind === "text" && replacement.kind === "text") {
        out.texts.push({ id: only.id, value: replacement.text });
        only.spec = replacement;
        return;
      }
      if (
        only.spec.kind === "element" &&
        replacement.kind === "element" &&
        only.spec.tagName === replacement.tagName &&
        sameSpecs(only.spec.children, replacement.children)
      ) {
        const changed = diffAttributes(
          only.spec.attributes,
          replacement.attributes,
        );
        if (Object.keys(changed).length)
          out.attributes.push({ id: only.id, attributes: changed });
        only.spec = replacement;
        return;
      }
    }
    for (const node of entry.inner)
      out.removes.push({ parentId: elementId, id: node.id });
    entry.inner = next.inner.map((spec) => this.innerNode(spec));
    const firstChild = entry.children[0];
    const nextId = firstChild === undefined ? null : rrwebIdOf(firstChild);
    for (const node of entry.inner)
      flatten(serializeInner(node), elementId, nextId, out.adds);
  }

  private toWireframe(id: number): Wireframe {
    const entry = this.entries.get(id) as Entry;
    const wireframe: Wireframe = { ...entry.wireframe };
    if (entry.children.length)
      wireframe.children = entry.children.map((child) =>
        this.toWireframe(child),
      );
    return wireframe;
  }

  // -------------------------------------------------------------- touches ---

  private interaction(event: WireframeEvent): RrwebEvent[] {
    const { pointerId, ...data } = event.data as {
      type?: number;
      id?: unknown;
      x?: number;
      y?: number;
      pointerType?: number;
      pointerId?: number;
    };
    const kind = data.type;
    const isTouch =
      kind === MouseInteractions.TouchStart ||
      kind === MouseInteractions.TouchEnd ||
      kind === MouseInteractions.TouchCancel;
    // rrweb shows one pointer. The first finger is kept and the others are dropped.
    if (isTouch && isNumber(pointerId) && pointerId !== 0) return [];

    const isFocus =
      kind === MouseInteractions.Focus || kind === MouseInteractions.Blur;
    const id = isFocus ? this.controlIdOf(data.id) : this.elementIdOf(data.id);
    if (id === null) {
      this.warn(
        `A touch interaction names wireframe ${String(data.id)}, which is not on the screen. It was left out.`,
      );
      return [];
    }
    // A mouse is shown as a mouse: rrweb's player draws a finger as soon as it sees a touch.
    const isMouse = isTouch && data.pointerType === POINTER_MOUSE;
    const type = !isMouse
      ? kind
      : kind === MouseInteractions.TouchStart
        ? MouseInteractions.MouseDown
        : MouseInteractions.MouseUp;
    const out: RrwebEvent[] = [{ ...event, data: { ...data, type, id } }];

    if (kind === MouseInteractions.TouchStart) {
      this.touchStart =
        isNumber(data.x) && isNumber(data.y)
          ? { x: data.x, y: data.y, timestamp: event.timestamp }
          : null;
    } else if (isTouch) {
      const start = this.touchStart;
      this.touchStart = null;
      if (
        kind === MouseInteractions.TouchEnd &&
        start &&
        isNumber(data.x) &&
        isNumber(data.y) &&
        event.timestamp - start.timestamp < TAP_MAX_MS &&
        Math.hypot(data.x - start.x, data.y - start.y) < TAP_MAX_DISTANCE
      ) {
        // An SDK never emits a tap. rrweb's player shows one when it sees a click.
        const click: Record<string, unknown> = {
          source: IncrementalSource.MouseInteraction,
          type: MouseInteractions.Click,
          id,
          x: data.x,
          y: data.y,
        };
        if (isNumber(data.pointerType)) click.pointerType = data.pointerType;
        out.push({
          type: EventType.IncrementalSnapshot,
          data: click,
          timestamp: event.timestamp,
        });
      }
    }
    return out;
  }

  private touchMove(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as { positions?: unknown };
    const positions: Record<string, unknown>[] = [];
    for (const position of list<{ id?: unknown; pointerId?: number }>(
      data.positions,
    )) {
      if (!position || typeof position !== "object") continue;
      const { pointerId, ...rest } = position;
      if (isNumber(pointerId) && pointerId !== 0) continue;
      const id = this.elementIdOf(rest.id);
      if (id === null) continue;
      positions.push({ ...rest, id });
    }
    if (!positions.length) return [];
    return [{ ...event, data: { ...data, positions } }];
  }

  // ---------------------------------------------------------------- scroll ---

  private scroll(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as { id?: unknown; x?: unknown; y?: unknown };
    const entry = isId(data.id) ? this.entries.get(data.id) : undefined;
    if (!entry) {
      this.warn(
        `A scroll event names wireframe ${String(data.id)}, which is not on the screen. It was left out.`,
      );
      return [];
    }
    const out: RrwebEvent[] = [];
    if (entry.wireframe.type === "view") {
      if (isNumber(data.x)) entry.wireframe.scrollX = data.x;
      if (isNumber(data.y)) entry.wireframe.scrollY = data.y;
      // Keeps the converter's copy in step. Something is written only when the
      // view was not a scrolling one before and now has to cut its children off.
      const mutation = emptyMutation();
      this.update(data.id as number, mutation, []);
      if (!isEmptyMutation(mutation)) {
        out.push({
          type: EventType.IncrementalSnapshot,
          data: mutation,
          timestamp: event.timestamp,
        });
      }
    }
    out.push({ ...event, data: { ...data, id: rrwebIdOf(data.id as number) } });
    return out;
  }

  // ----------------------------------------------------------------- input ---

  private input(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as {
      id?: unknown;
      text?: unknown;
      isChecked?: unknown;
    };
    const entry = isId(data.id) ? this.entries.get(data.id) : undefined;
    if (!entry) {
      this.warn(
        `An input event names wireframe ${String(data.id)}, which is not on the screen. It was left out.`,
      );
      return [];
    }
    const { wireframe } = entry;
    switch (wireframe.type) {
      case "input":
        wireframe.value = typeof data.text === "string" ? data.text : "";
        break;
      case "checkbox":
      case "radio":
      case "switch":
        wireframe.checked = data.isChecked === true;
        break;
      case "slider": {
        const value = Number(data.text);
        if (Number.isFinite(value)) wireframe.value = value;
        break;
      }
    }
    // The player sets the new value from the input event itself, so the
    // converter only brings its own copy up to date. A picker is the
    // exception: its one option has to be written again before it can be chosen.
    const out: RrwebEvent[] = [];
    const mutation = emptyMutation();
    this.update(data.id as number, mutation, []);
    if (
      wireframe.type === "input" &&
      wireframe.inputType === "select" &&
      !isEmptyMutation(mutation)
    ) {
      out.push({
        type: EventType.IncrementalSnapshot,
        data: mutation,
        timestamp: event.timestamp,
      });
    }
    out.push({
      ...event,
      data: { ...data, id: this.controlIdOf(data.id) as number },
    });
    return out;
  }

  // ------------------------------------------------------------ web pages ---

  /** A web page event (specs/format/events.md#web-pages): the page's own event, with rrweb IDs, in its web view's frame. */
  private webPage(event: WireframeEvent): RrwebEvent[] {
    const payload = (
      event.data as {
        payload?: { id?: unknown; event?: unknown; left?: unknown };
      } | null
    )?.payload;
    if (!payload || typeof payload !== "object" || !isId(payload.id)) {
      this.warn("A web page event names no web view. It was left out.");
      return [];
    }
    const id = payload.id;
    if (payload.left === true) return this.pageLeft(id, event.timestamp);
    const pageEvent = payload.event as RrwebEvent | undefined;
    if (!pageEvent || typeof pageEvent !== "object") {
      this.warn(
        `A web page event of wireframe ${id} holds no event. It was left out.`,
      );
      return [];
    }
    if (pageEvent.type === EventType.FullSnapshot) {
      const node = (pageEvent.data as { node?: unknown } | null)?.node;
      if (
        !node ||
        typeof node !== "object" ||
        !isId((node as { id?: unknown }).id)
      ) {
        this.warn(
          `A full snapshot of the page of wireframe ${id} has no document. It was left out.`,
        );
        return [];
      }
      this.pages.set(id, new Page(node as SerializedNode, this.pageIds));
      return this.putPage(id, event.timestamp);
    }
    // A page shows from its full snapshot on. A piece of a recording knows nothing of the pages before it.
    const page = this.pages.get(id);
    if (!page) return [];
    const translated = page.translate(pageEvent, event.timestamp);
    if (!translated) return [];
    page.remember(pageEvent);
    // A page whose web view is not on the screen is kept, and put in when the web view comes.
    return this.isWeb(id) ? [translated] : [];
  }

  /** A page no longer recorded: its web view is a placeholder again. */
  private pageLeft(id: number, timestamp: number): RrwebEvent[] {
    if (!this.pages.delete(id)) return [];
    const out = emptyMutation();
    this.update(id, out, []);
    return isEmptyMutation(out)
      ? []
      : [{ type: EventType.IncrementalSnapshot, data: out, timestamp }];
  }

  /**
   * Puts the page of a `web` wireframe in its frame: the page's full snapshot,
   * then its changes since, all at the given timestamp. The frame is the
   * wireframe's first inner node. A page that was in a frame before gets new
   * IDs (see `Page.place`).
   */
  private putPage(id: number, timestamp: number): RrwebEvent[] {
    const page = this.pages.get(id);
    const entry = this.entries.get(id);
    const frame = entry?.inner[0];
    if (!page || !entry || entry.wireframe.type !== "web" || !frame) return [];
    const { document, changes } = page.place(timestamp);
    const out: RrwebEvent[] = [];
    // The frame is shown once a page is in it.
    const shown = emptyMutation();
    this.update(id, shown, []);
    if (!isEmptyMutation(shown))
      out.push({ type: EventType.IncrementalSnapshot, data: shown, timestamp });
    out.push({
      type: EventType.IncrementalSnapshot,
      data: {
        source: IncrementalSource.Mutation,
        adds: [{ parentId: frame.id, nextId: null, node: document }],
        removes: [],
        texts: [],
        attributes: [],
        isAttachIframe: true,
      },
      timestamp,
    });
    out.push(...changes);
    return out;
  }

  private isWeb(id: number): boolean {
    return this.entries.get(id)?.wireframe.type === "web";
  }

  private pageShown(wireframe: Wireframe): boolean {
    return wireframe.type === "web" && this.pages.has(wireframe.id);
  }

  // ------------------------------------------------------------------- IDs ---

  /** The element for a wireframe; the page's body for a wireframe the converter does not know. */
  private elementIdOf(id: unknown): number | null {
    if (isId(id) && this.entries.has(id)) return rrwebIdOf(id);
    return this.rootId === null ? null : rrwebIdOf(this.rootId);
  }

  /** The node input, focus and blur events go to: the form control inside an input's box. */
  private controlIdOf(id: unknown): number | null {
    const entry = isId(id) ? this.entries.get(id) : undefined;
    if (!entry) return null;
    const control = entry.rendered.hasControl ? entry.inner[0] : undefined;
    return control ? control.id : rrwebIdOf(id as number);
  }

  private warn(message: string): void {
    if (this.onWarning && this.current) this.onWarning(message, this.current);
  }
}

/** Converts a whole recording, or a piece of one that starts at a full snapshot. */
export function convertEvents(
  events: Iterable<WireframeEvent>,
  options: ConvertOptions = {},
): RrwebEvent[] {
  return new Converter(options).convertAll(events);
}
