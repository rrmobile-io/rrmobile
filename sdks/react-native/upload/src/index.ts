// @rrmobile/react-native-upload: the React Native SDK's uploader (specs/api/uploader.md, and
// specs/platforms/react-native.md, "Uploader"). The networking, the queue and the timers are the
// native uploader's; its events cross into JavaScript only with `emit`.

import {
  internal,
  type Annotation,
  type JSONValue,
  type RecordedEvent,
  type RecordOptionsWithoutEmit,
} from "@rrmobile/react-native-record";
import NativeUploader, {
  type NativeUploadedEvent,
  type NativeUploaderError,
  type Spec,
} from "./native/NativeRRMobileReactNativeUpload";
import { metaValues, nativeUploadOptions, type MetaValue } from "./options";
import { uploadSettings } from "./settings";

export type { MetaValue } from "./options";

export type UploadOptions = {
  /** Where events are sent. `{recordingId}` is where the uploader puts the recording's ID. */
  serverUrl: string;
  /** The backend's public, write-only key. */
  publicApiKey: string;
  meta?: Record<string, MetaValue>;
  sessionTimeout?: number;
  maxQueueBytes?: number;
  /** Milliseconds an event waits when it is sent by POST. Several events go in one request. */
  sendInterval?: number;
  /** The longest wait, in milliseconds, between requests that fail. Never shorter than sendInterval. */
  maxRetryInterval?: number;
  /** A request with no answer after this many milliseconds has failed, and is sent again. */
  requestTimeout?: number;
  /** The most bytes of events in one request. A larger event has a request of its own. */
  maxRequestBytes?: number;
  /** An event with more bytes than this goes by POST, and never over the WebSocket. */
  maxSocketMessageBytes?: number;
  /** Compresses the requests sent by POST with gzip. Turn it on when your backend reads them. */
  compressRequests?: boolean;
  allowedRedirects?: "any" | "sameHost" | "none";
  /** The record options other than emit. includePii and errorHandler are set here. */
  record?: RecordOptionsWithoutEmit;
  /** Also receives every event, after the uploader has numbered it. Each event then crosses into JavaScript. */
  emit?: (
    event: RecordedEvent,
    isCheckout: boolean,
    sequenceId: number | null,
  ) => void;
};

export const UploadOptions = {
  /**
   * `base` with the options that `settings` hold, which an app can load from somewhere and so change
   * without a release: the text of a JSON object, or an object, with the names and values of
   * specs/api/uploader.md, and the record options under `record`. What the settings do not hold stays as
   * it is in `base`. `serverUrl`, `publicApiKey` and options that are code are set in `base` only. It
   * never throws: a setting that cannot be used is left out and reported to the `errorHandler` of the
   * record options.
   *
   * Do not share patterns between platforms, in `maskTextPatterns` or in a selector. JavaScript reads them
   * first, and then Android or iOS with an engine of its own, so one that works on one can fail on the
   * other, or match something else. Load settings with patterns for each platform, by `Platform.OS`, and
   * test them there.
   */
  from(settings: string | object, base: UploadOptions): UploadOptions {
    return internal.applySettings(
      settings,
      base,
      (message) => internal.report(base.record?.errorHandler, message),
      (reader) => uploadSettings(reader, base, internal),
    );
  },
};

let warned = false;
let subscribed = false;
let session: internal.Session | null = null;

function native(): Spec | null {
  if (NativeUploader) {
    if (!subscribed) {
      subscribed = true;
      NativeUploader.onEvent((event: NativeUploadedEvent) =>
        internal.deliverEvent(event.recording, event.json, event.isCheckout, {
          sequenceId: event.sequenceId,
        }),
      );
      NativeUploader.onError((error: NativeUploaderError) =>
        internal.deliverError(error.recording, error.message),
      );
    }
    return NativeUploader;
  }
  if (!warned) {
    warned = true;
    console.warn(
      "rrmobile: the native module of @rrmobile/react-native-upload is not in this app, so nothing is sent. " +
        "Build the app again after adding the package; in Expo, use a development build, not Expo Go.",
    );
  }
  return null;
}

/** Starts the recorder and starts sending its events. */
export function start(options: UploadOptions): void {
  const errorHandler =
    typeof options?.record?.errorHandler === "function"
      ? options.record.errorHandler
      : undefined;
  const uploader = native();
  if (!uploader || !options) return;
  const report = (message: string) => internal.report(errorHandler, message);
  const record = internal.nativeRecordOptions(options.record ?? {}, report);
  const json = nativeUploadOptions(options, record, report);
  if (!json) return;

  if (session) internal.end(session);
  const emit = typeof options.emit === "function" ? options.emit : null;
  const current = internal.begin(
    emit
      ? (event, isCheckout, extra) =>
          emit(
            event,
            isCheckout,
            extra.sequenceId === undefined || extra.sequenceId < 0
              ? null
              : extra.sequenceId,
          )
      : null,
    errorHandler,
  );
  session = current;
  uploader.start(current.recording, JSON.stringify(json), emit !== null);
  internal.observe(current, options.record?.plugins);
}

/** Stops the recorder and closes the recording. `true` starts a new recording ID next time. */
export function stop(resetRecordingId: boolean): void {
  if (session) {
    internal.end(session);
    session = null;
  }
  native()?.stop(resetRecordingId === true);
}

/** The recording's ID. */
export function getRecordingId(): string {
  return native()?.getRecordingId() ?? "";
}

/** Adds a custom event. The uploader keeps it while no recording is active. */
export function addCustomEvent(
  tag: string,
  payload?: JSONValue | object,
): void {
  const uploader = native();
  if (!uploader || typeof tag !== "string") return;
  const json = internal.payloadJSON(payload, (message) =>
    internal.report(session?.errorHandler, message),
  );
  if (json !== undefined) uploader.addCustomEvent(tag, json);
}

/** Adds a caption or a timeline marker. */
export function addAnnotation(annotation: Annotation): void {
  const uploader = native();
  if (!uploader || !annotation) return;
  if (annotation.type === "caption") {
    uploader.addAnnotation(
      "caption",
      typeof annotation.text === "string" ? annotation.text : null,
    );
  } else if (
    annotation.type === "timelineMarker" &&
    typeof annotation.text === "string"
  ) {
    uploader.addAnnotation("timelineMarker", annotation.text);
  }
}

function meta(
  call: "addMeta" | "addPageviewMeta",
  payload: Record<string, MetaValue>,
) {
  const uploader = native();
  if (!uploader) return;
  const values = metaValues(payload, (message) =>
    internal.report(session?.errorHandler, message),
  );
  if (values) uploader[call](JSON.stringify(values));
}

/** Adds to the recording's metadata. */
export function addMeta(payload: Record<string, MetaValue>): void {
  meta("addMeta", payload);
}

/** Adds metadata for the current screen, as a custom event of pageview-meta. */
export function addPageviewMeta(payload: Record<string, MetaValue>): void {
  meta("addPageviewMeta", payload);
}
