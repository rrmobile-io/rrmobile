import type { RecordingMeta } from '../lib/types.ts'

/** A recording counts as live when events arrived in the last half minute and it was not closed. */
const LIVE_MS = 30_000

export function StatusBadge({ recording }: { recording: RecordingMeta }) {
  if (recording.closed) {
    return <span className="rounded-full bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-600">closed</span>
  }
  if (Date.now() - recording.updatedAt < LIVE_MS) {
    return (
      <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-100 px-2 py-0.5 text-xs font-medium text-emerald-800">
        <span className="size-1.5 animate-pulse rounded-full bg-emerald-500" />
        receiving
      </span>
    )
  }
  return <span className="rounded-full bg-sky-100 px-2 py-0.5 text-xs font-medium text-sky-800">open</span>
}
