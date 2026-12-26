// Shapes the server and the admin UI share. No code, so it is safe on both sides.

/** rrweb's envelope, which a wireframe-format event has too. */
export interface RecordedEvent {
  type: number;
  data: unknown;
  timestamp: number;
  [key: string]: unknown;
}

/** A value of the `rrmobile` object or of the uploader's metadata. Anything else is stored as its JSON text. */
export type Scalar = string | number | boolean | null;

/** The summary of one recording: the content of its meta.json. */
export interface RecordingMeta {
  id: string;
  /** When the first and the last request arrived, in milliseconds since the Unix epoch. */
  createdAt: number;
  updatedAt: number;
  /** The lowest and the highest event timestamp. */
  firstEventAt: number | null;
  lastEventAt: number | null;
  eventCount: number;
  bytes: number;
  fullSnapshots: number;
  /** True when the last event was a close event from the uploader. */
  closed: boolean;
  /** The API key the sender used. It is stored, not checked. */
  apiKey: string | null;
  /** The window size of the first meta event. */
  viewport: { width: number; height: number } | null;
  /** The `rrmobile` object of the first meta event. */
  rrmobile: Record<string, Scalar> | null;
  /** Screen names, in the order they were shown. */
  screens: string[];
  /** The merged payloads of the uploader's `recording-meta` events. */
  recordingMeta: Record<string, Scalar>;
}

export interface ConverterWarning {
  message: string;
  timestamp: number;
}

/** What a recording's page loads: the stored events and the converted ones. */
export interface SessionEvents {
  wireframe: RecordedEvent[];
  replay: Replay;
}

/** A recording converted for the rrweb player. */
export interface Replay {
  events: RecordedEvent[];
  warnings: ConverterWarning[];
  /** Set when the converter refused the recording. `events` is then empty. */
  error: string | null;
}
