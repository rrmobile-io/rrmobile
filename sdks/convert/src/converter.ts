// Wireframe-format events in, rrweb events out (specs/format/rrweb-mapping.md).
//
// Most events pass through. The converter rebuilds the two that hold
// wireframes, a full snapshot and a UI change, and translates the wireframe
// IDs in the others. To do that it keeps a copy of the wireframe tree, so one
// converter reads one recording, in order, starting at a full snapshot.

import { changeScreen } from "./recording/change.ts";
import { isNumber } from "./style/css.ts";
import { fontTable } from "./style/fonts.ts";
import {
  DOCTYPE_ID,
  DOCUMENT_ID,
  HEAD_ID,
  HTML_ID,
  isId,
  rrwebIdOf,
  STYLE_ID,
  STYLE_TEXT_ID,
} from "./ids.ts";
import { emptyMutation, isEmptyMutation } from "./recording/nodes.ts";
import { Keyboard } from "./recording/keyboard.ts";
import { Pointer } from "./recording/pointer.ts";
import { Screen } from "./recording/screen.ts";
import { styleSheetFor } from "./render/stylesheet.ts";
import { EventType, IncrementalSource } from "./types.ts";
import type {
  RrwebEvent,
  SerializedNode,
  Wireframe,
  WireframeEvent,
} from "./types.ts";
import { WebPages } from "./recording/web-pages.ts";
import { WEB_PLUGIN } from "./recording/web.ts";

/** The wireframe format versions this converter reads. */
export const SUPPORTED_FORMAT_VERSIONS: readonly number[] = [1];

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
  /**
   * Whether the replay shows a simple keyboard while the phone's keyboard was
   * open, with keys that fit the input the user was in. The default is `true`.
   */
  keyboard?: boolean;
}

export class Converter {
  private readonly onWarning: ConvertOptions["onWarning"];
  private current: WireframeEvent | null = null;
  private readonly warn = (message: string): void => {
    if (this.onWarning && this.current) this.onWarning(message, this.current);
  };
  private readonly screen: Screen = new Screen(this.warn, (wireframe) =>
    this.pages.isShown(wireframe),
  );
  private readonly pages = new WebPages(this.screen, this.warn);
  private readonly pointer = new Pointer(this.screen, this.warn);
  private readonly keyboard: Keyboard | null;

  constructor(options: ConvertOptions = {}) {
    this.onWarning = options.onWarning;
    this.keyboard =
      options.keyboard === false ? null : new Keyboard(this.screen);
  }

  /**
   * Converts one event. Events MUST be given in the order they were recorded.
   * The answer is usually one rrweb event; it is empty for an event the replay
   * cannot use, and longer when the converter adds one, such as the click
   * after a tap or the keyboard when it opens. The given event is not changed.
   */
  convert(event: WireframeEvent): RrwebEvent[] {
    if (!event || typeof event !== "object") return [];
    this.current = event;
    this.screen.builtWeb = [];
    const out = this.convertOne(event);
    // A web view's element is new and its frame empty: its page goes back in.
    for (const id of this.screen.builtWeb)
      out.push(...this.pages.put(id, event.timestamp));
    if (this.keyboard && event.type !== EventType.FullSnapshot) {
      this.keyboard.read(event);
      out.push(...this.keyboard.changes(event.timestamp));
    }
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
          return this.pages.convert(event);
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
    this.screen.fonts = fontTable(info.fonts);
  }

  private fullSnapshot(event: WireframeEvent): RrwebEvent[] {
    const root = (event.data as { node?: Wireframe } | null)?.node;
    if (!root || typeof root !== "object" || !isId(root.id)) {
      this.warn("A full snapshot has no root wireframe. It was left out.");
      return [];
    }
    const body = this.screen.start(root);
    this.keyboard?.read(event);
    const keyboard = this.keyboard?.element();
    if (keyboard) body.childNodes.push(keyboard);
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
                      textContent: styleSheetFor(this.screen.fonts),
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

  private incremental(event: WireframeEvent): RrwebEvent[] {
    const source = (event.data as { source?: unknown } | null)?.source;
    switch (source) {
      case IncrementalSource.Mutation:
        return changeScreen(this.screen, event, this.warn);
      case IncrementalSource.MouseInteraction:
        return this.pointer.interaction(event);
      case IncrementalSource.TouchMove:
      case IncrementalSource.MouseMove:
        return this.pointer.touchMove(event);
      case IncrementalSource.Scroll:
        return this.scroll(event);
      case IncrementalSource.Input:
        return this.input(event);
      default:
        // A viewport resize, and anything a later format adds.
        return [event];
    }
  }

  private scroll(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as { id?: unknown; x?: unknown; y?: unknown };
    const entry = isId(data.id) ? this.screen.entries.get(data.id) : undefined;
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
      this.screen.update(data.id as number, mutation, []);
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

  private input(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as {
      id?: unknown;
      text?: unknown;
      isChecked?: unknown;
    };
    const entry = isId(data.id) ? this.screen.entries.get(data.id) : undefined;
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
    this.screen.update(data.id as number, mutation, []);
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
      data: { ...data, id: this.screen.controlIdOf(data.id) as number },
    });
    return out;
  }
}

/** Converts a whole recording, or a piece of one that starts at a full snapshot. */
export function convertEvents(
  events: Iterable<WireframeEvent>,
  options: ConvertOptions = {},
): RrwebEvent[] {
  return new Converter(options).convertAll(events);
}
