// The demo section: a platform switch, and each platform's demo. A platform with an
// example app on Appetize has the live demo; the others say theirs is on its way. A
// platform with more than one app, as React Native has, switches between them with
// smaller switches: React Native or Expo, then Android or iOS. The
// visitor presses Start, the page makes a token and opens the platform's app in Appetize
// with it, and the collector's demo stream for that token plays the visitor's session
// live. After the demo length the page closes the window and plays the whole recording.
// The phone is in a window of its own or, where the build says `embed`, in a frame of the
// page; a phone that cannot start in the page opens in the window instead.
// An app with a web build, as Flutter and Kotlin Multiplatform have, also runs with no phone:
// in a frame of the page, in the visitor's own browser, with the token in the frame's address.

import {
  ArrowRight,
  CirclePlay,
  ExternalLink,
  LoaderCircle,
  RotateCcw,
  ShieldCheck,
  Smartphone,
  Square,
  X,
} from "lucide-react";
import { Link, useNavigate } from "@tanstack/react-router";
import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
  useSyncExternalStore,
} from "react";
import type { ReactNode } from "react";
import { flushSync } from "react-dom";

import {
  appetizeClient,
  appetizeEmbedUrl,
  appetizeWindowUrl,
  besideReplay,
  embedFailure,
  followToPhone,
  openPhoneWindow,
  startParams,
} from "../lib/appetize.ts";
import type { AppetizeClient, AppetizeSession } from "../lib/appetize.ts";
import { makeToken } from "../lib/token.ts";
import { wakeCollector } from "../lib/wake.ts";
import { WEB_DEMO_SANDBOX, webDemoUrl } from "../lib/webDemo.ts";
import {
  anyDemoIsOn,
  appDemoIsOn,
  appHasPhoneDemo,
  appSlug,
  appetize,
  collectorUrl,
  demo,
  demoInFragment,
  demoLength,
  demoSeconds,
  hasPhoneDemo,
  phoneApps,
  platformBySlug,
  platforms,
  webDemoInstead,
} from "../site.config.ts";
import type {
  AppFlavor,
  PhoneApp,
  PhoneOs,
  Platform,
  PlatformSlug,
} from "../site.config.ts";
import { LivePlayer } from "./LivePlayer.tsx";
import { PhoneFrame, usePhoneSize } from "./PhoneFrame.tsx";
import type { PhoneSize } from "./PhoneFrame.tsx";
import { PlatformMark } from "./PlatformMark.tsx";
import { CONTROLLER_HEIGHT, ReplayPlayer } from "./ReplayPlayer.tsx";
import type { ReplayEvent } from "./ReplayPlayer.tsx";

type State =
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

function useSampleReplay(url: string | null): ReplayEvent[] | null {
  const [events, setEvents] = useState<ReplayEvent[] | null>(null);
  useEffect(() => {
    if (!url) return;
    let cancelled = false;
    fetch(url)
      .then((response) =>
        response.ok ? (response.json() as Promise<ReplayEvent[]>) : null,
      )
      .then((loaded) => {
        if (!cancelled) setEvents(loaded);
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [url]);
  return events;
}

function useSeconds(until: number | null): number {
  const [now, setNow] = useState(() => Date.now());
  // A new end starts from this moment, not from the last tick, which may be long ago.
  const [counted, setCounted] = useState(until);
  if (counted !== until) {
    setCounted(until);
    // eslint-disable-next-line react-hooks/purity -- only when the end changes, and never twice for one end
    setNow(Date.now());
  }
  useEffect(() => {
    if (until === null) return;
    const timer = window.setInterval(() => setNow(Date.now()), 250);
    return () => window.clearInterval(timer);
  }, [until]);
  return until === null ? 0 : Math.max(0, Math.ceil((until - now) / 1000));
}

/** The time left as the live badge shows it: "24s", and "1:24" in a demo longer than a minute. */
function timeLeft(seconds: number, web: boolean): string {
  if (demoSeconds(web) <= 60) return `${seconds}s`;
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`;
}

/**
 * The longest the panel that slides out stays, in milliseconds: it goes when its slide ends, and
 * this is for a slide that never ends, as in a tab in the background. styles.css holds the slide's length.
 */
const SLIDE_LIMIT_MS = 1500;

type Motion = "enter-next" | "enter-previous" | "exit-next" | "exit-previous";
type Slide = { slug: PlatformSlug; motion: Motion | null };

const order = (slug: PlatformSlug) =>
  platforms.findIndex((platform) => platform.slug === slug);

/**
 * The demo section, on `initial`'s demo. With `switchable`, tabs above it switch between the
 * platforms, and the panels slide sideways in the tabs' order: the old one leaves on one side as
 * the new one comes in from the other. The tabs do not switch while a demo is starting or recording.
 * A switch, of the platform or of its app, writes the demo it opened into the page's fragment.
 */
export function Demo({
  switchable = false,
  initial = "android",
  app,
}: {
  switchable?: boolean;
  initial?: PlatformSlug;
  /** The app of the first platform to open with, by its slug, such as `web`: the page's address named it. */
  app?: string;
}) {
  const root = useRef<HTMLDivElement | null>(null);
  const [shown, setShown] = useState<Slide>({ slug: initial, motion: null });
  const [leaving, setLeaving] = useState<Slide | null>(null);
  const [busy, setBusy] = useState(false);
  // The platform that is open and the app chosen in it, when an address, a fragment or the visitor
  // chose one. `turn` counts the fragments that named another demo: each starts the panel afresh.
  const [named, setNamed] = useState<{
    slug: PlatformSlug;
    app?: string;
    turn: number;
  }>({ slug: initial, app, turn: 0 });
  const isBusy = useRef(false);
  useLayoutEffect(() => {
    isBusy.current = busy;
  }, [busy]);
  const navigate = useNavigate();

  // On the landing page the fragment follows the visitor's switches, so the address always opens
  // what is on the screen: `#flutter` after Flutter's tab, `#flutter/web` after its web build. It
  // takes the place of the address in the history, and the page stays where it is scrolled.
  const write = useCallback(
    (slug: PlatformSlug, chosen?: string) => {
      if (!switchable) return;
      void navigate({
        to: ".",
        hash: chosen ? `${slug}/${chosen}` : slug,
        replace: true,
        resetScroll: false,
        hashScrollIntoView: false,
      });
    },
    [switchable, navigate],
  );

  // On the landing page a fragment names a demo, as an address does on a platform's page:
  // `/#flutter/web` opens Flutter's tab with its web build chosen, at the demo. It is read after
  // the page is drawn, since the built page is the same for every fragment, and not while a
  // demo is starting or recording.
  useEffect(() => {
    if (!switchable) return;
    const open = () => {
      const target = demoInFragment(window.location.hash);
      if (!target || isBusy.current) return;
      setNamed((before) =>
        before.slug === target.slug && before.app === target.app
          ? before
          : { ...target, turn: before.turn + 1 },
      );
      setLeaving(null);
      setShown((before) =>
        before.slug === target.slug
          ? before
          : { slug: target.slug, motion: null },
      );
      root.current?.scrollIntoView();
    };
    open();
    window.addEventListener("hashchange", open);
    return () => window.removeEventListener("hashchange", open);
  }, [switchable]);

  // When the visitor scrolls to the demo, the collector is woken, so it is up by the time of Start.
  // The demo has to reach the top half of the window: on the landing page its top edge already
  // shows under the hero, and that alone does not mean the visitor came for it.
  useEffect(() => {
    const element = root.current;
    if (!anyDemoIsOn() || !element) return;
    const observer = new IntersectionObserver(
      (entries) => {
        if (!entries.some((entry) => entry.isIntersecting)) return;
        wakeCollector();
        observer.disconnect();
      },
      { rootMargin: "0px 0px -50% 0px" },
    );
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  // The panel that slides out goes when its slide ends, or after the limit.
  useEffect(() => {
    if (!leaving) return;
    const timer = window.setTimeout(() => setLeaving(null), SLIDE_LIMIT_MS);
    return () => window.clearTimeout(timer);
  }, [leaving]);

  const choose = useCallback(
    (slug: PlatformSlug) => {
      if (slug === shown.slug || busy) return;
      const forward = order(slug) > order(shown.slug);
      setLeaving({
        slug: shown.slug,
        motion: forward ? "exit-next" : "exit-previous",
      });
      setShown({ slug, motion: forward ? "enter-next" : "enter-previous" });
      // The platform opens with its first app, whatever was chosen in it before.
      setNamed((before) => ({ slug, turn: before.turn }));
      write(slug);
    },
    [shown.slug, busy, write],
  );

  const chooseApp = useCallback(
    (slug: PlatformSlug, chosen: string) => {
      setNamed((before) => ({ slug, app: chosen, turn: before.turn }));
      write(slug, chosen);
    },
    [write],
  );

  // A visitor who waits for a phone goes on with a web demo. On a platform's own page another
  // platform's demo is another page.
  const openWebDemo = useCallback(
    (from: PlatformSlug) => {
      const target = webDemoInstead(from);
      if (!target) return;
      if (!switchable && target.slug !== from) {
        void navigate({
          to: "/$platform/$demo",
          params: { platform: target.slug, demo: target.app },
          hash: "demo",
        });
        return;
      }
      setNamed((before) => ({ ...target, turn: before.turn + 1 }));
      setLeaving(null);
      setShown((before) =>
        before.slug === target.slug
          ? before
          : { slug: target.slug, motion: null },
      );
      write(target.slug, target.app);
    },
    [switchable, navigate, write],
  );

  // Keyed by platform, so the panel that leaves is the same one that was shown, with its state.
  const slides = leaving ? [leaving, shown] : [shown];

  return (
    <div
      id="demo"
      ref={root}
      className="card relative scroll-mt-24 overflow-hidden p-5 sm:p-8 lg:p-10"
    >
      <div
        className="pointer-events-none absolute -top-24 -right-24 size-72 rounded-full bg-brand-300/30 blur-3xl dark:bg-brand-500/15"
        aria-hidden
      />
      {switchable ? (
        <PlatformTabs current={shown.slug} busy={busy} onChoose={choose} />
      ) : null}
      <div className="relative">
        {slides.map((slide) => {
          const gone = slide === leaving;
          return (
            <div
              key={slide.slug}
              id={switchable ? `demo-panel-${slide.slug}` : undefined}
              role={switchable ? "tabpanel" : undefined}
              aria-labelledby={
                switchable ? `demo-tab-${slide.slug}` : undefined
              }
              aria-hidden={gone || undefined}
              inert={gone || undefined}
              onAnimationEnd={(event) => {
                if (gone && event.target === event.currentTarget)
                  setLeaving(null);
              }}
              className={`${gone ? "pointer-events-none absolute inset-x-0 top-0" : "relative"} ${slide.motion ? `demo-slide-${slide.motion}` : ""}`}
            >
              <PlatformDemo
                slug={slide.slug}
                first={slide.slug === named.slug ? named.app : undefined}
                turn={named.turn}
                onBusy={setBusy}
                onApp={chooseApp}
                onTryAndroid={() => choose("android")}
                onWebDemo={() => openWebDemo(slide.slug)}
              />
            </div>
          );
        })}
      </div>
    </div>
  );
}

/** The tabs of the platform switch, with a pill that slides to the chosen one. */
function PlatformTabs({
  current,
  busy,
  onChoose,
}: {
  current: PlatformSlug;
  busy: boolean;
  onChoose: (slug: PlatformSlug) => void;
}) {
  const list = useRef<HTMLDivElement | null>(null);
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  const [pill, setPill] = useState<{ left: number; width: number } | null>(
    null,
  );

  useLayoutEffect(() => {
    const measure = () => {
      const tab = tabs.current[order(current)];
      if (tab) setPill({ left: tab.offsetLeft, width: tab.offsetWidth });
    };
    measure();
    // Tab widths change when the font arrives and when the window narrows.
    const observer = new ResizeObserver(measure);
    if (list.current) observer.observe(list.current);
    return () => observer.disconnect();
  }, [current]);

  const move = (from: number, step: number) => {
    if (busy) return;
    const next = (from + step + platforms.length) % platforms.length;
    const platform = platforms[next];
    if (!platform) return;
    onChoose(platform.slug);
    tabs.current[next]?.focus();
  };

  return (
    <div
      ref={list}
      role="tablist"
      aria-label="Platform"
      className="relative mb-8 flex w-fit max-w-full gap-1 overflow-x-auto rounded-full bg-slate-100 p-1 ring-1 ring-slate-200 dark:bg-slate-800/70 dark:ring-slate-700"
    >
      {pill ? (
        <span
          className="absolute top-1 bottom-1 rounded-full bg-white shadow-sm ring-1 ring-slate-200 transition-[left,width] duration-[450ms] ease-[cubic-bezier(0.22,1,0.36,1)] motion-reduce:transition-none dark:bg-slate-950 dark:ring-slate-700"
          style={{ left: pill.left, width: pill.width }}
          aria-hidden
        />
      ) : null}
      {platforms.map((platform, index) => {
        const selected = platform.slug === current;
        const locked = busy && !selected;
        return (
          <button
            key={platform.slug}
            ref={(element) => {
              tabs.current[index] = element;
            }}
            type="button"
            role="tab"
            id={`demo-tab-${platform.slug}`}
            aria-selected={selected}
            aria-controls={selected ? `demo-panel-${platform.slug}` : undefined}
            tabIndex={selected ? 0 : -1}
            disabled={locked}
            title={locked ? "Finish or cancel the demo first" : undefined}
            onClick={() => onChoose(platform.slug)}
            onKeyDown={(event) => {
              if (event.key === "ArrowRight" || event.key === "ArrowLeft") {
                event.preventDefault();
                move(index, event.key === "ArrowRight" ? 1 : -1);
              }
            }}
            className={`relative flex shrink-0 items-center gap-2 rounded-full px-3 py-1.5 text-sm font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50 ${
              selected
                ? "text-slate-900 dark:text-white"
                : "text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white"
            } ${selected && !pill ? "bg-white shadow-sm dark:bg-slate-950" : ""}`}
          >
            <PlatformMark
              slug={platform.slug}
              className="size-5 rounded-md text-[0.55rem]"
            />
            {/* On a narrow screen only the chosen tab shows its name; the others keep it for screen readers. */}
            <span className={selected ? undefined : "max-sm:sr-only"}>
              {platform.tabName ?? platform.name}
            </span>
          </button>
        );
      })}
    </div>
  );
}

/** The platform's panel: its phone demo when it has one, otherwise the panel that says it is on its way. */
function PlatformDemo({
  slug,
  first,
  turn,
  onBusy,
  onApp,
  onTryAndroid,
  onWebDemo,
}: {
  slug: PlatformSlug;
  /** The app to open with, by its slug, when the page's address named one. */
  first?: string;
  /** Changes when a fragment names another of the platform's apps. */
  turn: number;
  onBusy: (busy: boolean) => void;
  /** The visitor switched to another of the platform's apps, named by its slug. */
  onApp: (slug: PlatformSlug, app: string) => void;
  onTryAndroid: () => void;
  /** The visitor chose a web demo over waiting for a phone. */
  onWebDemo: () => void;
}) {
  const platform = platforms[order(slug)];
  const apps = phoneApps(slug);
  if (!platform) return null;
  if (!hasPhoneDemo(slug))
    return (
      <PlannedDemo
        platform={platform}
        screen={apps[0]?.screen}
        inset={apps[0]?.inset}
        onTryAndroid={onTryAndroid}
      />
    );
  // Keyed by the turn, so a fragment that names another app opens it. The visitor's own switch
  // leaves the turn as it is: the switch stays, with the focus on its tab.
  if (apps.length > 1)
    return (
      <PhoneSwitch
        key={turn}
        platform={platform}
        apps={apps}
        first={first}
        onBusy={onBusy}
        onApp={(app) => onApp(slug, app)}
        onWebDemo={onWebDemo}
      />
    );
  return apps[0] ? (
    <PhoneDemo
      platform={platform}
      app={apps[0]}
      onBusy={onBusy}
      onWebDemo={onWebDemo}
    />
  ) : null;
}

const OS_NAME: Record<PhoneOs, string> = {
  android: "Android",
  ios: "iOS",
  web: "the web",
};
/** The same, as a tab of the switch. */
const OS_TAB: Record<PhoneOs, string> = {
  android: "Android",
  ios: "iOS",
  web: "Web",
};

/**
 * Where a demo's app runs: in a window of its own, as Appetize's Free plan asks, and as a phone does
 * that could not start in the page; in Appetize's frame in the page; or, for a web build, in a frame
 * of the page with no phone at all.
 */
type Run = "window" | "embed" | "web";

/**
 * The panel's columns: the story, then the app when it is in the page, then the replay. With a web
 * build the two phones stand side by side under the story until the window is wide enough for all three.
 */
const GRID: Record<Run, string> = {
  window: "lg:grid-cols-[1fr_auto]",
  embed: "lg:grid-cols-[1fr_auto_auto]",
  web: "lg:grid-cols-[auto_auto] lg:justify-center xl:grid-cols-[1fr_auto_auto] xl:justify-normal",
};
const FLAVOR_NAME: Record<AppFlavor, string> = {
  bare: "React Native",
  expo: "Expo",
};

/** What the panels call an app's maker: its flavor when the platform has more than one, otherwise the platform. */
function makerName(platform: Platform, app: PhoneApp, flavors: number): string {
  return flavors > 1 && app.flavor ? FLAVOR_NAME[app.flavor] : platform.name;
}

/** One small switch of a platform's apps: React Native or Expo, or Android or iOS. */
function AppTabs<T extends string>({
  label,
  idPrefix,
  options,
  current,
  busy,
  panel,
  onChoose,
}: {
  label: string;
  idPrefix: string;
  options: { value: T; name: string }[];
  current: T;
  busy: boolean;
  panel: string;
  onChoose: (value: T) => void;
}) {
  const tabs = useRef<(HTMLButtonElement | null)[]>([]);
  const move = (from: number, step: number) => {
    if (busy) return;
    const next = (from + step + options.length) % options.length;
    const option = options[next];
    if (!option) return;
    onChoose(option.value);
    tabs.current[next]?.focus();
  };
  return (
    <div
      role="tablist"
      aria-label={label}
      className="flex w-fit gap-1 rounded-full bg-slate-100 p-1 ring-1 ring-slate-200 dark:bg-slate-800/70 dark:ring-slate-700"
    >
      {options.map((option, index) => {
        const selected = option.value === current;
        const locked = busy && !selected;
        return (
          <button
            key={option.value}
            ref={(element) => {
              tabs.current[index] = element;
            }}
            type="button"
            role="tab"
            id={`${idPrefix}-${option.value}`}
            aria-selected={selected}
            aria-controls={selected ? panel : undefined}
            tabIndex={selected ? 0 : -1}
            disabled={locked}
            title={locked ? "Finish or cancel the demo first" : undefined}
            onClick={() => onChoose(option.value)}
            onKeyDown={(event) => {
              if (event.key === "ArrowRight" || event.key === "ArrowLeft") {
                event.preventDefault();
                move(index, event.key === "ArrowRight" ? 1 : -1);
              }
            }}
            className={`rounded-full px-3.5 py-1 text-xs font-medium transition-colors disabled:cursor-not-allowed disabled:opacity-50 ${
              selected
                ? "bg-white text-slate-900 shadow-sm ring-1 ring-slate-200 dark:bg-slate-950 dark:text-white dark:ring-slate-700"
                : "text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white"
            }`}
          >
            {option.name}
          </button>
        );
      })}
    </div>
  );
}

/**
 * A platform with more than one example app: small switches above the chosen app's demo, one between its
 * apps (React Native or Expo) when it has more than one, and one between Android and iOS. Switching
 * apps keeps the phone. An app with no demo yet says it is on its way. The switches do not switch while a
 * demo is starting or recording, and switching ends the other app's demo, as switching platforms does.
 */
function PhoneSwitch({
  platform,
  apps,
  first: named,
  onBusy,
  onApp,
  onWebDemo,
}: {
  platform: Platform;
  apps: PhoneApp[];
  /** The app to open with, by its slug, when the page's address named one: it opens even with no demo yet. */
  first?: string;
  onBusy: (busy: boolean) => void;
  /** The visitor switched to another app, named by its slug. */
  onApp: (app: string) => void;
  onWebDemo: () => void;
}) {
  const flavors = [...new Set(apps.map((each) => each.flavor ?? "bare"))];
  const [choice, setChoice] = useState(() => {
    const first =
      apps.find((each) => appSlug(each) === named) ??
      apps.find(appHasPhoneDemo) ??
      apps[0];
    return { flavor: first?.flavor ?? "bare", os: first?.os ?? "android" } as {
      flavor: AppFlavor;
      os: PhoneOs;
    };
  });
  const [busy, setBusy] = useState(false);
  const flavorOf = (each: PhoneApp) => each.flavor ?? "bare";
  // The app of a choice: a flavor with no app for the phone gives its first.
  const appOf = (of: { flavor: AppFlavor; os: PhoneOs }) => {
    const sameFlavor = apps.filter((each) => flavorOf(each) === of.flavor);
    return (
      sameFlavor.find((each) => each.os === of.os) ?? sameFlavor[0] ?? apps[0]
    );
  };
  const ofFlavor = apps.filter((each) => flavorOf(each) === choice.flavor);
  const app = appOf(choice);

  const report = useCallback(
    (value: boolean) => {
      setBusy(value);
      onBusy(value);
    },
    [onBusy],
  );

  if (!app) return null;
  // The demo a panel without one points to: the same app on the other phone first, then any.
  const other =
    ofFlavor.find((each) => each !== app && appHasPhoneDemo(each)) ??
    apps.find((each) => each !== app && appHasPhoneDemo(each));
  const panel = `demo-${platform.slug}-panel-${flavorOf(app)}-${app.os}`;
  const choose = (next: { flavor: AppFlavor; os: PhoneOs }) => {
    if (busy) return;
    setChoice(next);
    const chosen = appOf(next);
    if (chosen && chosen !== app) onApp(appSlug(chosen));
  };

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-center gap-2">
        {flavors.length > 1 ? (
          <AppTabs
            label={`${platform.name} app`}
            idPrefix={`demo-${platform.slug}-app`}
            options={flavors.map((flavor) => ({
              value: flavor,
              name: FLAVOR_NAME[flavor],
            }))}
            current={flavorOf(app)}
            busy={busy}
            panel={panel}
            onChoose={(flavor) => choose({ flavor, os: app.os })}
          />
        ) : null}
        {ofFlavor.length > 1 ? (
          <AppTabs
            label={`${makerName(platform, app, flavors.length)} on`}
            idPrefix={`demo-${platform.slug}-os`}
            options={ofFlavor.map((each) => ({
              value: each.os,
              name: OS_TAB[each.os],
            }))}
            current={app.os}
            busy={busy}
            panel={panel}
            onChoose={(os) => choose({ flavor: flavorOf(app), os })}
          />
        ) : null}
      </div>
      <div
        id={panel}
        role="tabpanel"
        aria-labelledby={`demo-${platform.slug}-os-${app.os}`}
      >
        {appHasPhoneDemo(app) ? (
          // Keyed by app, so a switch starts the other app's demo afresh and ends this one's.
          <PhoneDemo
            key={panel}
            platform={platform}
            app={app}
            onBusy={report}
            onWebDemo={onWebDemo}
          />
        ) : (
          <PlannedDemo
            key={panel}
            platform={platform}
            maker={makerName(platform, app, flavors.length)}
            os={app.os}
            liveOn={
              other
                ? flavorOf(other) === flavorOf(app)
                  ? {
                      label: `it on ${OS_NAME[other.os]}`,
                      does: `as it does on ${OS_NAME[other.os]}`,
                    }
                  : {
                      label: `${FLAVOR_NAME[flavorOf(other)]} on ${OS_NAME[other.os]}`,
                      does: `as ${FLAVOR_NAME[flavorOf(other)]} does on ${OS_NAME[other.os]}`,
                    }
                : undefined
            }
            screen={app.screen}
            inset={app.inset}
            onTryAndroid={() =>
              other
                ? choose({ flavor: flavorOf(other), os: other.os })
                : undefined
            }
          />
        )}
      </div>
    </div>
  );
}

/** A platform with no demo yet, or one of its apps: what its SDK records or will record, and a phone that waits for it. */
function PlannedDemo({
  platform,
  maker,
  os,
  liveOn,
  screen,
  inset,
  onTryAndroid,
}: {
  platform: Platform;
  /** Who made the app this panel is for, such as Expo, when the platform has more than one. */
  maker?: string;
  /** The phone this panel is for, when the platform has an app for each. */
  os?: PhoneOs;
  /** The demo the button opens, when it is not the Android platform's: its button's words and the sentence's. */
  liveOn?: { label: string; does: string };
  screen?: { width: number; height: number };
  /** The room the phone keeps clear around the screen, when the app's screen has no status bar. */
  inset?: { top: number; bottom: number };
  onTryAndroid: () => void;
}) {
  const slug = platform.slug;
  const phone = usePhoneSize(screen, inset);
  const who = maker ?? platform.name;
  const name = os ? `${who} demo on ${OS_NAME[os]}` : `${who} demo`;
  return (
    <div className="relative grid items-center gap-10 lg:grid-cols-[1fr_auto]">
      <div className="max-w-md">
        <p className="eyebrow">{platform.statusLabel}</p>
        <h2 className="mt-3 text-3xl font-semibold tracking-tight text-slate-900 sm:text-4xl dark:text-white">
          The {name} is on its way.
        </h2>
        <p className="mt-4 text-sm text-slate-600 dark:text-slate-300">
          {platform.summary}{" "}
          {platform.status === "recording"
            ? "Its example app will run here"
            : "Once it records, its example app runs here"}
          , replayed as you use it,{" "}
          {liveOn ? liveOn.does : "as the Android one does today"}.
        </p>
        <div className="mt-8 flex flex-wrap gap-3">
          <button
            type="button"
            className="button-primary"
            onClick={onTryAndroid}
          >
            <CirclePlay className="size-4" aria-hidden />
            {liveOn ? `Try ${liveOn.label}` : "Try the Android demo"}
          </button>
          <Link
            to="/$platform"
            params={{ platform: slug }}
            className="button-secondary"
          >
            {platform.status === "recording"
              ? `More about ${platform.name}`
              : `${platform.name} plans`}
            <ArrowRight className="size-4" aria-hidden />
          </Link>
        </div>
      </div>
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        inset={phone.inset}
        label={`The ${platform.name} example app, once its demo is here`}
      >
        <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
          <PlatformMark slug={slug} className="size-16 rounded-2xl text-xl" />
          <p className="text-base font-semibold text-slate-800">
            {os ? `${who} on ${OS_NAME[os]}` : platform.name}
          </p>
          <p className="rounded-full bg-slate-200/70 px-3 py-1 text-xs font-medium text-slate-600">
            {platform.statusLabel}
          </p>
        </div>
      </PhoneFrame>
    </div>
  );
}

/**
 * A platform's live demo, with its example app on Appetize, or its web build in a frame of the page.
 * It tells the section when a demo is starting or recording.
 */
function PhoneDemo({
  platform,
  app,
  onBusy,
  onWebDemo,
}: {
  platform: Platform;
  app: PhoneApp;
  onBusy: (busy: boolean) => void;
  /** The visitor chose a web demo over waiting for a phone. */
  onWebDemo: () => void;
}) {
  const on = appDemoIsOn(app);
  const [state, setState] = useState<State>(() =>
    on ? { kind: "ready" } : { kind: "unavailable", reason: "off" },
  );
  const sample = useSampleReplay(app.sample);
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

  // Starting: a hint about Appetize's queue, then give up.
  const startingToken = state.kind === "starting" ? state.token : null;
  useEffect(() => {
    if (startingToken === null) return;
    const token = startingToken;
    const hint = window.setTimeout(
      () =>
        setState((before) =>
          before.kind === "starting" && before.token === token
            ? { ...before, queueHint: true }
            : before,
        ),
      demo.queueHintSeconds * 1000,
    );
    const giveUp = window.setTimeout(() => {
      // A frame that never answered may never answer: the next try opens the phone in the window.
      if (run === "embed" && !alive.current) embedFailure.mark();
      closePhone();
      setState((before) =>
        before.kind === "starting" && before.token === token
          ? { kind: "unavailable", reason: "no-phone" }
          : before,
      );
    }, demo.giveUpSeconds * 1000);
    return () => {
      window.clearTimeout(hint);
      window.clearTimeout(giveUp);
    };
    // A phone that moves from the page to the window gets the whole wait again.
  }, [startingToken, run, closePhone]);

  // Live: five seconds after the demo length, the page ends the phone's session.
  useEffect(() => {
    if (state.kind !== "live") return;
    const { token, endsAt } = state;
    const timer = window.setTimeout(
      () => {
        closePhone();
        setState((before) =>
          before.kind === "live" && before.token === token
            ? { kind: "ended", token }
            : before,
        );
      },
      endsAt + 5000 - Date.now(),
    );
    return () => window.clearTimeout(timer);
  }, [state, closePhone]);

  // The visitor may close the window sooner.
  useEffect(() => {
    if (state.kind !== "starting" && state.kind !== "live") return;
    const timer = window.setInterval(() => {
      if (!popup.current?.closed) return;
      popup.current = null;
      setState((before) => {
        if (before.kind === "starting") return { kind: "ready" };
        if (before.kind === "live")
          return { kind: "ended", token: before.token };
        return before;
      });
    }, 1000);
    return () => window.clearInterval(timer);
  }, [state.kind]);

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
  const callbacks = {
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

  return (
    <div className={`relative grid items-center gap-10 ${GRID[run]}`}>
      <div
        className={
          run === "web" ? "max-w-md lg:col-span-2 xl:col-span-1" : "max-w-md"
        }
      >
        <Story
          name={platform.name}
          run={run}
          fellBack={appetize.mode === "embed" && run === "window"}
          state={state}
          webDemo={
            instead ? (platformBySlug(instead.slug)?.name ?? null) : null
          }
          onStart={start}
          onWebDemo={goToWeb}
          onCancel={cancel}
          onStop={stop}
          onReopen={reopen}
          onFocus={() => popup.current?.focus()}
        />
      </div>
      {webUrl !== null ? (
        <div ref={webApp} className="scroll-my-24">
          <PhoneFrame
            width={phone.width}
            height={phone.height}
            inset={phone.inset}
            label={`The ${platform.name} app, running in your browser`}
          >
            {frame ? (
              // The frame is a phone's size to the app, and scaled to the replay's size on the page, so the
              // recording has the replay's shape. Keyed by its address, so each demo starts the app afresh.
              <iframe
                key={frame}
                title={`The ${platform.name} demo app`}
                src={frame}
                sandbox={WEB_DEMO_SANDBOX}
                referrerPolicy="no-referrer"
                className="origin-top-left border-0"
                style={{
                  width: app.screen.width,
                  height: app.screen.height,
                  transform: `scale(${phone.width / app.screen.width})`,
                }}
              />
            ) : (
              <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
                <PlatformMark
                  slug={platform.slug}
                  className="size-16 rounded-2xl text-xl"
                />
                <p className="text-sm text-slate-600">
                  {state.kind === "ended"
                    ? "The app has stopped."
                    : "Press Start, and the app runs here."}
                </p>
              </div>
            )}
          </PhoneFrame>
        </div>
      ) : null}
      {embed ? (
        <div ref={webApp} className="scroll-my-24">
          <PhoneFrame
            width={phone.width}
            height={phone.height}
            inset={phone.inset}
            label={`The ${platform.name} app, running in Appetize`}
          >
            {phoneOn ? (
              <>
                {/* Keyed by the demo's token, so each demo has a frame, and a phone, of its own. */}
                <iframe
                  key={phoneOn}
                  id={iframeId}
                  title={`The ${platform.name} demo app in Appetize`}
                  src={appetizeEmbedUrl(app, app.publicKey ?? "")}
                  className="size-full border-0"
                  allow="clipboard-write"
                />
                {/* Appetize's frame opens with a button of its own that starts a phone with no token. */}
                {phoneUp ? null : (
                  <div
                    className="absolute inset-0 flex items-center justify-center bg-slate-950/60"
                    role="status"
                  >
                    <LoaderCircle
                      className="size-8 animate-spin text-white"
                      aria-hidden
                    />
                    <span className="sr-only">The phone is starting.</span>
                  </div>
                )}
              </>
            ) : (
              <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
                <PlatformMark
                  slug={platform.slug}
                  className="size-16 rounded-2xl text-xl"
                />
                <p className="text-sm text-slate-600">
                  {state.kind === "ended"
                    ? "The phone is off."
                    : "Press Start, and the phone comes on here."}
                </p>
              </div>
            )}
          </PhoneFrame>
        </div>
      ) : null}
      <div ref={replay}>
        <Screen
          state={state}
          sample={sample}
          slug={app.sample ? null : platform.slug}
          phone={phone}
          web={run === "web"}
          callbacks={callbacks}
        />
      </div>
    </div>
  );
}

/** The replay's screen. `slug` names the platform when its app has no sample replay: the screen then waits for Start. */
function Screen({
  state,
  sample,
  slug,
  phone,
  web = false,
  callbacks,
}: {
  state: State;
  sample: ReplayEvent[] | null;
  slug: PlatformSlug | null;
  phone: PhoneSize;
  /** The app runs in a frame of the page, not on a phone. */
  web?: boolean;
  callbacks: Parameters<typeof LivePlayer>[0]["callbacks"];
}) {
  const seconds = useSeconds(state.kind === "live" ? state.endsAt : null);

  if (state.kind === "starting" || state.kind === "live") {
    return (
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        inset={phone.inset}
        label={
          state.kind === "live"
            ? "Your session, replayed live"
            : web
              ? "Waiting for the app"
              : "Waiting for your phone"
        }
        overlay={
          state.kind === "starting" ? (
            <div className="flex flex-col items-center gap-3 px-6 text-center text-sm text-slate-600">
              <LoaderCircle
                className="size-7 animate-spin text-brand-600"
                aria-hidden
              />
              {web ? "Starting the app…" : "Starting the phone…"}
            </div>
          ) : (
            <span className="absolute top-8 right-3 flex items-center gap-1.5 rounded-full bg-rose-600 px-2.5 py-1 text-[11px] font-semibold tracking-wide text-white shadow">
              <span
                className="size-1.5 animate-pulse rounded-full bg-white"
                aria-hidden
              />
              LIVE · {timeLeft(seconds, Boolean(web))}
            </span>
          )
        }
      >
        <LivePlayer
          streamUrl={`${collectorUrl}/demo/${state.token}/live`}
          width={phone.width}
          height={phone.height}
          callbacks={callbacks}
        />
      </PhoneFrame>
    );
  }

  if (state.kind === "ended")
    return <EndedReplay token={state.token} phone={phone} web={web} />;

  if (slug) {
    return (
      <PhoneFrame
        width={phone.width}
        height={phone.height}
        inset={phone.inset}
        label="Your replay plays here"
      >
        <div className="flex size-full flex-col items-center justify-center gap-4 bg-slate-50 px-8 text-center">
          <PlatformMark slug={slug} className="size-16 rounded-2xl text-xl" />
          <p className="text-sm text-slate-600">
            Press Start, and your session replays here.
          </p>
        </div>
      </PhoneFrame>
    );
  }

  return (
    <PhoneFrame
      width={phone.width}
      height={phone.height}
      inset={phone.inset}
      label="A sample replay, recorded with the same app"
    >
      {sample ? (
        <ReplayPlayer
          events={sample}
          width={phone.width}
          height={phone.height}
          loop
        />
      ) : (
        <div className="flex size-full items-center justify-center">
          <LoaderCircle
            className="size-6 animate-spin text-brand-600"
            aria-hidden
          />
        </div>
      )}
    </PhoneFrame>
  );
}

/** The whole recording, once the demo has ended. One made on the web starts by itself: its first frame is the page before the app drew. */
function EndedReplay({
  token,
  phone,
  web,
}: {
  token: string;
  phone: PhoneSize;
  web: boolean;
}) {
  const [events, setEvents] = useState<ReplayEvent[] | null>(null);
  const [failed, setFailed] = useState(false);
  useEffect(() => {
    let cancelled = false;
    fetch(`${collectorUrl}/demo/${token}`)
      .then((response) =>
        response.ok
          ? (response.json() as Promise<{ events: ReplayEvent[] }>)
          : Promise.reject(new Error(String(response.status))),
      )
      .then((body) => {
        if (!cancelled) setEvents(body.events);
      })
      .catch(() => {
        if (!cancelled) setFailed(true);
      });
    return () => {
      cancelled = true;
    };
  }, [token]);

  return (
    <PhoneFrame
      width={phone.width}
      height={phone.height}
      inset={phone.inset}
      extra={CONTROLLER_HEIGHT}
      label="Your whole session"
    >
      {events ? (
        <ReplayPlayer
          events={events}
          width={phone.width}
          height={phone.height}
          controls
          autoPlay={web}
        />
      ) : (
        <div className="flex size-full items-center justify-center px-6 text-center text-sm text-slate-600">
          {failed ? (
            "Your replay could not be loaded."
          ) : (
            <LoaderCircle
              className="size-6 animate-spin text-brand-600"
              aria-hidden
            />
          )}
        </div>
      )}
    </PhoneFrame>
  );
}

function Story({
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
