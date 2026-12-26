import type { ReactNode } from "react";

import { formatBytes, formatDateTime, formatDuration } from "../lib/format.ts";
import type { RecordingMeta } from "../lib/types.ts";

export function Details({ recording }: { recording: RecordingMeta }) {
  const length =
    recording.firstEventAt !== null && recording.lastEventAt !== null
      ? recording.lastEventAt - recording.firstEventAt
      : 0;
  const rows: [string, ReactNode][] = [
    ["Recording ID", <span className="font-mono text-xs">{recording.id}</span>],
    [
      "First event",
      recording.firstEventAt === null
        ? "none"
        : formatDateTime(recording.firstEventAt),
    ],
    [
      "Last event",
      recording.lastEventAt === null
        ? "none"
        : formatDateTime(recording.lastEventAt),
    ],
    ["Length", formatDuration(length)],
    [
      "Events",
      `${recording.eventCount}, of which ${recording.fullSnapshots} full snapshots`,
    ],
    ["Size", formatBytes(recording.bytes)],
    [
      "Window",
      recording.viewport
        ? `${recording.viewport.width} × ${recording.viewport.height} points`
        : "unknown",
    ],
    [
      "Screens",
      recording.screens.length ? recording.screens.join(" → ") : "none",
    ],
    ["API key", recording.apiKey ?? "none sent"],
  ];
  return (
    <div className="min-h-0 flex-1 overflow-y-auto p-4 text-sm">
      <PropertyList rows={rows} />
      <h2 className="mt-6 text-xs font-medium uppercase tracking-wide text-slate-500">
        From the meta event
      </h2>
      <PropertyList
        rows={Object.entries(recording.rrmobile ?? {}).map(([key, value]) => [
          key,
          String(value),
        ])}
      />
      <h2 className="mt-6 text-xs font-medium uppercase tracking-wide text-slate-500">
        From the uploader
      </h2>
      <PropertyList
        rows={Object.entries(recording.recordingMeta).map(([key, value]) => [
          key,
          String(value),
        ])}
      />
    </div>
  );
}

function PropertyList({ rows }: { rows: [string, ReactNode][] }) {
  if (!rows.length)
    return <p className="mt-2 text-slate-400">Nothing was sent.</p>;
  return (
    <dl className="mt-2 divide-y divide-slate-100">
      {rows.map(([name, value]) => (
        <div key={name} className="flex gap-4 py-1.5">
          <dt className="w-32 shrink-0 text-slate-500">{name}</dt>
          <dd className="min-w-0 break-words">{value}</dd>
        </div>
      ))}
    </dl>
  );
}
