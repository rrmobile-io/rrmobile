import { isReceiving } from "../lib/live.ts";
import type { RecordingMeta } from "../lib/types.ts";

export function StatusBadge({ recording }: { recording: RecordingMeta }) {
  if (recording.closed) {
    return (
      <span className="rounded-full bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-600">
        closed
      </span>
    );
  }
  if (isReceiving(recording)) {
    return (
      <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-100 px-2 py-0.5 text-xs font-medium text-emerald-800">
        <span className="size-1.5 animate-pulse rounded-full bg-emerald-500" />
        receiving
      </span>
    );
  }
  return (
    <span className="rounded-full bg-sky-100 px-2 py-0.5 text-xs font-medium text-sky-800">
      open
    </span>
  );
}
