// A UI change: wireframes added, removed and changed.

import { isId, rrwebIdOf } from "../ids.ts";
import { applyAttributes, emptyMutation, list } from "./nodes.ts";
import type { Screen, ScrollPosition } from "./screen.ts";
import { borderWidthOf } from "../style/style.ts";
import { EventType, IncrementalSource } from "../types.ts";
import type { RrwebEvent, Wireframe, WireframeEvent } from "../types.ts";

/** Writes a UI change into the copy of the screen, and gives back what changed in the page. */
export function changeScreen(
  screen: Screen,
  event: WireframeEvent,
  warn: (message: string) => void,
): RrwebEvent[] {
  const data = event.data as {
    removes?: unknown;
    adds?: unknown;
    texts?: unknown;
    attributes?: unknown;
  };
  const out = emptyMutation();
  const scrolls: ScrollPosition[] = [];

  for (const remove of list<{ id?: unknown }>(data.removes)) {
    const entry = isId(remove?.id) ? screen.entries.get(remove.id) : undefined;
    if (!entry || entry.parentId === null) {
      warn(
        `A UI change removes wireframe ${String(remove?.id)}, which is not on the screen.`,
      );
      continue;
    }
    out.removes.push({
      parentId: rrwebIdOf(entry.parentId),
      id: rrwebIdOf(remove.id as number),
    });
    screen.forget(remove.id as number);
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
    warn("A UI change adds a wireframe without a valid id. It was left out.");
    return false;
  });
  const place = (add: Add, force: boolean): boolean => {
    const parent = isId(add.parentId)
      ? screen.entries.get(add.parentId)
      : undefined;
    if (!parent) {
      if (force)
        warn(
          `A UI change adds wireframe ${add.node?.id} to wireframe ${String(add.parentId)}, which is not on the screen. It was left out.`,
        );
      return force;
    }
    let nextId = isId(add.nextId) ? add.nextId : null;
    if (nextId !== null && !parent.children.includes(nextId)) {
      if (!force) return false;
      warn(
        `A UI change puts wireframe ${add.node?.id} before wireframe ${nextId}, which is not in the same parent. It was put last.`,
      );
      nextId = null;
    }
    screen.addWireframe(parent, add.node as Wireframe, nextId, out, scrolls);
    return true;
  };
  for (let before = -1; pending.length && pending.length !== before;) {
    before = pending.length;
    pending = pending.filter((add) => !place(add, false));
  }
  pending.forEach((add) => place(add, true));

  const dirty = new Set<number>();
  for (const change of list<{ id?: unknown; value?: unknown }>(data.texts)) {
    const entry = isId(change?.id) ? screen.entries.get(change.id) : undefined;
    if (!entry) {
      warn(
        `A UI change sets the text of wireframe ${String(change?.id)}, which is not on the screen.`,
      );
      continue;
    }
    entry.wireframe.text = typeof change.value === "string" ? change.value : "";
    dirty.add(change.id as number);
  }
  for (const change of list<{ id?: unknown; attributes?: unknown }>(
    data.attributes,
  )) {
    const entry = isId(change?.id) ? screen.entries.get(change.id) : undefined;
    if (!entry) {
      warn(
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
  for (const id of dirty) screen.update(id, out, scrolls);

  return [{ ...event, data: out }, ...scrollEvents(scrolls, event.timestamp)];
}

function scrollEvents(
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
