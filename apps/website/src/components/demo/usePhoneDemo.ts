import {
  useCallback,
  useEffect,
  useRef,
  useState,
  useSyncExternalStore,
} from "react";
import { flushSync } from "react-dom";

import {
  appetizeClient,
  appetizeWindowUrl,
  besideReplay,
  embedFailure,
  followToPhone,
  openPhoneWindow,
  startParams,
} from "../../lib/appetize.ts";
import type { AppetizeClient, AppetizeSession } from "../../lib/appetize.ts";
import { appDemoIsOn, demoSeconds, webDemoInstead } from "../../lib/demos.ts";
import { makeToken } from "../../lib/token.ts";
import { webDemoUrl } from "../../lib/webDemo.ts";
import { appetize } from "../../site.config.ts";
import type { PhoneApp, Platform } from "../../site.config.ts";
import type { LiveCallbacks } from "../LivePlayer.tsx";
import { usePhoneSize } from "../PhoneFrame.tsx";
import type { Run, State } from "./state.ts";
import { useDemoTimes } from "./useDemoTimes.ts";

/**
 * What a phone demo does, without how it looks: it starts the app, on a phone in the page or in a
 * window or as a web build in the page, follows the demo to its end, and closes the phone however it ends.
 */
export function usePhoneDemo({
  platform,
  app,
  onBusy,
  onWebDemo,
}: {
  platform: Platform;
  app: PhoneApp;
  onBusy: (busy: boolean) => void;
  onWebDemo: () => void;
}) {
  const on = appDemoIsOn(app);
  const [state, setState] = useState<State>(() =>
    on ? { kind: "ready" } : { kind: "unavailable", reason: "off" },
  );
  const phone = usePhoneSize(app.screen, app.inset);
  const replay = useRef<HTMLDivElement | null>(null);
  const popup = useRef<Window | null>(null);
  // Appetize's client for the frame of the demo that is starting or recording.
  const client = useRef<AppetizeClient | null>(null);
  const session = useRef<AppetizeSession | null>(null);
  // The start in the page that is still wanted, by its token: null once it is cancelled or over.
  const attempt = useRef<string | null>(null);
  // Whether Appetize's frame has answered that start at all: with a place in its queue, or a session.
  const alive = useRef(false);
  const webUrl = on ? (app.webUrl ?? null) : null;
  // A phone that could not start in the page, in this demo or another, runs in the window from then on.
  const embedFailed = useSyncExternalStore(
    embedFailure.subscribe,
    embedFailure.failed,
    () => false,
  );
  const embed =
    appetize.mode === "embed" && on && webUrl === null && !embedFailed;
  const run: Run = webUrl !== null ? "web" : embed ? "embed" : "window";
  const iframeId = `appetize-demo-${platform.slug}-${app.flavor ?? "app"}-${app.os}`;
  // A web build's frame, with the token in its address, while its demo runs.
  const [frame, setFrame] = useState<string | null>(null);
  const webApp = useRef<HTMLDivElement | null>(null);
  // Appetize's frame, in the page only while its demo runs, and named by the demo's token. Until
  // Start nothing of Appetize's loads, and its frame is never there for a visitor to start a phone
  // in by themself: that phone would have no token, and so no replay.
  const [phoneOn, setPhoneOn] = useState<string | null>(null);
  // Whether the phone in that frame has started. Until then the page keeps taps off the frame.
  const [phoneUp, setPhoneUp] = useState(false);

  // A browser does not draw a frame of another site while it is off the screen, and an app that
  // draws nothing records nothing: when the app starts, the page brings it into view. A phone in
  // the page comes into view the same way.
  useEffect(() => {
    if (frame || phoneOn)
      webApp.current?.scrollIntoView({ block: "nearest", behavior: "smooth" });
  }, [frame, phoneOn]);

  const closePhone = useCallback(() => {
    popup.current?.close();
    popup.current = null;
    if (session.current) void session.current.end().catch(() => undefined);
    // A start in the page that Appetize has not answered yet is taken back, so no phone starts later.
    else void client.current?.endSession().catch(() => undefined);
    session.current = null;
    client.current = null;
    attempt.current = null;
    setFrame(null);
    // Taking the frame out of the page ends its phone too, as leaving the page does.
    setPhoneOn(null);
    setPhoneUp(false);
  }, []);

  // Where the phone's window goes: beside the replay's screen, which is where the live replay plays.
  const spot = useCallback(() => {
    const screen = replay.current?.querySelector("[data-phone-screen]");
    return screen ? besideReplay(screen.getBoundingClientRect(), phone) : null;
  }, [phone]);

  const start = useCallback(async () => {
    if (webUrl !== null) {
      // The web build starts in the page's own frame: nothing to open, and no Appetize session.
      const token = makeToken();
      setFrame(webDemoUrl(webUrl, token));
      setState({
        kind: "starting",
        token,
        url: null,
        blocked: false,
        queueHint: false,
        queuePosition: null,
      });
      return;
    }
    const publicKey = app.publicKey;
    if (!publicKey) return;
    closePhone();
    const token = makeToken();
    if (embed) {
      attempt.current = token;
      alive.current = false;
      // Appetize's script looks for the frame in the page, so the frame is drawn before it is asked.
      flushSync(() => {
        setPhoneOn(token);
        setPhoneUp(false);
        setState({
          kind: "starting",
          token,
          url: null,
          blocked: false,
          queueHint: false,
          queuePosition: null,
        });
      });
      try {
        const mine = await appetizeClient(`#${iframeId}`);
        if (attempt.current !== token) return;
        client.current = mine;
        mine.on("queue", (data) => {
          alive.current = true;
          const position = (data as { position?: number }).position ?? null;
          setState((before) =>
            before.kind === "starting" && before.token === token
              ? { ...before, queuePosition: position }
              : before,
          );
        });
        // Appetize reports a failed start as an event, and its promise may then never settle. `error`
        // is the client's own failure, and `sessionError` a phone that was given and did not come up.
        const refused = new Promise<never>((_, reject) => {
          const fail = () =>
            reject(new Error("Appetize could not start the phone"));
          mine.on("error", fail);
          mine.on("sessionError", fail);
        });
        const started = await Promise.race([
          mine.startSession(startParams(token)),
          refused,
        ]);
        if (attempt.current !== token) {
          // Cancelled while the phone was starting: the session that came anyway ends.
          void started.end().catch(() => undefined);
          return;
        }
        alive.current = true;
        session.current = started;
        setPhoneUp(true);
        // Appetize ends a phone nobody touches. Its frame then offers a button of its own that starts
        // a phone with no token, so the frame goes; a phone that ended before it recorded did not start.
        started.on("end", () => {
          if (attempt.current !== token) return;
          session.current = null;
          attempt.current = null;
          setPhoneOn(null);
          setPhoneUp(false);
          setState((before) => {
            if (before.kind === "live" && before.token === token)
              return { kind: "ended", token };
            if (before.kind === "starting" && before.token === token)
              return { kind: "unavailable", reason: "no-phone" };
            return before;
          });
        });
      } catch {
        // The phone could not start in the page: Appetize's script did not load, its frame did not
        // answer, or it refused the start, as it does for a plan that does not allow embedding. The
        // same demo goes on in the window, and so does every later one of this visit.
        if (attempt.current !== token) return;
        void client.current?.endSession().catch(() => undefined);
        client.current = null;
        attempt.current = null;
        setPhoneOn(null);
        embedFailure.mark();
        const url = appetizeWindowUrl({ ...app, publicKey }, token);
        // The click that started the demo may be too long ago for the browser to let a window open:
        // then the visitor opens it with the link, as when a browser blocks the window.
        popup.current = openPhoneWindow(url, phone, spot());
        const blocked = popup.current === null;
        setState((before) =>
          before.kind === "starting" && before.token === token
            ? { ...before, url, blocked, queuePosition: null }
            : before,
        );
      }
      return;
    }
    // Window mode: the click opens the window, so the browser does not block it.
    const url = appetizeWindowUrl({ ...app, publicKey }, token);
    popup.current = openPhoneWindow(url, phone, spot());
    setState({
      kind: "starting",
      token,
      url,
      blocked: popup.current === null,
      queueHint: false,
      queuePosition: null,
    });
  }, [app, closePhone, embed, iframeId, phone, spot, webUrl]);

  // The button shown when the browser blocked the window: a click of the visitor's own may open it.
  const reopen = useCallback(() => {
    if (state.kind !== "starting" || !state.url) return;
    popup.current = openPhoneWindow(state.url, phone, spot());
    if (popup.current) setState({ ...state, blocked: false });
    else followToPhone(state.url);
  }, [state, phone, spot]);

  const cancel = useCallback(() => {
    closePhone();
    setState({ kind: "ready" });
  }, [closePhone]);

  // What a visitor who waits for a phone is offered. A web build waits for none.
  const instead = webUrl === null ? webDemoInstead(platform.slug) : null;
  const goToWeb = useCallback(() => {
    closePhone();
    setState({ kind: "ready" });
    onWebDemo();
  }, [closePhone, onWebDemo]);

  // The visitor ends a demo before its time: what was recorded so far plays in full, and the
  // other platforms and apps can be chosen again. Ended takes the app out of the page.
  const stop = useCallback(() => {
    setState((before) =>
      before.kind === "live" ? { kind: "ended", token: before.token } : before,
    );
  }, []);

  useDemoTimes({ state, setState, run, alive, popup, closePhone });

  const busy = state.kind === "starting" || state.kind === "live";
  useEffect(() => {
    onBusy(busy);
    return () => onBusy(false);
  }, [busy, onBusy]);

  // When the demo has ended, however it ended, the phone goes, which ends its Appetize session.
  // The recording usually closes before the timer above, and Ended stops that timer.
  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect -- it closes the window and the session, and the frame goes with them
    if (state.kind === "ended") closePhone();
  }, [state.kind, closePhone]);

  // When the visitor leaves the page, or this panel goes because they switched platforms, the
  // phone goes too: after that nothing on the page could close it.
  useEffect(() => {
    window.addEventListener("pagehide", closePhone);
    return () => {
      window.removeEventListener("pagehide", closePhone);
      closePhone();
    };
  }, [closePhone]);

  const token =
    state.kind === "starting" || state.kind === "live" ? state.token : null;
  const callbacks: LiveCallbacks = {
    onFirstEvents: () =>
      setState((before) =>
        before.kind === "starting" && before.token === token
          ? {
              kind: "live",
              token: before.token,
              endsAt: Date.now() + demoSeconds(run === "web") * 1000,
            }
          : before,
      ),
    onClosed: () =>
      setState((before) =>
        before.kind === "live" && before.token === token
          ? { kind: "ended", token: before.token }
          : before,
      ),
    onFailure: () => {
      if (state.kind === "starting") closePhone();
      setState((before) => {
        if (before.kind === "live" && before.token === token)
          return { kind: "ended", token: before.token };
        if (before.kind === "starting" && before.token === token)
          return { kind: "unavailable", reason: "no-phone" };
        return before;
      });
    },
    // Refused before anything was shown: the demo stops and says why. A stream that is refused
    // when the browser opens it again, in the middle of a demo, leaves the demo to end by itself.
    onRefused: () => {
      if (state.kind === "starting") closePhone();
      setState((before) =>
        before.kind === "starting" && before.token === token
          ? { kind: "unavailable", reason: "busy" }
          : before,
      );
    },
  };

  return {
    state,
    run,
    phone,
    webUrl,
    embed,
    /** The platform whose web demo is offered in place of a phone, or null. */
    instead,
    iframeId,
    frame,
    phoneOn,
    phoneUp,
    replay,
    webApp,
    start,
    reopen,
    cancel,
    stop,
    goToWeb,
    focusPhone: () => popup.current?.focus(),
    callbacks,
  };
}
