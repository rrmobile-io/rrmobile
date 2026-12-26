// How the admin UI writes times, sizes and event names.

import type { RecordedEvent } from "./types.ts";

export function formatDuration(milliseconds: number): string {
  const seconds = Math.max(0, Math.round(milliseconds / 1000));
  const h = Math.floor(seconds / 3600);
  const m = Math.floor((seconds % 3600) / 60);
  const s = seconds % 60;
  if (h) return `${h}h ${String(m).padStart(2, "0")}m`;
  if (m) return `${m}m ${String(s).padStart(2, "0")}s`;
  return `${s}s`;
}

export function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} kB`;
  return `${(bytes / 1024 / 1024).toFixed(1)} MB`;
}

// A fixed locale and time zone handling on the client only, so the server and
// the browser never disagree about a rendered date.
const dateTime = new Intl.DateTimeFormat("en-GB", {
  day: "2-digit",
  month: "short",
  year: "numeric",
  hour: "2-digit",
  minute: "2-digit",
  second: "2-digit",
});

export const formatDateTime = (timestamp: number): string =>
  dateTime.format(new Date(timestamp));

/** Time since the start of the recording, as m:ss.mmm. */
export function formatOffset(milliseconds: number): string {
  const ms = Math.max(0, Math.round(milliseconds));
  const minutes = Math.floor(ms / 60000);
  const seconds = Math.floor((ms % 60000) / 1000);
  return `${minutes}:${String(seconds).padStart(2, "0")}.${String(ms % 1000).padStart(3, "0")}`;
}

const SOURCES: Record<number, string> = {
  0: "UI change",
  1: "Mouse move",
  2: "Touch interaction",
  3: "Scroll",
  4: "Viewport resize",
  5: "Input",
  6: "Touch move",
};

const INTERACTIONS: Record<number, string> = {
  2: "Click",
  5: "Focus",
  6: "Blur",
  7: "Touch start",
  9: "Touch end",
  10: "Touch cancel",
};

export type EventKind =
  | "meta"
  | "snapshot"
  | "change"
  | "touch"
  | "scroll"
  | "input"
  | "custom"
  | "plugin"
  | "other";

export interface EventLabel {
  kind: EventKind;
  name: string;
  detail: string;
}

const count = (value: unknown): number =>
  Array.isArray(value) ? value.length : 0;

/** A short name and one line of detail for an event, wireframe-format or rrweb. */
export function describeEvent(event: RecordedEvent): EventLabel {
  const data = (
    typeof event.data === "object" && event.data !== null ? event.data : {}
  ) as Record<string, unknown>;
  switch (event.type) {
    case 4:
      return {
        kind: "meta",
        name: "Meta",
        detail: `${String(data.href ?? "")} · ${String(data.width)}×${String(data.height)}`,
      };
    case 2:
      return { kind: "snapshot", name: "Full snapshot", detail: "" };
    case 5:
      return { kind: "custom", name: "Custom", detail: String(data.tag ?? "") };
    case 8:
      return {
        kind: "custom",
        name: "Annotation",
        detail: [data.type, data.text].filter(Boolean).join(": "),
      };
    case 6:
      return {
        kind: "plugin",
        name: "Plugin",
        detail: `${String(data.plugin ?? "")} ${JSON.stringify(data.payload ?? "")}`,
      };
    case 3: {
      const source = data.source as number;
      const name = SOURCES[source] ?? `Incremental (source ${String(source)})`;
      if (source === 0) {
        const parts = [
          count(data.adds) && `${count(data.adds)} added`,
          count(data.removes) && `${count(data.removes)} removed`,
          count(data.texts) && `${count(data.texts)} texts`,
          count(data.attributes) && `${count(data.attributes)} changed`,
        ].filter(Boolean);
        return { kind: "change", name, detail: parts.join(", ") };
      }
      if (source === 2) {
        const interaction =
          INTERACTIONS[data.type as number] ??
          `interaction ${String(data.type)}`;
        const at =
          typeof data.x === "number"
            ? ` at ${Math.round(data.x)}, ${Math.round(data.y as number)}`
            : "";
        return {
          kind: "touch",
          name: interaction,
          detail: `on ${String(data.id)}${at}`,
        };
      }
      if (source === 6 || source === 1)
        return {
          kind: "touch",
          name,
          detail: `${count(data.positions)} positions`,
        };
      if (source === 3)
        return {
          kind: "scroll",
          name,
          detail: `${String(data.id)} to ${String(data.x)}, ${String(data.y)}`,
        };
      if (source === 5)
        return {
          kind: "input",
          name,
          detail: `${String(data.id)}: ${JSON.stringify(data.text)}${data.isChecked ? " ✓" : ""}`,
        };
      if (source === 4)
        return {
          kind: "other",
          name,
          detail: `${String(data.width)}×${String(data.height)}`,
        };
      return { kind: "other", name, detail: "" };
    }
    default:
      return { kind: "other", name: `Type ${event.type}`, detail: "" };
  }
}
