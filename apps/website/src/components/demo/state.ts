/** Where a demo is: from before Start to the recording's replay. */
export type State =
  | { kind: "ready" }
  | {
      kind: "starting";
      token: string;
      url: string | null;
      blocked: boolean;
      queueHint: boolean;
      queuePosition: number | null;
    }
  | { kind: "live"; token: string; endsAt: number }
  | { kind: "ended"; token: string }
  | { kind: "unavailable"; reason: "off" | "no-phone" | "busy" };

/**
 * Where a demo's app runs: in a window of its own, as Appetize's Free plan asks, and as a phone does
 * that could not start in the page; in Appetize's frame in the page; or, for a web build, in a frame
 * of the page with no phone at all.
 */
export type Run = "window" | "embed" | "web";
