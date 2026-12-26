// Everything about the site that changes without a code change: the name, the
// addresses, the Appetize app, the demo and each platform's status. Changing the
// collector's address or a platform's status is a change to this file only, and
// changing the Appetize plan is a change to a build setting it reads.

import {
  appetizeMode,
  key,
  measurementId,
  webAddress,
} from "./lib/buildSettings.ts";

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
