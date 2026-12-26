import { Link, createFileRoute, useRouter } from "@tanstack/react-router";
import { ChevronRight, Inbox } from "lucide-react";
import { useEffect, useSyncExternalStore } from "react";

import { StatusBadge } from "../components/StatusBadge.tsx";
import { formatBytes, formatDateTime, formatDuration } from "../lib/format.ts";
import { fetchRecordings } from "../lib/recordings.ts";
import type { RecordingMeta } from "../lib/types.ts";

const REFRESH_MS = 3000;

export const Route = createFileRoute("/")({
  loader: () => fetchRecordings(),
  component: RecordingsPage,
});

function RecordingsPage() {
  const recordings = Route.useLoaderData();
  const router = useRouter();

  // New recordings and new events show up without a reload.
  useEffect(() => {
    const timer = setInterval(() => {
      if (document.visibilityState === "visible") void router.invalidate();
    }, REFRESH_MS);
    return () => clearInterval(timer);
  }, [router]);

  return (
    <div>
      <div className="flex items-baseline justify-between">
        <h1 className="text-xl font-semibold tracking-tight">Recordings</h1>
        <p className="text-sm text-slate-500">
          {recordings.length}{" "}
          {recordings.length === 1 ? "recording" : "recordings"} · refreshes by
          itself
        </p>
      </div>
      {recordings.length ? (
        <RecordingsTable recordings={recordings} />
      ) : (
        <EmptyState />
      )}
    </div>
  );
}

function RecordingsTable({ recordings }: { recordings: RecordingMeta[] }) {
  return (
    <div className="mt-4 overflow-hidden rounded-xl border border-slate-200 bg-white shadow-sm">
      <table className="w-full text-left text-sm">
        <thead className="border-b border-slate-200 bg-slate-50 text-xs uppercase tracking-wide text-slate-500">
          <tr>
            <th className="px-4 py-2.5 font-medium">Started</th>
            <th className="px-4 py-2.5 font-medium">App</th>
            <th className="px-4 py-2.5 font-medium">Screens</th>
            <th className="px-4 py-2.5 text-right font-medium">Length</th>
            <th className="px-4 py-2.5 text-right font-medium">Events</th>
            <th className="px-4 py-2.5 text-right font-medium">Size</th>
            <th className="px-4 py-2.5 font-medium">State</th>
            <th className="w-8" />
          </tr>
        </thead>
        <tbody className="divide-y divide-slate-100">
          {recordings.map((recording) => (
            <RecordingRow key={recording.id} recording={recording} />
          ))}
        </tbody>
      </table>
    </div>
  );
}

function RecordingRow({ recording }: { recording: RecordingMeta }) {
  const info = recording.rrmobile ?? {};
  const started = recording.firstEventAt ?? recording.createdAt;
  const length =
    recording.firstEventAt !== null && recording.lastEventAt !== null
      ? recording.lastEventAt - recording.firstEventAt
      : 0;
  const platform = [info.platform, info.toolkit].filter(Boolean).join(" · ");
  const version = [
    info.appVersion && `app ${String(info.appVersion)}`,
    info.osVersion && `OS ${String(info.osVersion)}`,
  ]
    .filter(Boolean)
    .join(" · ");
  const screens = recording.screens;
  return (
    <tr className="group relative hover:bg-indigo-50/40">
      <td className="px-4 py-3">
        <Link
          to="/sessions/$recordingId"
          params={{ recordingId: recording.id }}
          className="font-medium text-slate-900 after:absolute after:inset-0"
        >
          {formatDateTime(started)}
        </Link>
        <div className="max-w-[16rem] truncate font-mono text-xs text-slate-400">
          {recording.id}
        </div>
      </td>
      <td className="px-4 py-3">
        <div>{platform || <span className="text-slate-400">unknown</span>}</div>
        {version && <div className="text-xs text-slate-500">{version}</div>}
      </td>
      <td className="px-4 py-3 text-slate-600">
        {screens.length ? (
          <span title={screens.join(" → ")}>
            {screens.slice(0, 3).join(" → ")}
            {screens.length > 3 && ` +${screens.length - 3}`}
          </span>
        ) : (
          <span className="text-slate-400">none</span>
        )}
      </td>
      <td className="px-4 py-3 text-right tabular-nums">
        {formatDuration(length)}
      </td>
      <td className="px-4 py-3 text-right tabular-nums">
        {recording.eventCount}
      </td>
      <td className="px-4 py-3 text-right tabular-nums text-slate-600">
        {formatBytes(recording.bytes)}
      </td>
      <td className="px-4 py-3">
        <StatusBadge recording={recording} />
      </td>
      <td className="pr-3 text-slate-300 group-hover:text-indigo-500">
        <ChevronRight className="size-4" aria-hidden />
      </td>
    </tr>
  );
}

const neverChanges = () => () => undefined;

function EmptyState() {
  // The address is only known in the browser, so it is filled in after the page loads.
  const origin = useSyncExternalStore(
    neverChanges,
    () => window.location.origin,
    () => "http://localhost:4100",
  );
  return (
    <div className="mt-4 rounded-xl border border-dashed border-slate-300 bg-white px-8 py-12 text-center">
      <Inbox className="mx-auto size-8 text-slate-400" aria-hidden />
      <p className="mt-3 font-medium">No recordings yet</p>
      <p className="mx-auto mt-1 max-w-xl text-sm text-slate-500">
        Give the uploader of your app the options below. A recording appears
        here as soon as its first events arrive.
      </p>
      <pre className="mx-auto mt-5 inline-block rounded-lg bg-slate-900 px-4 py-3 text-left font-mono text-xs leading-relaxed text-slate-100">
        {`serverUrl     ${origin}/recordings/{recordingId}/events/ws\npublicApiKey  local`}
      </pre>
      <p className="mt-5 text-sm text-slate-500">
        To see a replay without an app,{" "}
        {import.meta.env.DEV ? (
          <>
            run <Code>pnpm --filter collector-service sample</Code>
          </>
        ) : (
          <>
            start <Code>local-replay</Code> with <Code>--sample</Code>
          </>
        )}
      </p>
    </div>
  );
}

function Code({ children }: { children: string }) {
  return (
    <code className="rounded bg-slate-100 px-1.5 py-0.5 font-mono text-xs text-slate-800">
      {children}
    </code>
  );
}
