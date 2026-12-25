// The web pages of a recording, each in the frame of its web view
// (specs/format/rrweb-mapping.md#web-views). web.ts has one page.

import { isId, PAGE_ID_BASE } from "../ids.ts";
import { emptyMutation, isEmptyMutation } from "./nodes.ts";
import type { Screen } from "./screen.ts";
import { EventType, IncrementalSource } from "../types.ts";
import type {
  RrwebEvent,
  SerializedNode,
  Wireframe,
  WireframeEvent,
} from "../types.ts";
import { Page } from "./web.ts";

export class WebPages {
  /** The page each `web` wireframe shows, by wireframe id, from the page's last full snapshot on. */
  private readonly pages = new Map<number, Page>();
  private readonly pageIds = {
    nextNode: PAGE_ID_BASE,
    nextStyle: 1,
    node: () => this.pageIds.nextNode++,
    style: () => this.pageIds.nextStyle++,
  };
  private readonly screen: Screen;
  private readonly warn: (message: string) => void;

  constructor(screen: Screen, warn: (message: string) => void) {
    this.screen = screen;
    this.warn = warn;
  }

  /** A web page event (specs/format/events.md#web-pages): the page's own event, with rrweb IDs, in its web view's frame. */
  convert(event: WireframeEvent): RrwebEvent[] {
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
      return this.put(id, event.timestamp);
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
    this.screen.update(id, out, []);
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
  put(id: number, timestamp: number): RrwebEvent[] {
    const page = this.pages.get(id);
    const entry = this.screen.entries.get(id);
    const frame = entry?.inner[0];
    if (!page || !entry || entry.wireframe.type !== "web" || !frame) return [];
    const { document, changes } = page.place(timestamp);
    const out: RrwebEvent[] = [];
    // The frame is shown once a page is in it.
    const shown = emptyMutation();
    this.screen.update(id, shown, []);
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
    return this.screen.entries.get(id)?.wireframe.type === "web";
  }

  isShown(wireframe: Wireframe): boolean {
    return wireframe.type === "web" && this.pages.has(wireframe.id);
  }
}
