// The converter as a guest in another page's rrweb recording
// (specs/format/rrweb-mapping.md#a-guest-in-another-page).
//
// A Converter answers a full snapshot with a whole page of its own. A guest
// has no page: rrweb records the page, and the wireframes stand for one
// element of it, such as the canvas Compose Multiplatform draws on. Here a
// full snapshot becomes one UI change of rrweb's that adds a container next to
// that element, with the converted elements inside it, and every other event
// keeps its shape. All node IDs are moved up, so that they never meet the IDs
// rrweb gives the nodes of the page, which count up from 1.

import { Converter } from "./converter.ts";
import type { ConvertOptions } from "./converter.ts";
import { EventType, IncrementalSource } from "./types.ts";
import type {
  ElementNode,
  RrwebAdd,
  RrwebEvent,
  RrwebMutationData,
  RrwebRemove,
  SerializedNode,
  WireframeEvent,
} from "./types.ts";

/** How far a guest's node IDs are moved by default. rrweb's own IDs do not reach it. */
export const GUEST_ID_BASE = 2 ** 42;

/** The class of a guest's container. The guest's style sheet holds only inside it. */
export const GUEST_CLASS = "rrm-guest";

/**
 * The class the plugin puts on the toolkit's own elements beside the canvas,
 * together with rrweb's class for a blocked element. rrweb records a blocked
 * element as a box of its size and keeps its classes, and not its style, so a
 * box that was invisible on the page would take room in a replay. The guest's
 * style sheet takes those boxes out of the replay.
 */
export const GUEST_HIDDEN_CLASS = "rrm-compose-own";

/** Where a guest's content goes in the page, in rrweb's node IDs and CSS pixels. */
export interface GuestPlace {
  /** rrweb's ID of the node the container is added to. For a shadow root, the ID of its host. */
  parentId: number;
  /** rrweb's ID of the node the container is put before, or null to put it last. */
  nextId: number | null;
  /** Whether the parent is a shadow root: rrweb then marks the container as a child of the host's shadow root. */
  inShadowRoot?: boolean;
  /** The place and size of the element the guest stands for, as an absolutely positioned sibling has them. */
  left: number;
  top: number;
  width: number;
  height: number;
}

export interface GuestConvertOptions extends Omit<ConvertOptions, "keyboard"> {
  /** How far every node ID is moved. Two guests in one page need two amounts. */
  idBase?: number;
}

const px = (value: number): string => `${Math.round(value * 100) / 100}px`;

/** The style of the container: at the place of the element it stands for, and not in the way of the page. */
export function guestBox(
  place: Pick<GuestPlace, "left" | "top" | "width" | "height">,
): string {
  return (
    `position: absolute; left: ${px(place.left)}; top: ${px(place.top)}; ` +
    `width: ${px(place.width)}; height: ${px(place.height)}; ` +
    "margin: 0; padding: 0; border: 0; overflow: hidden; pointer-events: none;"
  );
}

/** Splits a selector list at its commas, and not at a comma inside brackets. */
function selectorsOf(list: string): string[] {
  const out: string[] = [];
  let depth = 0;
  let current = "";
  for (const char of list) {
    if (char === "(" || char === "[") depth += 1;
    else if (char === ")" || char === "]") depth -= 1;
    if (char === "," && depth === 0) {
      out.push(current.trim());
      current = "";
    } else current += char;
  }
  if (current.trim()) out.push(current.trim());
  return out;
}

/**
 * The converter's style sheet for a guest: every rule holds only inside an
 * element with the class GUEST_CLASS, so that it changes nothing of the page.
 * The rule for `html` is left out, and the root wireframe's rule is for the
 * root element inside the container, which is a `div` and not the `body`.
 */
export function guestStyleSheet(sheet: string): string {
  const out: string[] = [];
  for (const line of sheet.split("\n")) {
    const rule = line.trim();
    if (!rule) continue;
    // An at-rule, such as the keyframes of the round progress indicator, names no element.
    if (rule.startsWith("@")) {
      out.push(rule);
      continue;
    }
    const open = rule.indexOf("{");
    if (open === -1) continue;
    const selectors = selectorsOf(rule.slice(0, open))
      .filter((selector) => selector !== "html")
      .map((selector) =>
        selector.startsWith("body.rrm-root")
          ? `.${GUEST_CLASS} > ${selector.slice("body".length)}`
          : `.${GUEST_CLASS} ${selector}`,
      );
    if (selectors.length)
      out.push(`${selectors.join(", ")} ${rule.slice(open)}`);
  }
  return `${out.join("\n")}\n`;
}

const emptyMutation = (): RrwebMutationData => ({
  source: 0,
  removes: [],
  adds: [],
  texts: [],
  attributes: [],
});

/**
 * Converts the wireframe-format events of one element of a page into rrweb
 * events that fit into rrweb's recording of that page.
 *
 * Give it the events in order, as an SDK emits them. A full snapshot needs
 * the place of the element, in rrweb's node IDs; everything else does not.
 */
export class GuestConverter {
  private readonly converter: Converter;
  private readonly idBase: number;
  /** The container's parent while the page holds the container, as it was given. */
  private placed: {
    parentId: number;
    inShadowRoot: boolean;
    box: string;
  } | null = null;
  private container: number | null = null;

  constructor(options: GuestConvertOptions = {}) {
    this.idBase = options.idBase ?? GUEST_ID_BASE;
    // A page has no keyboard event, and its converter would not move the ID of one.
    this.converter = new Converter({ ...options, keyboard: false });
  }

  /** Whether the page holds the guest's container. Until it does, only a full snapshot yields events. */
  get isPresent(): boolean {
    return this.placed !== null;
  }

  /**
   * The page no longer holds the container: rrweb took a full snapshot of the
   * page, which has nothing of the guest's, or the container's parent left the
   * page. The next full snapshot adds it again, and removes nothing first.
   */
  left(): void {
    this.placed = null;
  }

  /**
   * The rrweb events for one wireframe-format event.
   *
   * @param place where the content goes; needed for a full snapshot, which yields nothing without it
   */
  convert(event: WireframeEvent, place?: GuestPlace | null): RrwebEvent[] {
    if (!event || typeof event !== "object") return [];
    switch (event.type) {
      case EventType.Meta:
        // Read for the format version and the fonts. The page's meta event is rrweb's.
        this.converter.convert(event);
        return [];
      case EventType.FullSnapshot:
        return place ? this.content(event, place) : [];
      case EventType.IncrementalSnapshot: {
        if (!this.placed) return [];
        const source = (event.data as { source?: unknown } | null)?.source;
        // The size of the page is rrweb's to record.
        if (source === IncrementalSource.ViewportResize) return [];
        return this.converter
          .convert(event)
          .map((converted) => this.moved(converted));
      }
      default:
        // A custom event, a plugin event and an annotation name no node.
        return this.converter.convert(event);
    }
  }

  /**
   * The element the guest stands for moved or changed its size: the event that
   * gives the container its new place, or null when nothing changed.
   */
  move(
    place: Pick<GuestPlace, "left" | "top" | "width" | "height">,
    timestamp: number,
  ): RrwebEvent | null {
    if (!this.placed || this.container === null) return null;
    const box = guestBox(place);
    if (box === this.placed.box) return null;
    this.placed.box = box;
    const data = emptyMutation();
    data.attributes.push({ id: this.container, attributes: { style: box } });
    return { type: EventType.IncrementalSnapshot, data, timestamp };
  }

  /**
   * The event that takes the container out of the page, or null when the page
   * does not hold it. After it only a full snapshot yields events.
   */
  remove(timestamp: number): RrwebEvent | null {
    const old = this.removal();
    if (!old) return null;
    this.placed = null;
    const data = emptyMutation();
    data.removes.push(old);
    return { type: EventType.IncrementalSnapshot, data, timestamp };
  }

  /** rrweb's remove of the container. A child of a shadow root is marked, as rrweb marks it. */
  private removal(): (RrwebRemove & { isShadow?: true }) | null {
    if (!this.placed || this.container === null) return null;
    const out: RrwebRemove & { isShadow?: true } = {
      parentId: this.placed.parentId,
      id: this.container,
    };
    if (this.placed.inShadowRoot) out.isShadow = true;
    return out;
  }

  /** A full snapshot's content as one UI change: the container, the style sheet and the elements. */
  private content(event: WireframeEvent, place: GuestPlace): RrwebEvent[] {
    // A full snapshot starts the converter's numbering of inner nodes again, as in a recording of its own.
    const [converted] = this.converter.convert(event);
    const html = (
      converted?.data as
        { node?: { childNodes?: SerializedNode[] } } | undefined
    )?.node?.childNodes?.find(
      (node): node is ElementNode => node.type === 2 && node.tagName === "html",
    );
    const head = html?.childNodes.find(
      (node): node is ElementNode => node.type === 2 && node.tagName === "head",
    );
    const body = html?.childNodes.find(
      (node): node is ElementNode => node.type === 2 && node.tagName === "body",
    );
    if (!html || !body) return [];

    const data = emptyMutation();
    const container = this.shift(html.id);
    const old = this.removal();
    if (old) data.removes.push(old);
    const box = guestBox(place);
    const node: ElementNode & { isShadow?: true } = {
      type: 2,
      id: container,
      tagName: "div",
      attributes: { class: GUEST_CLASS, "data-rrmobile": "guest", style: box },
      childNodes: [],
    };
    if (place.inShadowRoot) node.isShadow = true;
    data.adds.push({ parentId: place.parentId, nextId: place.nextId, node });
    for (const style of head?.childNodes ?? [])
      this.add(scoped(style), container, data.adds);
    this.add({ ...body, tagName: "div" }, container, data.adds);

    this.container = container;
    this.placed = {
      parentId: place.parentId,
      inShadowRoot: place.inShadowRoot === true,
      box,
    };
    return [
      { type: EventType.IncrementalSnapshot, data, timestamp: event.timestamp },
    ];
  }

  /** rrweb adds each node by itself: a parent first, and then what is inside it, in order. */
  private add(node: SerializedNode, parentId: number, adds: RrwebAdd[]): void {
    const id = this.shift(node.id);
    if (node.type !== 2) {
      adds.push({ parentId, nextId: null, node: { ...node, id } });
      return;
    }
    adds.push({
      parentId,
      nextId: null,
      node: { ...node, id, childNodes: [] },
    });
    for (const child of node.childNodes) this.add(child, id, adds);
  }

  private shift(id: number): number {
    return id + this.idBase;
  }

  private shiftOrNull(id: number | null | undefined): number | null {
    return typeof id === "number" ? this.shift(id) : null;
  }

  /** A converted event with every node ID moved. */
  private moved(event: RrwebEvent): RrwebEvent {
    if (event.type !== EventType.IncrementalSnapshot) return event;
    const data = event.data as Record<string, unknown> & { source?: unknown };
    if (data.source === IncrementalSource.Mutation) {
      const mutation = data as unknown as RrwebMutationData;
      const out: RrwebMutationData = {
        source: 0,
        removes: mutation.removes.map((remove) => ({
          ...remove,
          parentId: this.shift(remove.parentId),
          id: this.shift(remove.id),
        })),
        adds: mutation.adds.map((add) => ({
          parentId: this.shift(add.parentId),
          nextId: this.shiftOrNull(add.nextId),
          node: this.movedNode(add.node),
        })),
        texts: mutation.texts.map((text) => ({
          ...text,
          id: this.shift(text.id),
        })),
        attributes: mutation.attributes.map((change) => ({
          ...change,
          id: this.shift(change.id),
        })),
      };
      return { ...event, data: out };
    }
    const out: Record<string, unknown> = { ...data };
    if (typeof out.id === "number") out.id = this.shift(out.id);
    // A touch move and a mouse move name a node at each position.
    if (Array.isArray(out.positions)) {
      out.positions = (out.positions as Array<Record<string, unknown>>).map(
        (position) =>
          typeof position?.id === "number"
            ? { ...position, id: this.shift(position.id) }
            : position,
      );
    }
    return { ...event, data: out };
  }

  private movedNode(node: SerializedNode): SerializedNode {
    const out = { ...node, id: this.shift(node.id) } as SerializedNode & {
      rootId?: unknown;
      childNodes?: SerializedNode[];
    };
    if (typeof out.rootId === "number") out.rootId = this.shift(out.rootId);
    if (Array.isArray(out.childNodes))
      out.childNodes = out.childNodes.map((child) => this.movedNode(child));
    return out;
  }
}

/** A style element of the converter's page, with its rules held inside the container. */
function scoped(node: SerializedNode): SerializedNode {
  if (node.type !== 2 || node.tagName !== "style") return node;
  return {
    ...node,
    childNodes: node.childNodes.map((child) =>
      child.type === 3
        ? {
            ...child,
            textContent: `${guestStyleSheet(child.textContent)}.${GUEST_HIDDEN_CLASS} { display: none !important; }\n`,
          }
        : child,
    ),
  };
}
