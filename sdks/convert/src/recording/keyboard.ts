// The phone's keyboard in the replay (feature spec 017).
//
// An SDK records when the keyboard opens and closes, how high it is, and which
// input has the focus. This keeps those three, and writes one element over the
// screen for them. The element is no wireframe, so no event of a recording can
// name it.

import { KEYBOARD_ID, rrwebIdOf } from "../ids.ts";
import { keyboardPicture, pictureUrl } from "../render/keyboard.ts";
import { enterKeyFor, hasLetters, layoutFor } from "../render/keyboard-keys.ts";
import type { InputKeys, KeyboardLook } from "../render/keyboard-keys.ts";
import { lettersFor } from "../render/keyboard-letters.ts";
import { isNumber } from "../style/css.ts";
import { EventType, IncrementalSource, MouseInteractions } from "../types.ts";
import type { ElementNode, RrwebEvent, WireframeEvent } from "../types.ts";
import { emptyMutation } from "./nodes.ts";
import type { Screen } from "./screen.ts";

export const KEYBOARD_PLUGIN = "rrmobile/keyboard@1";

/** What is drawn: `key` tells two drawings apart, and `rootId` is the wireframe whose element holds it. */
interface Drawn {
  key: string;
  rootId: number;
}

export class Keyboard {
  private look: KeyboardLook | null = null;
  /** 0 while the keyboard is closed. */
  private height = 0;
  /** The language the last keyboard event named. Unknown again after one that names none. */
  private language: unknown;
  /** The input the last focus event named, and what it says of its keys, which outlives the input until the next full snapshot. */
  private focused: { id: unknown; keys?: InputKeys } | null = null;
  private drawn: Drawn | null = null;
  private readonly screen: Screen;

  constructor(screen: Screen) {
    this.screen = screen;
  }

  /** Reads what an event says about the keyboard, the focus or the phone. */
  read(event: WireframeEvent): void {
    const data = event.data as Record<string, unknown> | null;
    if (!data || typeof data !== "object") return;
    switch (event.type) {
      case EventType.Meta: {
        const info = data.rrmobile as
          { os?: unknown; platform?: unknown } | undefined;
        const system = info?.os ?? info?.platform;
        this.look = system === "android" || system === "ios" ? system : null;
        break;
      }
      case EventType.FullSnapshot:
        if (this.focused && !this.focusedInput()) this.focused = null;
        break;
      case EventType.Plugin: {
        if (data.plugin !== KEYBOARD_PLUGIN) break;
        const payload = data.payload as
          | { visible?: unknown; height?: unknown; language?: unknown }
          | null
          | undefined;
        this.height =
          payload?.visible === true && isNumber(payload.height)
            ? Math.max(0, payload.height)
            : 0;
        this.language = payload?.language;
        break;
      }
      case EventType.IncrementalSnapshot:
        if (isFocus(data)) this.focused = { id: data.id };
        break;
    }
    const input = this.focusedInput();
    if (this.focused && input) {
      const { inputType, keyboard, enterKey } = input;
      this.focused.keys = { inputType, keyboard, enterKey };
    }
  }

  /** The keyboard's element for a full snapshot, or null while it is closed. */
  element(): ElementNode | null {
    const wanted = this.wanted();
    this.drawn = wanted;
    return wanted && this.node();
  }

  /** What has to change in the page after an event, if anything: the keyboard comes, goes or looks different. */
  changes(timestamp: number): RrwebEvent[] {
    const wanted = this.wanted();
    const { drawn } = this;
    if (wanted?.key === drawn?.key) return [];
    this.drawn = wanted;
    const data = emptyMutation();
    if (!wanted) {
      data.removes.push({
        parentId: rrwebIdOf((drawn as Drawn).rootId),
        id: KEYBOARD_ID,
      });
    } else {
      const node = this.node();
      if (drawn)
        data.attributes.push({
          id: KEYBOARD_ID,
          attributes: { style: node.attributes.style as string },
        });
      else
        data.adds.push({
          parentId: rrwebIdOf(wanted.rootId),
          nextId: null,
          node,
        });
    }
    return [{ type: EventType.IncrementalSnapshot, data, timestamp }];
  }

  private focusedInput() {
    const id = this.focused?.id;
    const wireframe =
      typeof id === "number"
        ? this.screen.entries.get(id)?.wireframe
        : undefined;
    return wireframe?.type === "input" ? wireframe : undefined;
  }

  private wanted(): Drawn | null {
    const size = this.size();
    if (!size) return null;
    return {
      key: JSON.stringify([
        this.look,
        this.layout(),
        this.enterKey(),
        size.width,
        size.height,
        this.letters()?.rows,
      ]),
      rootId: size.rootId,
    };
  }

  private layout() {
    return layoutFor(this.focused?.keys, this.height);
  }

  private enterKey() {
    return enterKeyFor(this.focused?.keys, this.layout());
  }

  /** The letters on the keys, or null for blank ones and for a layout that has no letter keys. */
  private letters() {
    return hasLetters(this.layout())
      ? lettersFor(this.look, this.language)
      : null;
  }

  /** The keyboard is as wide as the window, and no higher. Null when there is none to draw. */
  private size() {
    const root = this.screen.root;
    if (!root || !this.height) return null;
    const { id, width, height } = root;
    if (!isNumber(width) || !isNumber(height)) return null;
    if (width <= 0 || height <= 0) return null;
    return { rootId: id, width, height: Math.min(this.height, height) };
  }

  private node(): ElementNode {
    const { width, height } = this.size() as { width: number; height: number };
    const picture = keyboardPicture(
      this.look,
      this.layout(),
      width,
      height,
      this.letters(),
      this.enterKey(),
    );
    return {
      type: 2,
      id: KEYBOARD_ID,
      tagName: "div",
      attributes: {
        class: "rrm-keyboard",
        style: `height: ${height}px; background-image: ${pictureUrl(picture)};`,
      },
      childNodes: [],
    };
  }
}

const isFocus = (data: Record<string, unknown>): boolean =>
  data.source === IncrementalSource.MouseInteraction &&
  data.type === MouseInteractions.Focus;
