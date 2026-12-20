import { useSyncExternalStore } from 'react';

// The one place the rest of the app talks to the SDK. sdks/react-native is not built yet, so
// this records nothing: it keeps the state the settings panel and the SDK section show, and
// names each screen, ready for the SDK to take over. When the SDK exists, only this file changes.

export type Phase = 'idle' | 'recording' | 'paused' | 'stopped';

type State = {
  phase: Phase;
  eventCount: number;
  screenName: string;
  /** The last calls made, newest first, for the SDK section's log. */
  recent: string[];
};

let state: State = { phase: 'idle', eventCount: 0, screenName: '', recent: [] };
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

export const Recording = {
  /** False until the app records with sdks/react-native. */
  available: false,

  /** Called once, when the app starts. */
  startAtLaunch() {
    Recording.start();
  },

  start() {
    update({ phase: 'recording', eventCount: 0 }, 'start');
  },

  pause() {
    if (state.phase === 'recording') {
      update({ phase: 'paused' }, 'pause');
    }
  },

  resume() {
    if (state.phase === 'paused') {
      update({ phase: 'recording' }, 'resume');
    }
  },

  stop() {
    if (state.phase === 'recording' || state.phase === 'paused') {
      update({ phase: 'stopped' }, 'stop');
    }
  },

  /** Names the screen in front. The navigation container calls it on every change. */
  setScreenName(name: string) {
    if (name !== state.screenName) {
      update({ screenName: name }, `screen ${name}`);
    }
  },

  addCustomEvent(tag: string, payload: Record<string, unknown> = {}) {
    update({}, `custom event ${tag} ${JSON.stringify(payload)}`);
  },

  addTimelineMarker(text: string) {
    update({}, `timeline marker ${text}`);
  },

  takeFullSnapshot() {
    update({}, 'full snapshot');
  },

  statusText(current: State = state): string {
    const words: Record<Phase, string> = {
      idle: 'Not recording',
      recording: 'Recording',
      paused: 'Paused',
      stopped: 'Stopped',
    };
    const note = Recording.available
      ? ''
      : ': nothing is sent, because the SDK is not built yet';
    return `${words[current.phase]}${note}.`;
  },
};

/** The recording's state, kept up to date in a component. */
export function useRecording(): State {
  return useSyncExternalStore(subscribe, () => state);
}
