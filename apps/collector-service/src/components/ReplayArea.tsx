import { AlertTriangle, Loader2 } from "lucide-react";
import type { RefObject } from "react";

import type { RecordingMeta, Replay } from "../lib/types.ts";
import { Player } from "./Player.tsx";
import type { PlayerControls } from "./Player.tsx";

export function ReplayArea({
  replay,
  failure,
  recording,
  controls,
}: {
  replay: Replay | null;
  failure: string | null;
  recording: RecordingMeta;
  controls: RefObject<PlayerControls | null>;
}) {
  if (failure)
    return <Notice title="The recording could not be loaded" text={failure} />;
  if (!replay) {
    return (
      <p className="flex items-center gap-2 text-sm text-slate-500">
        <Loader2 className="size-4 animate-spin" aria-hidden />
        Converting the recording
      </p>
    );
  }
  if (replay.error)
    return (
      <Notice
        title="The converter refused this recording"
        text={replay.error}
      />
    );
  const hasSnapshot = replay.events.some((event) => event.type === 2);
  if (!hasSnapshot || replay.events.length < 2) {
    return (
      <Notice
        title="Nothing to replay yet"
        text="A replay needs a meta event, a full snapshot and at least one more event. The events that did arrive are in the list."
      />
    );
  }
  return (
    <Player
      events={replay.events}
      viewport={recording.viewport}
      controls={controls}
    />
  );
}

function Notice({ title, text }: { title: string; text: string }) {
  return (
    <div className="max-w-xs px-4 text-center">
      <AlertTriangle className="mx-auto size-6 text-amber-500" aria-hidden />
      <p className="mt-2 font-medium">{title}</p>
      <p className="mt-1 text-sm text-slate-500">{text}</p>
    </div>
  );
}
