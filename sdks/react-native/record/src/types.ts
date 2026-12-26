// The public types of the recorder (specs/platforms/react-native.md, "TypeScript API").

/** A JSON value, as `JSON.stringify` writes it. */
export type JSONValue =
  string | number | boolean | null | JSONValue[] | { [key: string]: JSONValue };

/** An event of the recording, with rrweb's envelope (specs/api/recorder.md, "Emit"). */
export type RecordedEvent = {
  type: number;
  data: { [key: string]: JSONValue };
  timestamp: number;
};

/** The kinds of input `maskInputOptions` names (specs/api/options.md, "Input kinds"). */
export type InputKind =
  | "text"
  | "textarea"
  | "email"
  | "number"
  | "tel"
  | "url"
  | "search"
  | "select";

/** rrweb's names of the touch interactions the format records. */
export type TouchInteraction =
  "TouchStart" | "TouchEnd" | "TouchCancel" | "Focus" | "Blur";

/** A matcher of a view's identifier: a string matches it exactly, a RegExp by a search. */
export type IdentifierMatcher = string | RegExp;

export type Sampling = {
  /** At most one touch position per this many milliseconds. `false` records no touch movement. */
  touchMove?: number | false;
  /** Collect touch positions for this long, then emit them as one event. */
  touchMoveCallback?: number;
  /** `false` records no touch interactions. An object turns single interactions off. */
  touchInteraction?: boolean | Partial<Record<TouchInteraction, boolean>>;
  /** At most one scroll position per scrolling view per this many milliseconds. */
  scroll?: number;
  /** `'all'` records every change to an input, `'last'` its value when editing ends. */
  input?: "all" | "last";
  /** At most one UI change event per this many milliseconds. */
  mutation?: number;
};

/** A record plugin. In React Native it has an observer only (specs/platforms/react-native.md, "Record plugins"). */
export type RecordPlugin<Options = unknown> = {
  name: string;
  options?: Options;
  observer?: (
    callback: (payload: JSONValue) => void,
    options: Options,
  ) => (() => void) | void;
};

/** The record options other than `emit`, as the uploader takes them. */
export type RecordOptionsWithoutEmit = {
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- each plugin has options of its own type
  plugins?: RecordPlugin<any>[];
  errorHandler?: (error: Error) => void;
  checkoutEveryNth?: number;
  checkoutEveryNms?: number;
  maskAllInputs?: boolean;
  maskInputOptions?: Partial<Record<InputKind, boolean>>;
  maskTextKeywords?: string[];
  maskTextPatterns?: RegExp[];
  blockSelector?: IdentifierMatcher[];
  ignoreSelector?: IdentifierMatcher[];
  maskTextSelector?: IdentifierMatcher[];
  includePii?: boolean;
  /** The native SDKs' own option: the largest one-color picture, in points, recorded with its pixels. */
  inlineIconSize?: number;
  /** The most characters of such a picture's `data:` address. A longer one is left out. */
  maxInlineIconLength?: number;
  /** The most characters of path data in one drawing. A longer one is recorded without its paths; 0 records none. */
  maxDrawingLength?: number;
  /**
   * Query parameters taken out of every http and https image URL before it is recorded, such as
   * `['token', 'sig']`; names match whatever their case. `'*'` takes out the whole query and
   * fragment. React Native's stand-in for `transformImageUrlFn`, which it cannot call.
   */
  imageUrlParamsToRemove?: string[];
  sampling?: Sampling;
};

export type RecordOptions = RecordOptionsWithoutEmit & {
  /** Receives every event, on the JavaScript thread, one at a time and in order. */
  emit: (event: RecordedEvent, isCheckout: boolean) => void;
};

export type Annotation =
  | { type: "caption"; text?: string | null }
  | { type: "timelineMarker"; text: string };
