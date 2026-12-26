import {
  Link,
  createFileRoute,
  notFound,
  useRouter,
} from "@tanstack/react-router";
import {
  AlertTriangle,
  ArrowLeft,
  Braces,
  Loader2,
  Radio,
  Trash2,
} from "lucide-react";
import { useEffect, useRef, useState } from "react";
import type { ReactNode } from "react";

import { EventList } from "../../components/EventList.tsx";
import { LivePlayer } from "../../components/LivePlayer.tsx";
import { playerSize } from "../../components/Player.tsx";
import type { PlayerControls } from "../../components/Player.tsx";
import { Details } from "../../components/RecordingDetails.tsx";
import { ReplayArea } from "../../components/ReplayArea.tsx";
import { StatusBadge } from "../../components/StatusBadge.tsx";
import { formatDateTime } from "../../lib/format.ts";
import { isReceiving } from "../../lib/live.ts";
import {
  fetchRecording,
  fetchSessionEvents,
  removeRecording,
} from "../../lib/recordings.ts";
import type {
  RecordedEvent,
  RecordingMeta,
  Replay,
  SessionEvents,
} from "../../lib/types.ts";

export const Route = createFileRoute("/sessions/$recordingId")({
  loader: async ({ params }) => {
    const recording = await fetchRecording({ data: params.recordingId });
    if (!recording) throw notFound();
    return recording;
  },
  head: ({ loaderData }) => ({
    meta: [
      {
        title: `${loaderData?.screens[0] ?? "Recording"} · rrmobile local replay`,
      },
    ],
  }),
  component: SessionPage,
});

type Tab = "wireframe" | "rrweb" | "details";
type Mode = "replay" | "live";

function SessionPage() {
  const recording = Route.useLoaderData();
  // Another recording starts the page afresh.
  return <Session key={recording.id} recording={recording} />;
}

function Session({ recording }: { recording: RecordingMeta }) {
  const router = useRouter();
  const controls = useRef<PlayerControls | null>(null);
  const [replay, setReplay] = useState<Replay | null>(null);
  const [wireframeEvents, setWireframeEvents] = useState<
    RecordedEvent[] | null
  >(null);
  const [failure, setFailure] = useState<string | null>(null);
  const [tab, setTab] = useState<Tab>("wireframe");
  // A recording that is receiving opens in its live view.
  const [mode, setMode] = useState<Mode>(() =>
    isReceiving(recording) ? "live" : "replay",
  );

  // The events can be large, so they are fetched in the browser and kept out of the page's HTML.
  useEffect(() => {
    let cancelled = false;
    fetchSessionEvents({ data: recording.id })
      .then((json) => {
        if (cancelled) return;
        const events =
          json === null ? null : (JSON.parse(json) as SessionEvents);
        setReplay(
          events?.replay ?? {
            events: [],
            warnings: [],
            error: "The recording was deleted.",
          },
        );
        setWireframeEvents(events?.wireframe ?? []);
      })
      .catch((error: unknown) => {
        if (!cancelled)
          setFailure(error instanceof Error ? error.message : String(error));
      });
    return () => {
      cancelled = true;
    };
  }, [recording.id]);

  const remove = async () => {
    if (
      !window.confirm(
        "Delete this recording? Its events are removed from disk.",
      )
    )
      return;
    await removeRecording({ data: recording.id });
    await router.navigate({ to: "/" });
  };

  const size = playerSize(recording.viewport);
  const startedAt = replay?.events[0]?.timestamp ?? recording.firstEventAt ?? 0;
  const listed = tab === "rrweb" ? (replay?.events ?? null) : wireframeEvents;

  return (
    <div>
      <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
        <Link
          to="/"
          className="inline-flex items-center gap-1 text-sm text-slate-500 hover:text-slate-900"
        >
          <ArrowLeft className="size-4" aria-hidden />
          Recordings
        </Link>
        <h1 className="text-xl font-semibold tracking-tight">
          {formatDateTime(recording.firstEventAt ?? recording.createdAt)}
        </h1>
        <StatusBadge recording={recording} />
        <div className="ml-auto flex items-center gap-2">
          <JsonLink href={`/api/recordings/${recording.id}/events`}>
            Wireframe JSON
          </JsonLink>
          <JsonLink
            href={`/api/recordings/${recording.id}/events?format=rrweb`}
          >
            rrweb JSON
          </JsonLink>
          <button
            type="button"
            onClick={() => void remove()}
            className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-sm text-rose-700 hover:border-rose-300 hover:bg-rose-50"
          >
            <Trash2 className="size-4" aria-hidden />
            Delete
          </button>
        </div>
      </div>
      <p className="mt-1 font-mono text-xs text-slate-400">{recording.id}</p>

      <div className="mt-6 flex flex-col items-start gap-6 lg:flex-row">
        <section className="shrink-0 rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
          <div
            className="mb-3 flex gap-1 rounded-lg bg-slate-100 p-1 text-sm"
            role="tablist"
            aria-label="How the recording is shown"
          >
            <ModeButton
              active={mode === "replay"}
              onClick={() => setMode("replay")}
            >
              Replay
            </ModeButton>
            <ModeButton
              active={mode === "live"}
              onClick={() => setMode("live")}
            >
              <Radio className="size-4" aria-hidden />
              Live
            </ModeButton>
          </div>
          <div
            style={{ width: size.width, minHeight: size.height + 80 }}
            className="flex items-center justify-center"
          >
            {mode === "live" ? (
              <LivePlayer
                recordingId={recording.id}
                viewport={recording.viewport}
              />
            ) : (
              <ReplayArea
                replay={replay}
                failure={failure}
                recording={recording}
                controls={controls}
              />
            )}
          </div>
          {mode === "live" && (
            <p
              className="mt-2 max-w-xs text-xs text-slate-400"
              style={{ maxWidth: size.width }}
            >
              The lists beside this view show what had arrived when the page was
              opened.
            </p>
          )}
        </section>

        <section className="flex h-[46rem] w-full min-w-0 flex-col overflow-hidden rounded-xl border border-slate-200 bg-white shadow-sm">
          <div className="flex shrink-0 gap-1 border-b border-slate-200 px-2 pt-2 text-sm">
            <TabButton
              active={tab === "wireframe"}
              onClick={() => setTab("wireframe")}
            >
              Wireframe events
              {wireframeEvents && ` (${wireframeEvents.length})`}
            </TabButton>
            <TabButton active={tab === "rrweb"} onClick={() => setTab("rrweb")}>
              rrweb events
              {replay && !replay.error && ` (${replay.events.length})`}
            </TabButton>
            <TabButton
              active={tab === "details"}
              onClick={() => setTab("details")}
            >
              Details
            </TabButton>
          </div>
          {replay && replay.warnings.length > 0 && tab !== "details" && (
            <Warnings replay={replay} />
          )}
          {tab === "details" ? (
            <Details recording={recording} />
          ) : listed ? (
            <EventList
              key={tab}
              events={listed}
              startedAt={startedAt}
              onSelect={(offset) => controls.current?.goto(offset + 1)}
            />
          ) : (
            <p className="flex items-center gap-2 px-4 py-6 text-sm text-slate-500">
              <Loader2 className="size-4 animate-spin" aria-hidden />
              Loading the events
            </p>
          )}
        </section>
      </div>
    </div>
  );
}

function Warnings({ replay }: { replay: Replay }) {
  const [open, setOpen] = useState(false);
  return (
    <div className="shrink-0 border-b border-amber-200 bg-amber-50 px-4 py-2 text-sm text-amber-900">
      <button
        type="button"
        onClick={() => setOpen(!open)}
        className="flex items-center gap-2 font-medium"
      >
        <AlertTriangle className="size-4" aria-hidden />
        The converter had {replay.warnings.length}{" "}
        {replay.warnings.length === 1 ? "warning" : "warnings"}
        <span className="font-normal underline">{open ? "hide" : "show"}</span>
      </button>
      {open && (
        <ul className="mt-2 max-h-40 list-disc space-y-1 overflow-y-auto pl-5 text-xs">
          {replay.warnings.map((warning, index) => (
            <li key={index}>{warning.message}</li>
          ))}
        </ul>
      )}
    </div>
  );
}

function ModeButton({
  active,
  onClick,
  children,
}: {
  active: boolean;
  onClick: () => void;
  children: ReactNode;
}) {
  return (
    <button
      type="button"
      role="tab"
      aria-selected={active}
      onClick={onClick}
      className={`inline-flex flex-1 items-center justify-center gap-1.5 rounded-md px-3 py-1 font-medium ${
        active
          ? "bg-white text-slate-900 shadow-sm"
          : "text-slate-500 hover:text-slate-900"
      }`}
    >
      {children}
    </button>
  );
}

function TabButton({
  active,
  onClick,
  children,
}: {
  active: boolean;
  onClick: () => void;
  children: ReactNode;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={`-mb-px rounded-t-lg border-b-2 px-3 py-2 font-medium ${
        active
          ? "border-indigo-600 text-indigo-700"
          : "border-transparent text-slate-500 hover:text-slate-900"
      }`}
    >
      {children}
    </button>
  );
}

function JsonLink({ href, children }: { href: string; children: ReactNode }) {
  return (
    <a
      href={href}
      target="_blank"
      rel="noreferrer"
      className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-sm text-slate-700 hover:border-slate-300 hover:bg-slate-50"
    >
      <Braces className="size-4" aria-hidden />
      {children}
    </a>
  );
}
