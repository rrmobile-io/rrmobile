// Appetize, which runs the demo's example apps: the Android app in an emulator and
// the iOS app in a simulator. The page passes the demo token as the launch parameter
// `rrmobileDemo`, which reaches the Android app as an intent extra and the iOS app
// as a user default, both of that name.

import type { PhoneApp } from "../site.config.ts";

/** The window a demo's phone opens in, in window mode. A fixed name, so a second Start reuses it. */
const WINDOW_NAME = "rrmobile-demo";

/**
 * The window is the size of the replay's screen on this page, and Appetize shows the phone's
 * screen alone in it, so the phone and its replay look the same size. The phone's screen and
 * the recording have the same shape.
 */
function windowFeatures(
  screen: { width: number; height: number },
  spot: { left: number; top: number } | null,
): string {
  const size = `popup,width=${screen.width},height=${screen.height}`;
  return spot ? `${size},left=${spot.left},top=${spot.top}` : size;
}

/** Room between the replay and the window, in pixels. */
const GAP = 24;
/** About how tall a popup's own title and address bars are. Browsers do not say. */
const POPUP_BARS = 56;

/**
 * Where to put the phone's window on the monitor, so it sits beside the replay's screen at the
 * same height: on its right when the monitor has room there, otherwise on its left, and always
 * on the monitor. `replay` is the replay screen's place in the page. A browser does not say how
 * big its own frame and toolbars are, so where the page starts on the monitor is worked out from
 * the browser window's outer and inner sizes.
 */
export function besideReplay(
  replay: DOMRect,
  size: { width: number; height: number },
): { left: number; top: number } {
  const monitor = window.screen as Screen & {
    availLeft?: number;
    availTop?: number;
  };
  const monitorLeft = monitor.availLeft ?? 0;
  const monitorTop = monitor.availTop ?? 0;
  const pageLeft =
    window.screenX + Math.max(0, (window.outerWidth - window.innerWidth) / 2);
  const pageTop =
    window.screenY + Math.max(0, window.outerHeight - window.innerHeight);
  const right = pageLeft + replay.right + GAP;
  const left =
    right + size.width <= monitorLeft + monitor.availWidth
      ? right
      : pageLeft + replay.left - GAP - size.width;
  const top = pageTop + replay.top - POPUP_BARS;
  const clamp = (value: number, low: number, high: number) =>
    Math.round(Math.min(Math.max(value, low), Math.max(low, high)));
  return {
    left: clamp(
      left,
      monitorLeft,
      monitorLeft + monitor.availWidth - size.width,
    ),
    top: clamp(
      top,
      monitorTop,
      monitorTop + monitor.availHeight - size.height - POPUP_BARS,
    ),
  };
}

/**
 * Opens `url` in the demo's window with no link back to this page: Appetize's page
 * runs third-party scripts, and through `window.opener` any of them could send this
 * tab elsewhere. `noopener` would do the same but return no handle, and the page
 * needs one to close the window when the demo is over. So the window opens blank, while
 * it is still on this origin its opener is cleared, and then it goes to Appetize.
 * Returns null when the browser blocked the window.
 */
export function openPhoneWindow(
  url: string,
  screen: { width: number; height: number },
  spot: { left: number; top: number } | null = null,
): Window | null {
  const opened = window.open(
    "about:blank",
    WINDOW_NAME,
    windowFeatures(screen, spot),
  );
  if (!opened) return null;
  try {
    opened.opener = null;
  } catch {
    // A window left on Appetize by an earlier Start is on another origin, and its opener was cleared then.
  }
  opened.location.replace(url);
  return opened;
}

/**
 * Opens `url` as a link does, for a browser that blocks windows opened by a script even on a click.
 * There is no way back from it to this page, and no handle to close it with. The link is never in
 * the page: its address holds the key to the visitor's replay, and Google Analytics, for a visitor
 * who accepts it, reports the address of each link followed to another site.
 */
export function followToPhone(url: string): void {
  const link = document.createElement("a");
  link.href = url;
  link.target = WINDOW_NAME;
  link.rel = "noopener";
  link.click();
}

function launchParams(token: string): string {
  return JSON.stringify({ rrmobileDemo: token });
}

/**
 * The phone alone, for window mode: Appetize's embed page, opened as a window of its own. Its
 * app page would show Appetize's settings and menus around the phone. The Free plan does not
 * allow the embed page in another site's frame, but it runs as a window. It is also where a
 * phone goes that could not start in the page.
 */
export function appetizeWindowUrl(
  app: PhoneApp & { publicKey: string },
  token: string,
): string {
  const url = phoneUrl(app, app.publicKey);
  url.searchParams.set("screenOnly", "true");
  url.searchParams.set("scale", "auto");
  url.searchParams.set("centered", "both");
  url.searchParams.set("autoplay", "true");
  url.searchParams.set("params", launchParams(token));
  return url.href;
}

/**
 * The phone's screen alone in an <iframe>, for embed mode: the page draws the phone around it. The
 * session is started through the JavaScript SDK, which passes the token.
 */
export function appetizeEmbedUrl(app: PhoneApp, publicKey: string): string {
  const url = phoneUrl(app, publicKey);
  url.searchParams.set("screenOnly", "true");
  url.searchParams.set("scale", "auto");
  url.searchParams.set("centered", "both");
  return url.href;
}

/** Appetize's embed page for the app, on its phone and OS version. */
function phoneUrl(app: PhoneApp, publicKey: string): URL {
  const url = new URL(
    `https://appetize.io/embed/${encodeURIComponent(publicKey)}`,
  );
  url.searchParams.set("device", app.device);
  if (app.osVersion) url.searchParams.set("osVersion", app.osVersion);
  return url;
}

export interface AppetizeSession {
  end: () => Promise<void>;
  on: (event: "end", handler: () => void) => void;
}

export interface AppetizeClient {
  startSession: (config: {
    params: Record<string, string>;
  }) => Promise<AppetizeSession>;
  /** Ends the session, or takes back a start that has not been answered yet. */
  endSession: () => Promise<void>;
  on: (event: string, handler: (data: unknown) => void) => void;
}

/** How long the page waits for Appetize's frame to answer its script before it counts embedding as failed. */
const CLIENT_SECONDS = 12;

/**
 * Appetize's client for the frame, which the SDK must be loaded for. It fails when the frame does not
 * answer in time: a frame Appetize refused to fill answers nothing, and the SDK would wait for good.
 */
export async function appetizeClient(
  selector: string,
): Promise<AppetizeClient> {
  await loadAppetizeSdk();
  const asked = window.appetize?.getClient(selector);
  if (!asked) throw new Error("Appetize did not load");
  let timer: number | undefined;
  const late = new Promise<never>((_, reject) => {
    timer = window.setTimeout(
      () => reject(new Error("Appetize did not answer")),
      CLIENT_SECONDS * 1000,
    );
  });
  try {
    return await Promise.race([asked, late]);
  } finally {
    window.clearTimeout(timer);
  }
}

// Whether a phone failed to start in the page on this visit. It is the page's, not one demo's: a
// plan that does not allow embedding refuses every app, so after the first failure every demo
// opens its phone in the window, where the visitor's own click opens it and no browser blocks it.
let failed = false;
const watchers = new Set<() => void>();

export const embedFailure = {
  subscribe(watcher: () => void): () => void {
    watchers.add(watcher);
    return () => watchers.delete(watcher);
  },
  failed: (): boolean => failed,
  mark(): void {
    if (failed) return;
    failed = true;
    for (const watcher of watchers) watcher();
  },
};

declare global {
  interface Window {
    appetize?: { getClient: (selector: string) => Promise<AppetizeClient> };
  }
}

let sdk: Promise<void> | undefined;

/** Loads Appetize's JavaScript SDK once, for embed mode. */
function loadAppetizeSdk(): Promise<void> {
  sdk ??= new Promise<void>((resolve, reject) => {
    const script = document.createElement("script");
    script.src = "https://js.appetize.io/embed.js";
    script.async = true;
    script.onload = () => resolve();
    script.onerror = () => {
      sdk = undefined;
      reject(new Error("Appetize did not load"));
    };
    document.head.append(script);
  });
  return sdk;
}

export function startParams(token: string): { params: Record<string, string> } {
  return { params: { rrmobileDemo: token } };
}
