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

import { useNavigate } from "@tanstack/react-router";
import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
} from "react";

import {
  anyDemoIsOn,
  demoInFragment,
  hasPhoneDemo,
  phoneApps,
  webDemoInstead,
} from "../../lib/demos.ts";
import { wakeCollector } from "../../lib/wake.ts";
import { platforms } from "../../site.config.ts";
import type { PlatformSlug } from "../../site.config.ts";
import { order } from "./order.ts";
import { PhoneDemo } from "./PhoneDemo.tsx";
import { PhoneSwitch } from "./PhoneSwitch.tsx";
import { PlannedDemo } from "./PlannedDemo.tsx";
import { PlatformTabs } from "./PlatformTabs.tsx";

/**
 * The longest the panel that slides out stays, in milliseconds: it goes when its slide ends, and
 * this is for a slide that never ends, as in a tab in the background. styles.css holds the slide's length.
 */
const SLIDE_LIMIT_MS = 1500;

type Motion = "enter-next" | "enter-previous" | "exit-next" | "exit-previous";

type Slide = { slug: PlatformSlug; motion: Motion | null };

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
