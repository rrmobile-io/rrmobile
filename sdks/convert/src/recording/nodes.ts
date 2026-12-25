// The small steps between a wireframe's element and rrweb's nodes: to number
// it, to serialize it, and to write what changed in it.

import type { InnerSpec } from "../render/rendered.ts";
import type {
  ElementNode,
  RrwebAdd,
  RrwebMutationData,
  SerializedNode,
  Wireframe,
} from "../types.ts";

export interface InnerNode {
  id: number;
  spec: InnerSpec;
  children: InnerNode[];
}

export const list = <T>(value: unknown): T[] =>
  Array.isArray(value) ? (value as T[]) : [];

export const emptyMutation = (): RrwebMutationData => ({
  source: 0,
  removes: [],
  adds: [],
  texts: [],
  attributes: [],
});
export const isEmptyMutation = (m: RrwebMutationData): boolean =>
  !m.removes.length &&
  !m.adds.length &&
  !m.texts.length &&
  !m.attributes.length;

export function ownProperties(wireframe: Wireframe): Wireframe {
  // eslint-disable-next-line @typescript-eslint/no-unused-vars -- named only to leave it out of `own`
  const { children: _children, ...own } = wireframe;
  if (own.style && typeof own.style === "object") own.style = { ...own.style };
  return own as Wireframe;
}

export function sameSpecs(a: InnerSpec[], b: InnerSpec[]): boolean {
  return JSON.stringify(a) === JSON.stringify(b);
}

export function diffAttributes(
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

export function serializeInner(node: InnerNode): SerializedNode {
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
export function flatten(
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

export function applyAttributes(
  wireframe: Wireframe,
  attributes: unknown,
): void {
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
