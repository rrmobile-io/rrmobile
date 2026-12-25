// What JavaScript keeps of the active recording: its number, its emit and errorHandler, and its
// plugins' observers. The recorder and the uploader both start recordings through this file, so
// that a recording has one number, and its events and errors find their way back.

import type { EventSubscription } from "react-native";
import { nativeRecorder } from "./native/module";
import type {
  NativeError,
  NativeEvent,
} from "./native/NativeRRMobileReactNativeRecord";
import type { JSONValue, RecordedEvent, RecordPlugin } from "./types";

export type Session = {
  recording: number;
  /** Called for each event of this recording, unless it is null. */
  onEvent:
    | ((
        event: RecordedEvent,
        isCheckout: boolean,
        extra: { sequenceId?: number },
      ) => void)
    | null;
  errorHandler: ((error: Error) => void) | undefined;
  stopObservers: (() => void)[];
  stopped: boolean;
};

let nextRecording = 1;
let subscriptions: EventSubscription[] | null = null;
const sessions = new Map<number, Session>();

/** An Error as the recorder reports it (specs/platforms/react-native.md, "Recording", rule 7). */
export function recorderError(message: string): Error {
  const error = new Error(message);
  error.name = "RRMobileError";
  return error;
}

/** Calls the handler later, on the JavaScript thread, and never throws into the app. */
export function report(
  handler: ((error: Error) => void) | undefined,
  message: string,
) {
  if (!handler) return;
  setTimeout(() => {
    try {
      handler(recorderError(message));
    } catch {
      // The app's own handler failed. The recorder carries on (principle 5).
    }
  }, 0);
}

/**
 * Hands an event of the native module to its recording. The recorder's module and the uploader's
 * both deliver through here.
 */
export function deliverEvent(
  recording: number,
  json: string,
  isCheckout: boolean,
  extra: { sequenceId?: number },
) {
  const session = sessions.get(recording);
  if (!session || session.stopped || !session.onEvent) return;
  let parsed: RecordedEvent;
  try {
    parsed = JSON.parse(json);
  } catch (error) {
    report(
      session.errorHandler,
      `An event could not be read: ${String(error)}`,
    );
    return;
  }
  try {
    session.onEvent(parsed, isCheckout, extra);
  } catch (error) {
    // emit threw: report it and carry on (specs/api/recorder.md, "Emit", rule 8).
    report(session.errorHandler, `emit threw: ${String(error)}`);
  }
}

/** Hands an error of the native module to its recording's errorHandler. */
export function deliverError(recording: number, message: string) {
  const session = sessions.get(recording);
  if (session) report(session.errorHandler, message);
}

function listen() {
  const native = nativeRecorder();
  if (!native || subscriptions) return;
  subscriptions = [
    native.onEvent((event: NativeEvent) =>
      deliverEvent(event.recording, event.json, event.isCheckout, {}),
    ),
    native.onError((error: NativeError) =>
      deliverError(error.recording, error.message),
    ),
  ];
}

/** Gives a new recording its number and keeps it until `end`. */
export function begin(
  onEvent: Session["onEvent"],
  errorHandler: Session["errorHandler"],
): Session {
  listen();
  const session: Session = {
    recording: nextRecording++,
    onEvent,
    errorHandler,
    stopObservers: [],
    stopped: false,
  };
  sessions.set(session.recording, session);
  return session;
}

/** Runs each plugin's observer. Each callback adds a plugin event through the native recorder. */
export function observe(
  session: Session,
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- each plugin has options of its own type
  plugins: RecordPlugin<any>[] | undefined,
) {
  plugins?.forEach((plugin, index) => {
    if (!plugin || typeof plugin.observer !== "function") return;
    const callback = (payload: JSONValue) => {
      if (session.stopped) return;
      let json: string | undefined;
      try {
        json = JSON.stringify(payload === undefined ? null : payload);
      } catch {
        json = undefined;
      }
      if (json === undefined) {
        report(
          session.errorHandler,
          `A payload of the plugin ${plugin.name} cannot be written as JSON.`,
        );
        return;
      }
      nativeRecorder()?.addPluginEvent(session.recording, index, json);
    };
    try {
      const stop = plugin.observer(callback, plugin.options);
      if (typeof stop === "function") session.stopObservers.push(stop);
    } catch (error) {
      report(
        session.errorHandler,
        `The observer of the plugin ${plugin.name} threw: ${String(error)}`,
      );
    }
  });
}

/** Forgets the recording: no event or error of it reaches JavaScript after this. */
export function end(session: Session) {
  if (session.stopped) return;
  session.stopped = true;
  sessions.delete(session.recording);
  for (const stop of session.stopObservers) {
    try {
      stop();
    } catch (error) {
      report(
        session.errorHandler,
        `A plugin's observer failed to stop: ${String(error)}`,
      );
    }
  }
}
