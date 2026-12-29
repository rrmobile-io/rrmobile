// The converter's copy of the wireframe tree, and the element each wireframe
// has in the replay.

import { isNumber } from "../style/css.ts";
import type { FontTable } from "../style/fonts.ts";
import { INNER_ID_BASE, isId, rrwebIdOf } from "../ids.ts";
import {
  diffAttributes,
  flatten,
  list,
  ownProperties,
  sameSpecs,
  serializeInner,
} from "./nodes.ts";
import type { InnerNode } from "./nodes.ts";
import { canHaveChildren, isScrolling, render } from "../render/render.ts";
import type { InnerSpec, Rendered } from "../render/rendered.ts";
import { borderWidthOf } from "../style/style.ts";
import type {
  ElementNode,
  RrwebMutationData,
  RrwebRemove,
  SerializedNode,
  Wireframe,
} from "../types.ts";

export interface Entry {
  /** The wireframe's own properties, kept up to date. Its children are in `children`. */
  wireframe: Wireframe;
  parentId: number | null;
  children: number[];
  rendered: Rendered;
  inner: InnerNode[];
}

export interface ScrollPosition {
  id: number;
  x: number;
  y: number;
}

export class Screen {
  readonly entries = new Map<number, Entry>();
  /** The font the device drew each font family with, from the latest meta event. */
  fonts: FontTable = {};
  /** The `web` wireframes whose element the event being converted built. Their pages are put in after it. */
  builtWeb: number[] = [];
  private rootId: number | null = null;
  private nextInnerId = INNER_ID_BASE;
  private readonly warn: (message: string) => void;
  /** Whether a page of a `web` wireframe is shown. */
  private readonly pageShown: (wireframe: Wireframe) => boolean;

  constructor(
    warn: (message: string) => void,
    pageShown: (wireframe: Wireframe) => boolean,
  ) {
    this.warn = warn;
    this.pageShown = pageShown;
  }

  /** The root wireframe, whose element is the page's body. */
  get root(): Wireframe | null {
    if (this.rootId === null) return null;
    return this.entries.get(this.rootId)?.wireframe ?? null;
  }

  /** Forgets the screen and starts again with this root. Gives back the page's body. */
  start(root: Wireframe): ElementNode {
    this.entries.clear();
    this.nextInnerId = INNER_ID_BASE;
    this.rootId = root.id;
    return this.build(root, null, 0, null);
  }

  /**
   * Remembers a wireframe and everything inside it, and builds its element.
   * `removes` is given while a UI change is converted: a wireframe that is
   * added while the converter still has it is removed from the page first.
   */
  build(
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
  forget(id: number): void {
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

  addWireframe(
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

  /** Renders a wireframe again after its properties changed and writes what is different. */
  update(id: number, out: RrwebMutationData, scrolls: ScrollPosition[]): void {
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

  /** The element for a wireframe; the page's body for a wireframe the converter does not know. */
  elementIdOf(id: unknown): number | null {
    if (isId(id) && this.entries.has(id)) return rrwebIdOf(id);
    return this.rootId === null ? null : rrwebIdOf(this.rootId);
  }

  /** The node input, focus and blur events go to: the form control inside an input's box. */
  controlIdOf(id: unknown): number | null {
    const entry = isId(id) ? this.entries.get(id) : undefined;
    if (!entry) return null;
    const control = entry.rendered.hasControl ? entry.inner[0] : undefined;
    return control ? control.id : rrwebIdOf(id as number);
  }
}
