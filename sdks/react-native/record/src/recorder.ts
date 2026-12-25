// The recorder's calls (specs/api/recorder.md, and specs/platforms/react-native.md, "Recording").

import { nativeRecorder } from "./native/module";
import { nativeRecordOptions, payloadJSON } from "./options";
import { begin, end, observe, report, type Session } from "./session";
import type { Annotation, JSONValue, RecordOptions } from "./types";

let active: Session | null = null;

/** Starts a recording and returns the function that stops it. */
export function record(options: RecordOptions): () => void {
  const errorHandler =
    typeof options?.errorHandler === "function"
      ? options.errorHandler
      : undefined;
  if (!options || typeof options.emit !== "function") {
    report(
      errorHandler,
      "record needs an emit function, so nothing is recorded.",
    );
    return () => {};
  }
  if (active) {
    // One recording at a time (specs/api/recorder.md, "Starting", rule 3).
    report(
      errorHandler,
      "A recording is already active, so this one does not start.",
    );
    return () => {};
  }
  const native = nativeRecorder();
  if (!native) return () => {};

  const emit = options.emit;
  const session = begin(
    (event, isCheckout) => emit(event, isCheckout),
    errorHandler,
  );
  const json = JSON.stringify(
    nativeRecordOptions(options, (message) => report(errorHandler, message)),
  );
  active = session;
  native.record(session.recording, json, true);
  observe(session, options.plugins);

  return () => {
    if (session.stopped) return;
    end(session);
    if (active === session) active = null;
    nativeRecorder()?.stop(session.recording);
  };
}

/** Names the current screen (specs/api/recorder.md, "Screens"). */
export function setScreenName(name: string): void {
  if (typeof name !== "string") return;
  nativeRecorder()?.setScreenName(name);
}

/** Adds a custom event with `tag` and `payload`, any value JSON can write. */
export function addCustomEvent(
  tag: string,
  payload?: JSONValue | object,
): void {
  const native = nativeRecorder();
  if (!native || typeof tag !== "string") return;
  const json = payloadJSON(payload, (message) =>
    report(active?.errorHandler, message),
  );
  if (json !== undefined) native.addCustomEvent(tag, json);
}

/** Adds a caption or a timeline marker (specs/api/recorder.md, "addAnnotation"). */
export function addAnnotation(annotation: Annotation): void {
  const native = nativeRecorder();
  if (!native || !annotation) return;
  if (annotation.type === "caption") {
    native.addAnnotation(
      "caption",
      typeof annotation.text === "string" ? annotation.text : null,
    );
  } else if (
    annotation.type === "timelineMarker" &&
    typeof annotation.text === "string"
  ) {
    native.addAnnotation("timelineMarker", annotation.text);
  }
}

/** Emits a meta event and a full snapshot now. */
export function takeFullSnapshot(isCheckout: boolean = false): void {
  nativeRecorder()?.takeFullSnapshot(isCheckout === true);
}
