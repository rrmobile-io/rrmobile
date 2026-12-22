import { useSyncExternalStore } from 'react';
import {
  setScreenName,
  takeFullSnapshot,
} from '@rrmobile/react-native-recorder';
import * as Uploader from '@rrmobile/react-native-uploader';

// The one place the rest of the app talks to the React Native SDK in sdks/react-native. The app
// records through the uploader, which sends each recording to the collector service of this
// repo. The uploader also hands every event to `emitted`, which counts it for the SDK section.

/** The app's name in the recording's metadata, and in its made-up key. */
const APP = 'react-native';

/**
 * The collector service's address: the one the build gives the app's root (`collectorUrl`, from
 * `COLLECTOR_URL` in `android/local.properties` or the build setting of the same name on iOS),
 * set with `Recording.setCollector`, or else the service on this machine. On Android the app
 * reaches it at localhost through `adb reverse tcp:4100 tcp:4100`, as it reaches Metro.
 */
let collectorUrl = 'http://localhost:4100';

/** Made up. The collector service stores which key a recording used and does not check it. */
const PUBLIC_API_KEY = `public_key_${APP.replace(/-/g, '_')}`;

/** Where the uploader sends each recording. */
export function serverUrl(): string {
  return `${collectorUrl}/recordings/{recordingId}/events/ws`;
}

export type Phase = 'idle' | 'recording' | 'paused' | 'stopped';

type State = {
  phase: Phase;
  eventCount: number;
  screenName: string;
  recordingId: string;
  /** The last problem the SDK reported, if any. */
  problem: string | null;
  /** The last calls made, newest first, for the SDK section's log. */
  recent: string[];
};

let state: State = {
  phase: 'idle',
  eventCount: 0,
  screenName: '',
  recordingId: '',
  problem: null,
  recent: [],
};
const listeners = new Set<() => void>();

function update(change: Partial<State>, logLine?: string) {
  state = {
    ...state,
    ...change,
    recent: logLine ? [logLine, ...state.recent].slice(0, 50) : state.recent,
  };
  listeners.forEach(listener => listener());
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

// Events are counted as they come, and shown at most four times a second, so that the count does
// not render the app on every event.
let counted = 0;
let countTimer: ReturnType<typeof setTimeout> | null = null;

function emitted(event: { type: number }, isCheckout: boolean) {
  counted += 1;
  if (isCheckout && event.type === 4) {
    update({}, 'checkout');
  }
  if (!countTimer) {
    countTimer = setTimeout(() => {
      countTimer = null;
      update({ eventCount: counted });
    }, 250);
  }
}

export const Recording = {
  available: true,

  /** Called once, when the app starts. */
  startAtLaunch() {
    Recording.start();
  },

  /** Sends the next recording to the collector service at `url`, given without a trailing `/`. */
  setCollector(url: string) {
    collectorUrl = url.trim().replace(/\/+$/, '');
  },

  /**
   * Puts the website demo's token in the recording's metadata, as `demo`, starting a recording first
   * if none is running (`DemoMode`). The collector serves a demo replay by its token only.
   */
  joinDemo(token: string) {
    if (state.phase !== 'recording') Recording.start();
    Uploader.addMeta({ demo: token });
    update({}, 'demo');
  },

  /** Starts a new recording, or carries on with a paused one under the same ID. */
  start() {
    if (state.phase === 'recording') return;
    const resuming = state.phase === 'paused';
    Uploader.start({
      serverUrl: serverUrl(),
      publicApiKey: PUBLIC_API_KEY,
      meta: { app: APP },
      record: {
        // The catalog's GFX-04 loads a picture whose URL carries a made-up token.
        imageUrlParamsToRemove: ['token'],
        errorHandler: error =>
          update({ problem: error.message }, `error ${error.message}`),
      },
      emit: emitted,
    });
    // A recording that starts in the middle of the app does not know which screen this is.
    if (state.screenName) setScreenName(state.screenName);
    const recordingId = Uploader.getRecordingId();
    if (!resuming || recordingId !== state.recordingId) counted = 0;
    update(
      { phase: 'recording', eventCount: counted, recordingId, problem: null },
      resuming ? 'resume' : `start ${recordingId}`,
    );
  },

  /** Stops recording for now. Resume carries on with the same recording. */
  pause() {
    if (state.phase !== 'recording') return;
    Uploader.stop(false);
    update({ phase: 'paused' }, 'pause');
  },

  resume() {
    if (state.phase === 'paused') Recording.start();
  },

  /** Ends the recording. The next Start begins a new one. */
  stop() {
    if (state.phase !== 'recording' && state.phase !== 'paused') return;
    Uploader.stop(true);
    update({ phase: 'stopped' }, 'stop');
  },

  /** Names the screen in front. The navigation calls it on every change. */
  setScreenName(name: string) {
    if (name === state.screenName) return;
    setScreenName(name);
    update({ screenName: name }, `screen ${name}`);
  },

  addCustomEvent(tag: string, payload: Record<string, unknown> = {}) {
    Uploader.addCustomEvent(tag, payload);
    update({}, `custom event ${tag} ${JSON.stringify(payload)}`);
  },

  addTimelineMarker(text: string) {
    Uploader.addAnnotation({ type: 'timelineMarker', text });
    update({}, `timeline marker ${text}`);
  },

  takeFullSnapshot() {
    takeFullSnapshot(true);
    update({}, 'full snapshot');
  },

  statusText(current: State = state): string {
    const words: Record<Phase, string> = {
      idle: 'Not recording',
      recording: 'Recording',
      paused: 'Paused',
      stopped: 'Stopped',
    };
    return current.problem
      ? `${words[current.phase]}. ${current.problem}`
      : `${words[current.phase]}.`;
  },
};

/** The recording's state, kept up to date in a component. */
export function useRecording(): State {
  return useSyncExternalStore(subscribe, () => state);
}
