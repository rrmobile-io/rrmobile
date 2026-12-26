import { useMemo, useState } from "react";

import { describeEvent, formatOffset } from "../lib/format.ts";
import type { EventKind } from "../lib/format.ts";
import type { RecordedEvent } from "../lib/types.ts";

const MAX_ROWS = 2000;
const MAX_JSON_CHARS = 200_000;

const DOT: Record<EventKind, string> = {
  meta: "bg-violet-500",
  snapshot: "bg-indigo-500",
  change: "bg-sky-500",
  touch: "bg-rose-500",
  scroll: "bg-amber-500",
  input: "bg-emerald-500",
  custom: "bg-fuchsia-500",
  plugin: "bg-slate-500",
  other: "bg-slate-300",
};

export function EventList({
  events,
  startedAt,
  onSelect,
}: {
  events: RecordedEvent[];
  /** The timestamp the offsets are counted from. */
  startedAt: number;
  onSelect: (offset: number) => void;
}) {
  const [selected, setSelected] = useState<number | null>(null);
  const rows = useMemo(
    () => events.slice(0, MAX_ROWS).map((event) => describeEvent(event)),
    [events],
  );
  const chosen = selected === null ? undefined : events[selected];
  const json = useMemo(() => {
    if (!chosen) return "";
    const text = JSON.stringify(chosen, null, 2);
    return text.length > MAX_JSON_CHARS
      ? `${text.slice(0, MAX_JSON_CHARS)}\n… cut short`
      : text;
  }, [chosen]);

  if (!events.length)
    return <p className="px-4 py-6 text-sm text-slate-500">No events.</p>;

  return (
    <div className="flex min-h-0 flex-1 flex-col">
      <ol className="min-h-0 flex-1 overflow-y-auto text-sm">
        {rows.map((row, index) => {
          const event = events[index] as RecordedEvent;
          const offset = event.timestamp - startedAt;
          return (
            <li key={index}>
              <button
                type="button"
                onClick={() => {
                  setSelected(index);
                  onSelect(offset);
                }}
                className={`flex w-full items-baseline gap-3 px-4 py-1.5 text-left hover:bg-slate-50 ${
                  selected === index ? "bg-indigo-50 hover:bg-indigo-50" : ""
                }`}
              >
                <span className="w-16 shrink-0 font-mono text-xs tabular-nums text-slate-400">
                  {formatOffset(offset)}
                </span>
                <span
                  className={`size-2 shrink-0 translate-y-[-1px] rounded-full ${DOT[row.kind]}`}
                  aria-hidden
                />
                <span className="shrink-0 font-medium">{row.name}</span>
                <span className="truncate text-slate-500">{row.detail}</span>
              </button>
            </li>
          );
        })}
        {events.length > MAX_ROWS && (
          <li className="px-4 py-2 text-xs text-slate-500">
            Showing the first {MAX_ROWS} of {events.length} events. The JSON
            links hold all of them.
          </li>
        )}
      </ol>
      {chosen && (
        <pre className="max-h-64 shrink-0 overflow-auto border-t border-slate-200 bg-slate-900 p-3 font-mono text-xs leading-relaxed text-slate-100">
          {json}
        </pre>
      )}
    </div>
  );
}
