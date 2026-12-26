// Everything about the site that changes without a code change: the name, the
// addresses, the Appetize app, the demo and each platform's status. Changing the
// collector's address or a platform's status is a change to this file only, and
// changing the Appetize plan is a change to a build setting it reads.

export type PlatformSlug =
  "android" | "ios" | "flutter" | "react-native" | "kmp";

export interface Platform {
  slug: PlatformSlug;
  name: string;
  /** The name on its tab above the demo, when it differs from `name`. */
  tabName?: string;
  /** One line on the SDK, shown on the landing page and on the platform's page. */
  summary: string;
  status: "recording" | "planned";
  statusLabel: string;
}

export const site = {
  name: "rrmobile",
  url: "https://www.rrmobile.io",
  tagline: "Session replay for mobile apps",
  /**
   * The picture other sites show beside a link to a page: public/social-card.png. The docs name it
   * too, in specs/.vitepress/config.mts.
   */
  card: {
    path: "/social-card.png",
    width: 1200,
    height: 630,
    alt: "rrmobile: session replay for mobile apps, from structure and not screenshots, beside a phone that shows a replay",
  },
  /** The GitHub repo. Links to it are left out while this is null. */
  repoUrl: "https://github.com/rrmobile-io/rrmobile" as string | null,
};

/**
 * The deployed collector that receives the demo's recordings and serves them by token.
 * `VITE_COLLECTOR_URL` points the site at another one while it is developed.
 */
export const collectorUrl: string =
  (import.meta.env?.VITE_COLLECTOR_URL as string | undefined) ??
  "https://collector.rrmobile.io";

/** A Google Analytics 4 measurement ID, or null when the value is not one. */
export function measurementId(value: unknown): string | null {
  return typeof value === "string" && /^G-[A-Z0-9]+$/.test(value)
    ? value
    : null;
}

/**
 * Google Analytics, which loads only for a visitor who accepts (public/analytics.js). While the ID is
 * null the site counts nobody and asks nothing. `VITE_GA_MEASUREMENT_ID` sets it in a build; the
 * website workflow takes it from the repository variable `GA_MEASUREMENT_ID`.
 */
export const analytics = {
  measurementId: measurementId(import.meta.env?.VITE_GA_MEASUREMENT_ID),
};

/** Where an example app runs: on a phone from Appetize, or as its web build in the visitor's own browser. */
export type PhoneOs = "android" | "ios" | "web";

/** Which of a platform's example apps: React Native's bare app or its Expo app. */
export type AppFlavor = "bare" | "expo";

/** An example app on Appetize, for its platform's live demo. */
export interface PhoneApp {
  /** The phone it runs on, or the web, which names its tab when a platform has an app for each. */
  os: PhoneOs;
  /** Which example app it is, which names its tab when a platform has more than one. Only React Native has two. */
  flavor?: AppFlavor;
  /**
   * The Appetize app's public key. Its demo is off while this is null. `VITE_APPETIZE_PUBLIC_KEY_ANDROID`,
   * `VITE_APPETIZE_PUBLIC_KEY_IOS`, `VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_ANDROID`,
   * `VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_IOS`, `VITE_APPETIZE_PUBLIC_KEY_EXPO_ANDROID`,
   * `VITE_APPETIZE_PUBLIC_KEY_EXPO_IOS`, `VITE_APPETIZE_PUBLIC_KEY_FLUTTER_ANDROID`,
   * `VITE_APPETIZE_PUBLIC_KEY_FLUTTER_IOS`, `VITE_APPETIZE_PUBLIC_KEY_KMP_ANDROID` and
   * `VITE_APPETIZE_PUBLIC_KEY_KMP_IOS` set them in a build; the website workflow takes them from the
   * repository variables of the same names without `VITE_`.
   */
  publicKey: string | null;
  /**
   * For an app that runs on the web: where its web build is served. The page shows it in a frame,
   * with no phone from Appetize. Its demo is off while this is null. `VITE_FLUTTER_WEB_DEMO_URL` sets
   * the Flutter app's in a build and `VITE_KMP_WEB_DEMO_URL` the Kotlin Multiplatform app's; the
   * website workflow takes them from the repository variables `FLUTTER_WEB_DEMO_URL` and
   * `KMP_WEB_DEMO_URL`.
   */
  webUrl?: string | null;
  /**
   * Room the drawn phone keeps clear above and below the screen, in the recording's own units, for an
   * app whose screen has no status bar: a web build. A phone's own recording holds its status bar.
   */
  inset?: { top: number; bottom: number };
  /** Appetize's name for the phone. Not used on the web. */
  device: string;
  /** The OS version, pinned to one the SDK was checked on. Null leaves it to Appetize. */
  osVersion: string | null;
  /**
   * The app's screen in the recording's own units: the shape of the replay, and of the phone's window.
   * On the web it is the size of the frame the app runs in, which the page scales to the replay's.
   */
  screen: { width: number; height: number };
  /** A recording of the app's shop, converted to rrweb events, that plays while no demo runs. Null when there is none. */
  sample: string | null;
  /** With no key: the sample replay and a note that the demo opens soon, or the panel that says it is on its way. */
  withoutKey: "sample" | "planned";
}

/** A key from the build's environment, or null when it is not set. */
function key(value: unknown): string | null {
  return typeof value === "string" && value !== "" ? value : null;
}

/**
 * The address of an example app's web build, or null when it is not set or is not one: `https`, or
 * `http` on this machine, for a build served while the site is developed. It ends with a `/`.
 */
export function webAddress(value: unknown): string | null {
  if (typeof value !== "string" || value === "") return null;
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    return null;
  }
  const local =
    url.protocol === "http:" &&
    (url.hostname === "localhost" || url.hostname === "127.0.0.1");
  if (url.protocol !== "https:" && !local) return null;
  if (
    url.username !== "" ||
    url.password !== "" ||
    url.search !== "" ||
    url.hash !== ""
  )
    return null;
  return url.href.endsWith("/") ? url.href : `${url.href}/`;
}

/** The screens of the phones the demo runs on, in the recording's own units. */
const ANDROID_SCREEN = { width: 411.4, height: 914.3 };
const IOS_SCREEN = { width: 402, height: 874 };
/**
 * The frame a web build runs in: a phone's screen without its status bar, so the app lays out as it
 * does on one. A page has no status bar, so the phone drawn around it keeps WEB_INSET clear, above
 * for its camera and below for its corners; with it the phone is as tall as Android's.
 */
const WEB_SCREEN = { width: 412, height: 851 };
const WEB_INSET = { top: 40, bottom: 24 };

/** Where a demo's phone runs: in a small window of its own, or in a frame of the page. */
export type AppetizeMode = "window" | "embed";

/**
 * The mode a build was told: `embed` when the value says so, and `window` for anything else,
 * so a build that was told nothing works on every Appetize plan.
 */
export function appetizeMode(value: unknown): AppetizeMode {
  return value === "embed" ? "embed" : "window";
}

export const appetize = {
  /**
   * `window` works on every Appetize plan, the Free one included; `embed` needs a plan that allows
   * embedding. `VITE_APPETIZE_MODE` sets it in a build; the website workflow takes it from the
   * repository variable `APPETIZE_MODE`. In `embed` a phone that cannot start in the page opens
   * in the window instead.
   */
  mode: appetizeMode(import.meta.env?.VITE_APPETIZE_MODE),
  /**
   * Each platform's example apps, in the order of their tabs. React Native has four: its bare app,
   * apps/react-native, and its Expo app, apps/react-native-expo, each built for Android and for iOS.
   * Flutter has three: its one app, apps/flutter, built for Android, for iOS and for the web.
   * Kotlin Multiplatform has three too: its one app, apps/kmp, built for the same three.
   */
  apps: {
    android: [
      {
        os: "android",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_ANDROID),
        device: "pixel7",
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: "/sample-replay.json",
        withoutKey: "sample",
      },
    ],
    ios: [
      {
        os: "ios",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_IOS),
        device: "iphone17pro",
        osVersion: "26.0",
        screen: IOS_SCREEN,
        sample: "/sample-replay-ios.json",
        withoutKey: "planned",
      },
    ],
    "react-native": [
      {
        os: "android",
        flavor: "bare",
        publicKey: key(
          import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_ANDROID,
        ),
        device: "pixel7",
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "ios",
        flavor: "bare",
        publicKey: key(
          import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_IOS,
        ),
        device: "iphone17pro",
        osVersion: "26.0",
        screen: IOS_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "android",
        flavor: "expo",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_EXPO_ANDROID),
        device: "pixel7",
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "ios",
        flavor: "expo",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_EXPO_IOS),
        device: "iphone17pro",
        osVersion: "26.0",
        screen: IOS_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
    ],
    flutter: [
      {
        os: "android",
        publicKey: key(
          import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_FLUTTER_ANDROID,
        ),
        device: "pixel7",
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "ios",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_FLUTTER_IOS),
        device: "iphone17pro",
        osVersion: "26.0",
        screen: IOS_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "web",
        publicKey: null,
        webUrl: webAddress(import.meta.env?.VITE_FLUTTER_WEB_DEMO_URL),
        device: "browser",
        osVersion: null,
        screen: WEB_SCREEN,
        inset: WEB_INSET,
        sample: null,
        withoutKey: "planned",
      },
    ],
    kmp: [
      {
        os: "android",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_KMP_ANDROID),
        device: "pixel7",
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "ios",
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_KMP_IOS),
        device: "iphone17pro",
        osVersion: "26.0",
        screen: IOS_SCREEN,
        sample: null,
        withoutKey: "planned",
      },
      {
        os: "web",
        publicKey: null,
        webUrl: webAddress(import.meta.env?.VITE_KMP_WEB_DEMO_URL),
        device: "browser",
        osVersion: null,
        screen: WEB_SCREEN,
        inset: WEB_INSET,
        sample: null,
        withoutKey: "planned",
      },
    ],
  } as Partial<Record<PlatformSlug, PhoneApp[]>>,
};

export const demo = {
  enabled: true,
  /** How long a demo records on a phone. The app stops at the same length. */
  seconds: 30,
  /**
   * How long a demo records on the web, where the app runs in the visitor's own browser and no
   * phone is rented for it. The app stops at the same length, and the collector's stream must
   * outlast it.
   */
  webSeconds: 120,
  /** How long the page waits for the first events before it gives up. */
  giveUpSeconds: 120,
  /** When the page says the visitor may be in Appetize's queue. */
  queueHintSeconds: 30,
  /** How long recordings are kept, as the privacy note says. */
  keptDays: 7,
};

/** The address of a platform's demo with no app named: `/android/demo`. */
export const DEMO_ADDRESS = "demo";

/** The part of an address that names one of a platform's apps: `web` in `/flutter/web`, `expo-ios` in `/react-native/expo-ios`. */
export function appSlug(app: PhoneApp): string {
  return app.flavor && app.flavor !== "bare"
    ? `${app.flavor}-${app.os}`
    : app.os;
}

/**
 * The addresses of a platform's demo, each the last part of `/<platform>/<address>`: `demo`, and
 * one for each app when the platform has more than one. A platform with no app has none.
 */
export function demoAddresses(slug: PlatformSlug): string[] {
  const apps = phoneApps(slug);
  if (!apps.length) return [];
  return [DEMO_ADDRESS, ...(apps.length > 1 ? apps.map(appSlug) : [])];
}

/** The app a demo address names, as its slug, or undefined for `demo` and for an address the platform lacks. */
export function appSlugAt(
  slug: PlatformSlug,
  address: string,
): string | undefined {
  return phoneApps(slug).length > 1
    ? phoneApps(slug)
        .map(appSlug)
        .find((each) => each === address)
    : undefined;
}

/**
 * The demo a fragment of the landing page names, as an address names one on a platform's page:
 * `#flutter` is Flutter's demo and `#flutter/web` its web build, as `#kmp/web` is Kotlin Multiplatform's. Null for any other fragment.
 */
export function demoInFragment(
  fragment: string,
): { slug: PlatformSlug; app?: string } | null {
  const [platform = "", address, ...more] = fragment
    .replace(/^#/, "")
    .split("/");
  const found = platformBySlug(platform);
  if (!found || more.length) return null;
  if (address === undefined) return { slug: found.slug };
  return demoAddresses(found.slug).includes(address)
    ? { slug: found.slug, app: appSlugAt(found.slug, address) }
    : null;
}

const DEMO_OS: Record<PhoneOs, string> = {
  android: "on Android",
  ios: "on iOS",
  web: "on the web",
};

/** The title of a demo address's page: "Flutter demo on the web", "Expo demo on iOS", "Android demo". */
export function demoTitle(slug: PlatformSlug, address: string): string {
  const name = platformBySlug(slug)?.name ?? slug;
  const app = phoneApps(slug).find(
    (each) => appSlug(each) === appSlugAt(slug, address),
  );
  if (!app) return `${name} demo`;
  return `${app.flavor === "expo" ? "Expo" : name} demo ${DEMO_OS[app.os]}`;
}

/** How long a demo records: on the web, or on a phone. */
export function demoSeconds(web: boolean): number {
  return web ? demo.webSeconds : demo.seconds;
}

/** A demo's length in words: "30 seconds", "2 minutes", "90 seconds". */
export function demoLength(web: boolean): string {
  const seconds = demoSeconds(web);
  if (seconds % 60) return `${seconds} seconds`;
  const minutes = seconds / 60;
  return minutes === 1 ? "1 minute" : `${minutes} minutes`;
}

/** The platform's example apps on Appetize, one per phone; none when it has no demo. */
export function phoneApps(slug: PlatformSlug): PhoneApp[] {
  return appetize.apps[slug] ?? [];
}

/** Whether the app has somewhere to run: its Appetize app, or the address of its web build. */
function appCanRun(app: PhoneApp): boolean {
  return app.publicKey !== null || (app.webUrl ?? null) !== null;
}

/** Whether a visitor can start this app's live demo. */
export function appDemoIsOn(app: PhoneApp): boolean {
  return demo.enabled && appCanRun(app);
}

/** Whether this app shows its phone demo: the live demo, or its sample replay while the demo is off. */
export function appHasPhoneDemo(app: PhoneApp): boolean {
  return appCanRun(app) || (app.withoutKey === "sample" && app.sample !== null);
}

/** The hosts of the web builds the demo can show in a frame, for the notes that name them. */
export function webDemoHosts(): string[] {
  const hosts = Object.values(appetize.apps)
    .flat()
    .map((app) => (app.webUrl ? new URL(app.webUrl).host : null))
    .filter((host): host is string => host !== null);
  return [...new Set(hosts)];
}

/** The platforms whose web build the demo can show in a frame, in the order of their tabs. */
export function webDemoPlatforms(): Platform[] {
  return platforms.filter((platform) =>
    phoneApps(platform.slug).some((app) => (app.webUrl ?? null) !== null),
  );
}

/**
 * The web demo to offer a visitor who waits for a phone, since it needs none: the platform's own
 * web build, or the first platform's that has one. Null while no web demo can be started.
 */
export function webDemoInstead(
  slug: PlatformSlug,
): { slug: PlatformSlug; app: string } | null {
  const own = platforms.filter((platform) => platform.slug === slug);
  for (const platform of [...own, ...platforms]) {
    const app = phoneApps(platform.slug).find(
      (each) => (each.webUrl ?? null) !== null && appDemoIsOn(each),
    );
    if (app) return { slug: platform.slug, app: appSlug(app) };
  }
  return null;
}

/** Whether a visitor can start one of the platform's live demos. */
export function demoIsOn(slug: PlatformSlug): boolean {
  return phoneApps(slug).some(appDemoIsOn);
}

/** Whether the platform shows a phone demo for one of its apps. */
export function hasPhoneDemo(slug: PlatformSlug): boolean {
  return phoneApps(slug).some(appHasPhoneDemo);
}

/** Whether any platform's live demo can be started. */
export function anyDemoIsOn(): boolean {
  return platforms.some((platform) => demoIsOn(platform.slug));
}

export const platforms: Platform[] = [
  {
    slug: "android",
    name: "Android",
    summary: "Records Jetpack Compose and Android Views screens, in Kotlin.",
    status: "recording",
    statusLabel: "On Maven Central",
  },
  {
    slug: "ios",
    name: "iOS",
    summary: "Records SwiftUI and UIKit screens, in Swift.",
    status: "recording",
    statusLabel: "As a Swift package",
  },
  {
    slug: "react-native",
    name: "React Native",
    tabName: "React Native/Expo",
    summary:
      "Records React Native screens through the Android and iOS SDKs, with a TypeScript API.",
    status: "recording",
    statusLabel: "On npm",
  },
  {
    slug: "flutter",
    name: "Flutter",
    summary:
      "Records Flutter screens in Dart, with the Android and iOS SDKs on phones and rrweb on the web.",
    status: "recording",
    statusLabel: "On pub.dev",
  },
  {
    slug: "kmp",
    name: "Kotlin Multiplatform",
    tabName: "KMP",
    summary:
      "Records Compose Multiplatform screens in Kotlin, with the Android and iOS SDKs on phones and rrweb on the web.",
    status: "recording",
    statusLabel: "On Maven Central",
  },
];

export function platformBySlug(slug: string): Platform | undefined {
  return platforms.find((platform) => platform.slug === slug);
}

/**
 * Pages of the spec site, which is published under /docs. Only accepted pages are published,
 * and never the decisions, which are internal (decision 0022).
 */
export const docs = {
  home: "/docs/",
  start: "/docs/guide/",
  // Each platform's install page is linked from the overview's platform table.
  install: "/docs/guide/#platforms",
  masking: "/docs/guide/android/record#privacy",
  structure: "/docs/guide/#how-it-works",
  format: "/docs/guide/replay",
  delivery: "/docs/guide/android/record#start-recording",
  webViews: "/docs/features/004-web-views",
  controls: "/docs/features/002-controls-as-they-look",
  vectors: "/docs/features/001-vector-drawings",
};
