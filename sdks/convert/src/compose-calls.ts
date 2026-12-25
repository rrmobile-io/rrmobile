// The Compose guest for what the app's calls add to the recording.

import type { ComposeGuest, ComposeGuestOptions } from "./compose-guest.ts";
import { MAX_FAILURES, put, screenEvent, screenOf } from "./compose-hub.ts";
import type { Hub } from "./compose-hub.ts";
import { EventType } from "./types.ts";

/**
 * The guest that stands for no canvas: what the SDK's calls add to the
 * recording, whichever canvas the app shows. It converts nothing and holds no
 * node ID.
 */
export function guestOfCalls(
  shared: Hub,
  options: ComposeGuestOptions,
  report: (error: unknown) => void,
): ComposeGuest {
  let gone = false;
  let failures = 0;
  let screen: string | null = null;

  const joined = (now: boolean) => {
    try {
      options.onJoined?.(now);
    } catch (error) {
      report(error);
    }
  };
  const onHub = (what: "link" | "snapshot") => {
    if (gone || what !== "link") return;
    // A new start of rrweb is told the screen's name again.
    screen = null;
    joined(shared.link !== null);
  };
  const leave = () => {
    if (gone) return;
    gone = true;
    const index = shared.listeners.indexOf(onHub);
    if (index !== -1) shared.listeners.splice(index, 1);
  };
  shared.listeners.push(onHub);
  if (shared.link) joined(true);

  return {
    get isJoined() {
      return !gone && shared.link !== null;
    },
    push(event) {
      const link = shared.link;
      if (gone || !link || !event || typeof event !== "object") return;
      try {
        switch (event.type) {
          case EventType.Meta: {
            const name = screenOf(event);
            if (name === null || name === screen) break;
            screen = name;
            put(link, screenEvent(name, event.timestamp));
            break;
          }
          case EventType.Custom:
          case EventType.Plugin:
          case EventType.Annotation:
            put(link, {
              type: event.type,
              data: event.data,
              timestamp: event.timestamp,
            });
            break;
          default:
          // What names a node belongs to a canvas, and has no place here.
        }
        failures = 0;
      } catch (error) {
        failures += 1;
        report(error);
        if (failures >= MAX_FAILURES) leave();
      }
    },
    leave,
  };
}
