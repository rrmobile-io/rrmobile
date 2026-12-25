// Touches, and the pointer of a mouse.

import { isNumber } from "../style/css.ts";
import { list } from "./nodes.ts";
import type { Screen } from "./screen.ts";
import { EventType, IncrementalSource, MouseInteractions } from "../types.ts";
import type { RrwebEvent, WireframeEvent } from "../types.ts";

/** A tap: a finger that comes up this soon and this close to where it went down. */
const TAP_MAX_MS = 500;
/** rrweb's `PointerTypes.Mouse`. */
const POINTER_MOUSE = 0;
const TAP_MAX_DISTANCE = 10;

export class Pointer {
  private touchStart: { x: number; y: number; timestamp: number } | null = null;
  private readonly screen: Screen;
  private readonly warn: (message: string) => void;

  constructor(screen: Screen, warn: (message: string) => void) {
    this.screen = screen;
    this.warn = warn;
  }

  interaction(event: WireframeEvent): RrwebEvent[] {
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
    const id = isFocus
      ? this.screen.controlIdOf(data.id)
      : this.screen.elementIdOf(data.id);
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

  touchMove(event: WireframeEvent): RrwebEvent[] {
    const data = event.data as { positions?: unknown };
    const positions: Record<string, unknown>[] = [];
    for (const position of list<{ id?: unknown; pointerId?: number }>(
      data.positions,
    )) {
      if (!position || typeof position !== "object") continue;
      const { pointerId, ...rest } = position;
      if (isNumber(pointerId) && pointerId !== 0) continue;
      const id = this.screen.elementIdOf(rest.id);
      if (id === null) continue;
      positions.push({ ...rest, id });
    }
    if (!positions.length) return [];
    return [{ ...event, data: { ...data, positions } }];
  }
}
