// The pages of recorded web views (specs/format/rrweb-mapping.md#web-views).
//
// A page arrives in rrweb's own events, inside web page events. Its node IDs
// are the page's own, so each one is given an rrweb ID of its own here, the
// way rrweb's recorder does for a frame of another origin
// (IframeManager.transformCrossOriginEvent in rrweb 2.4.0). Nothing here knows
// about wireframes: the converter decides where a page goes.

import { EventType, IncrementalSource, NodeType } from "../types.ts";
import type { RrwebEvent, SerializedNode } from "../types.ts";

/** The plugin name of a web page event (specs/format/events.md#web-pages). */
export const WEB_PLUGIN = "rrmobile/web@1";

/** rrweb's numbers that only page events use. */
const EventTypes = { DomContentLoaded: 0, Load: 1 } as const;
const Sources = {
  MouseMove: 1,
  MediaInteraction: 7,
  StyleSheetRule: 8,
  CanvasMutation: 9,
  Drag: 12,
  StyleDeclaration: 13,
  Selection: 14,
  AdoptedStyleSheet: 15,
} as const;

/** The sources of page events that change what the page shows, which are put back after a full snapshot of the app. */
const SHOWN_SOURCES = new Set<number>([
  IncrementalSource.Mutation,
  IncrementalSource.Scroll,
  IncrementalSource.Input,
  Sources.MediaInteraction,
  Sources.StyleSheetRule,
  Sources.StyleDeclaration,
  Sources.AdoptedStyleSheet,
]);

/** Gives out rrweb IDs: one counter for nodes and one for style sheets. */
export interface IdSource {
  node(): number;
  style(): number;
}

/** One page, from its last full snapshot on. */
export class Page {
  private readonly nodes = new Map<number, number>();
  private readonly styles = new Map<number, number>();
  /** The rrweb ID of the page's document. */
  private documentId: number;
  /** The page's events since its full snapshot that changed what it shows, as the page sent them. */
  private readonly shown: RrwebEvent[] = [];
  /** Whether the page has gone in a frame. */
  private placed = false;
  /** The page's document, as the page sent it. */
  private readonly source: SerializedNode;
  private readonly ids: IdSource;

  constructor(source: SerializedNode, ids: IdSource) {
    this.source = source;
    this.ids = ids;
    this.documentId = this.nodeId(source.id);
  }

  /**
   * The page as it goes in a frame: its document, then its events since its
   * full snapshot that changed what it shows, with rrweb IDs and the given
   * timestamp. A page that goes in a frame again gets new IDs, and its later
   * events use them. rrweb's player keeps the IDs of a document that went away
   * with its frame, and builds nothing for a document whose ID it already knows
   * (`buildNodeWithSN` in rrweb 2.4.0), so the new frame would stay empty.
   */
  place(timestamp: number): {
    document: SerializedNode;
    changes: RrwebEvent[];
  } {
    if (this.placed) {
      this.nodes.clear();
      this.styles.clear();
      this.documentId = this.nodeId(this.source.id);
    }
    this.placed = true;
    const document = this.translateNode(this.source);
    const changes: RrwebEvent[] = [];
    for (const event of this.shown) {
      const translated = this.translate(event, timestamp);
      if (translated) changes.push(translated);
    }
    return { document, changes };
  }

  /**
   * One page event other than a full snapshot, with rrweb IDs and the given
   * timestamp. Null for an event the replay does not use: the page's meta,
   * `Load`, `DomContentLoaded` and viewport resize events.
   */
  translate(event: RrwebEvent, timestamp: number): RrwebEvent | null {
    const data = event.data as Record<string, unknown> | null;
    switch (event.type) {
      case EventType.Meta:
      case EventTypes.Load:
      case EventTypes.DomContentLoaded:
      case EventType.FullSnapshot:
        return null;
      case EventType.Custom: {
        const payload = data?.payload;
        if (!payload || typeof payload !== "object")
          return { ...event, timestamp };
        return {
          ...event,
          data: {
            ...data,
            payload: this.ids4(payload as Record<string, unknown>),
          },
          timestamp,
        };
      }
      case EventType.IncrementalSnapshot:
        if (!data) return null;
        return this.incremental(event, data, timestamp);
      default:
        // Plugin and annotation events pass through, as rrweb passes them from a frame.
        return { ...event, timestamp };
    }
  }

  /** Remembers a page event, as the page sent it, when it changes what the page shows. A later scroll or input of the same node replaces the earlier one. */
  remember(event: RrwebEvent): void {
    const data = event.data as { source?: number; id?: unknown } | null;
    if (
      event.type !== EventType.IncrementalSnapshot ||
      !data ||
      !SHOWN_SOURCES.has(data.source as number)
    )
      return;
    if (
      data.source === IncrementalSource.Scroll ||
      data.source === IncrementalSource.Input
    ) {
      const index = this.shown.findIndex((change) => {
        const other = change.data as { source?: number; id?: unknown };
        return other.source === data.source && other.id === data.id;
      });
      if (index !== -1) this.shown.splice(index, 1);
    }
    this.shown.push(event);
  }

  private incremental(
    event: RrwebEvent,
    data: Record<string, unknown>,
    timestamp: number,
  ): RrwebEvent | null {
    const out: Record<string, unknown> = { ...data };
    switch (data.source) {
      case IncrementalSource.ViewportResize:
        return null;
      case IncrementalSource.Mutation:
        out.adds = list(data.adds).map((add) => {
          const translated = this.nodeIds(add, [
            "parentId",
            "nextId",
            "previousId",
          ]);
          if (add.node && typeof add.node === "object")
            translated.node = this.translateNode(add.node as SerializedNode);
          return translated;
        });
        out.removes = list(data.removes).map((remove) =>
          this.nodeIds(remove, ["parentId", "id"]),
        );
        out.attributes = list(data.attributes).map((change) =>
          this.nodeIds(change, ["id"]),
        );
        out.texts = list(data.texts).map((change) =>
          this.nodeIds(change, ["id"]),
        );
        break;
      case Sources.MouseMove:
      case IncrementalSource.TouchMove:
      case Sources.Drag:
        out.positions = list(data.positions).map((position) =>
          this.nodeIds(position, ["id"]),
        );
        break;
      case IncrementalSource.MouseInteraction:
      case IncrementalSource.Scroll:
      case IncrementalSource.Input:
      case Sources.MediaInteraction:
      case Sources.CanvasMutation:
        Object.assign(out, this.nodeIds(data, ["id"]));
        break;
      case Sources.StyleSheetRule:
      case Sources.StyleDeclaration:
        Object.assign(
          out,
          this.styleIds(this.nodeIds(data, ["id"]), ["styleId"]),
        );
        break;
      case Sources.Selection:
        out.ranges = list(data.ranges).map((range) =>
          this.nodeIds(range, ["start", "end"]),
        );
        break;
      case Sources.AdoptedStyleSheet:
        Object.assign(
          out,
          this.styleIds(this.nodeIds(data, ["id"]), ["styleIds"]),
        );
        if (Array.isArray(data.styles))
          out.styles = list(data.styles).map((style) =>
            this.styleIds(style, ["styleId"]),
          );
        break;
      default:
        // A font, and anything rrweb adds later: no node IDs to translate.
        break;
    }
    return { ...event, data: out, timestamp };
  }

  /** A serialized node and everything inside it, with rrweb IDs. Every node but a document belongs to a document, as rrweb's `rootId` says. */
  private translateNode(node: SerializedNode): SerializedNode {
    const source = node as SerializedNode & {
      rootId?: unknown;
      childNodes?: SerializedNode[];
    };
    const out: Record<string, unknown> = { ...source };
    if (isPageId(source.id)) out.id = this.nodeId(source.id);
    if (isPageId(source.rootId)) out.rootId = this.nodeId(source.rootId);
    else if (source.type !== NodeType.Document) out.rootId = this.documentId;
    if (Array.isArray(source.childNodes))
      out.childNodes = source.childNodes.map((child) =>
        this.translateNode(child),
      );
    return out as unknown as SerializedNode;
  }

  private nodeId(id: number): number {
    let mapped = this.nodes.get(id);
    if (mapped === undefined) {
      mapped = this.ids.node();
      this.nodes.set(id, mapped);
    }
    return mapped;
  }

  private styleId(id: number): number {
    let mapped = this.styles.get(id);
    if (mapped === undefined) {
      mapped = this.ids.style();
      this.styles.set(id, mapped);
    }
    return mapped;
  }

  private nodeIds(
    value: Record<string, unknown>,
    keys: string[],
  ): Record<string, unknown> {
    return translateKeys(value, keys, (id) => this.nodeId(id));
  }

  private styleIds(
    value: Record<string, unknown>,
    keys: string[],
  ): Record<string, unknown> {
    return translateKeys(value, keys, (id) => this.styleId(id));
  }

  /** The keys rrweb translates in the payload of a custom event of a frame. */
  private ids4(payload: Record<string, unknown>): Record<string, unknown> {
    return this.nodeIds(payload, ["id", "parentId", "previousId", "nextId"]);
  }
}

const isPageId = (value: unknown): value is number =>
  Number.isInteger(value) && (value as number) >= 1;

const list = (value: unknown): Record<string, unknown>[] =>
  Array.isArray(value)
    ? value.filter(
        (item): item is Record<string, unknown> =>
          !!item && typeof item === "object",
      )
    : [];

function translateKeys(
  value: Record<string, unknown>,
  keys: string[],
  map: (id: number) => number,
): Record<string, unknown> {
  const out = { ...value };
  for (const key of keys) {
    const item = out[key];
    if (isPageId(item)) out[key] = map(item);
    else if (Array.isArray(item))
      out[key] = item.map((id) => (isPageId(id) ? map(id) : id));
  }
  return out;
}
