import {
  CirclePlay,
  ExternalLink,
  RotateCcw,
  ShieldCheck,
  Smartphone,
  Square,
  X,
} from "lucide-react";
import type { ReactNode } from "react";

import { demoLength } from "../../lib/demos.ts";
import { demo } from "../../site.config.ts";
import type { Run, State } from "./state.ts";

/** The words beside the phone: what to do, what is happening, and the buttons for it. */
export function Story({
  name,
  run,
  fellBack,
  state,
  webDemo,
  onStart,
  onWebDemo,
  onCancel,
  onStop,
  onReopen,
  onFocus,
}: {
  name: string;
  run: Run;
  /** The phone was to start in the page, could not, and runs in the window instead. */
  fellBack: boolean;
  state: State;
  /** The platform whose web demo the visitor can use in place of a phone, or null when there is none. */
  webDemo: string | null;
  onStart: () => void;
  onWebDemo: () => void;
  onCancel: () => void;
  /** Ends a demo that is recording, before its time. */
  onStop: () => void;
  onReopen: () => void;
  onFocus: () => void;
}) {
  // The app is in the page, beside this text, and not in a window of its own.
  const embed = run !== "window";
  const web = run === "web";
  const webDemoButton = webDemo ? (
    <button type="button" className="button-primary" onClick={onWebDemo}>
      <CirclePlay className="size-4" aria-hidden />
      Try the {webDemo} web demo
    </button>
  ) : null;
  const privacy = (
    <p className="mt-6 flex gap-2 text-xs leading-relaxed text-slate-500 dark:text-slate-400">
      <ShieldCheck
        className="mt-0.5 size-4 shrink-0 text-brand-600 dark:text-brand-400"
        aria-hidden
      />
      <span>
        {demoLength(web)}. Your taps in the app are recorded and kept for{" "}
        {demo.keptDays} days, and what you type is masked.{" "}
        {/* The web's note is short: the footer names the site the app runs from and every site it loads from. */}
        {web
          ? "The app runs in your own browser; the footer names the sites it loads from."
          : "The phone runs on Appetize, under Appetize's own privacy policy, and the key to your replay passes through it. The app's product photos load from dummyjson.com."}
      </span>
    </p>
  );

  switch (state.kind) {
    case "ready":
      return (
        <>
          <p className="eyebrow">Live demo</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">
            Use the app. Watch the replay.
          </h2>
          <ol className="mt-6 space-y-3 text-sm text-slate-600 dark:text-slate-300">
            <Step n={1}>
              {web
                ? "Press Start: the app starts beside this text, in your own browser."
                : embed
                  ? "Press Start: the phone beside this text comes on."
                  : "Press Start: a phone opens in a new window."}
            </Step>
            <Step n={2}>
              Shop around in the example app for {demoLength(web)}.
            </Step>
            <Step n={3}>
              Your session replays here as you go, then plays in full.
            </Step>
          </ol>
          <div className="mt-8 flex flex-wrap items-center gap-3">
            <button type="button" className="button-primary" onClick={onStart}>
              <CirclePlay className="size-4" aria-hidden />
              Start the demo
            </button>
            {!embed ? (
              <span className="text-xs text-slate-500 sm:hidden dark:text-slate-400">
                Easier on a computer.
              </span>
            ) : null}
          </div>
          {privacy}
        </>
      );
    case "starting": {
      // The visitor waits for a phone: Appetize gave a place in its queue, or the start takes long.
      const waiting =
        !web &&
        !state.blocked &&
        (state.queuePosition !== null || state.queueHint);
      return (
        <>
          <p className="eyebrow">Starting</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">
            {web ? "The app is starting." : "Your phone is on its way."}
          </h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            {state.blocked
              ? fellBack
                ? "The phone could not start in this page. Open it in a window with the button below."
                : "Your browser blocked the window. Open it with the button below."
              : web
                ? "The app is starting beside this text. Your replay appears as soon as it records."
                : embed
                  ? "The phone beside this text is starting the app."
                  : "The app is starting in the new window. Your replay appears here as soon as it records."}
          </p>
          {web ? null : state.queuePosition !== null ? (
            <p className="mt-3 text-sm text-slate-600 dark:text-slate-300">
              You are number {state.queuePosition} in Appetize's queue.
            </p>
          ) : state.queueHint && !embed ? (
            // A guess, for a phone in a window: a phone in the page says its place in the queue itself.
            <p className="mt-3 text-sm text-slate-600 dark:text-slate-300">
              Still waiting: Appetize may have put you in a queue.
            </p>
          ) : null}
          {waiting && webDemo ? (
            <p className="mt-3 text-sm text-slate-600 dark:text-slate-300">
              No need to wait: the {webDemo} demo runs in your own browser, with
              no phone and no queue.
            </p>
          ) : null}
          <div className="mt-8 flex flex-wrap gap-3">
            {waiting ? webDemoButton : null}
            {state.blocked && state.url ? (
              // A button and not a link: Google Analytics, for a visitor who accepts it, reports the address
              // of each link followed to another site, and this one holds the key to the visitor's replay.
              <button
                type="button"
                className="button-primary"
                onClick={onReopen}
              >
                <ExternalLink className="size-4" aria-hidden />
                Open the demo phone
              </button>
            ) : !embed ? (
              <button
                type="button"
                className="button-secondary"
                onClick={onFocus}
              >
                <Smartphone className="size-4" aria-hidden />
                Show the phone
              </button>
            ) : null}
            <button
              type="button"
              className="button-secondary"
              onClick={onCancel}
            >
              <X className="size-4" aria-hidden />
              Cancel
            </button>
          </div>
          {privacy}
        </>
      );
    }
    case "live":
      return (
        <>
          <p className="eyebrow">Recording</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">
            This is you, live.
          </h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            {web
              ? "Use the app beside this text. Every screen and click shows up in the replay, recorded as structure, not as video."
              : embed
                ? "Tap around in the phone. Every screen and tap shows up in the replay, recorded as structure, not as video."
                : "Use the app in the other window. Every screen and tap shows up here, recorded as structure, not as video."}
          </p>
          {!embed ? (
            <div className="mt-8">
              <button
                type="button"
                className="button-secondary"
                onClick={onFocus}
              >
                <Smartphone className="size-4" aria-hidden />
                Show the phone
              </button>
            </div>
          ) : null}
          {/* A demo on the web is minutes long, and nothing else on the page can be chosen while it records. */}
          {web ? (
            <div className="mt-8">
              <button
                type="button"
                className="button-secondary"
                onClick={onStop}
              >
                <Square className="size-4" aria-hidden />
                Stop the demo
              </button>
            </div>
          ) : null}
          {privacy}
        </>
      );
    case "ended":
      return (
        <>
          <p className="eyebrow">Done</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">
            Here is your whole session.
          </h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            Play it, skip through it, speed it up. It was rebuilt from the app's
            structure: nothing {web ? "in the app" : "on the phone"} was filmed.
          </p>
          <div className="mt-8">
            <button type="button" className="button-primary" onClick={onStart}>
              <RotateCcw className="size-4" aria-hidden />
              Try again
            </button>
          </div>
          {privacy}
        </>
      );
    case "unavailable":
      return state.reason === "off" ? (
        <>
          <p className="eyebrow">Live demo</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">
            A replay, rebuilt from structure.
          </h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            This replay was recorded with the {name} SDK in its example app: a
            short trip through a shop. The live demo, where you use the app
            yourself, opens soon.
          </p>
        </>
      ) : (
        <>
          <p className="eyebrow">Not right now</p>
          <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 dark:text-white">
            {state.reason === "busy"
              ? "Too many demos are open."
              : web
                ? "The demo did not start."
                : "The demo phone did not start."}
          </h2>
          <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
            {state.reason === "busy"
              ? "Many visitors are trying it at the same time, or several demos came from your network. Wait two minutes, then try again."
              : web
                ? "No recording arrived from the app. Try again in a moment."
                : `Appetize may be busy. ${webDemo ? `The ${webDemo} demo runs in your own browser, with no phone and no queue.` : "Try again later; meanwhile, here is a replay recorded with the same app."}`}
          </p>
          <div className="mt-8 flex flex-wrap gap-3">
            {state.reason === "no-phone" ? webDemoButton : null}
            <button
              type="button"
              className="button-secondary"
              onClick={onStart}
            >
              <RotateCcw className="size-4" aria-hidden />
              Try again
            </button>
          </div>
        </>
      );
  }
}

function Step({ n, children }: { n: number; children: ReactNode }) {
  return (
    <li className="flex gap-3">
      <span className="flex size-6 shrink-0 items-center justify-center rounded-full bg-brand-100 text-xs font-semibold text-brand-800 dark:bg-brand-900/60 dark:text-brand-200">
        {n}
      </span>
      <span className="pt-0.5">{children}</span>
    </li>
  );
}
