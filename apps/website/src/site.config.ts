// Everything about the site that changes without a code change: the name, the
// addresses, the Appetize app, the demo and each platform's status. Changing the
// Appetize plan, the collector's address or a platform's status is a change to
// this file only.

export type PlatformSlug = 'android' | 'ios' | 'flutter' | 'react-native'

export interface Platform {
  slug: PlatformSlug
  name: string
  /** The name on its tab above the demo, when it differs from `name`. */
  tabName?: string
  /** One line on the SDK, shown on the landing page and on the platform's page. */
  summary: string
  status: 'recording' | 'planned'
  statusLabel: string
}

export const site = {
  name: 'rrmobile',
  url: 'https://www.rrmobile.io',
  tagline: 'Session replay for mobile apps',
  /** The GitHub repo. Links to it are left out while this is null. */
  repoUrl: 'https://github.com/rrmobile-io/rrmobile' as string | null,
}

/**
 * The deployed collector that receives the demo's recordings and serves them by token.
 * `VITE_COLLECTOR_URL` points the site at another one while it is developed.
 */
export const collectorUrl: string = (import.meta.env?.VITE_COLLECTOR_URL as string | undefined) ?? 'https://collector.rrmobile.io'

export type PhoneOs = 'android' | 'ios'

/** Which of a platform's example apps: React Native's bare app or its Expo app. */
export type AppFlavor = 'bare' | 'expo'

/** An example app on Appetize, for its platform's live demo. */
export interface PhoneApp {
  /** The phone it runs on, which names its tab when a platform has an app for each. */
  os: PhoneOs
  /** Which example app it is, which names its tab when a platform has more than one. Only React Native has two. */
  flavor?: AppFlavor
  /**
   * The Appetize app's public key. Its demo is off while this is null. `VITE_APPETIZE_PUBLIC_KEY_ANDROID`,
   * `VITE_APPETIZE_PUBLIC_KEY_IOS`, `VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_ANDROID`,
   * `VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_IOS`, `VITE_APPETIZE_PUBLIC_KEY_EXPO_ANDROID` and
   * `VITE_APPETIZE_PUBLIC_KEY_EXPO_IOS` set them in a build; the website workflow takes them from the
   * repository variables of the same names without `VITE_`.
   */
  publicKey: string | null
  /** Appetize's name for the phone. */
  device: string
  /** The OS version, pinned to one the SDK was checked on. Null leaves it to Appetize. */
  osVersion: string | null
  /** The app's screen in the recording's own units: the shape of the replay, and of the phone's window. */
  screen: { width: number; height: number }
  /** A recording of the app's shop, converted to rrweb events, that plays while no demo runs. Null when there is none. */
  sample: string | null
  /** With no key: the sample replay and a note that the demo opens soon, or the panel that says it is on its way. */
  withoutKey: 'sample' | 'planned'
}

/** A key from the build's environment, or null when it is not set. */
function key(value: unknown): string | null {
  return typeof value === 'string' && value !== '' ? value : null
}

/** The screens of the phones the demo runs on, in the recording's own units. */
const ANDROID_SCREEN = { width: 411.4, height: 914.3 }
const IOS_SCREEN = { width: 402, height: 874 }

export const appetize = {
  /** `window` for Appetize's Free plan; `embed` once a plan that allows embedding is bought. */
  mode: 'window' as 'window' | 'embed',
  /**
   * Each platform's example apps, in the order of their tabs. React Native has four: its bare app,
   * apps/react-native, and its Expo app, apps/react-native-expo, each built for Android and for iOS.
   */
  apps: {
    android: [
      {
        os: 'android',
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_ANDROID),
        device: 'pixel7',
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: '/sample-replay.json',
        withoutKey: 'sample',
      },
    ],
    ios: [
      {
        os: 'ios',
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_IOS),
        device: 'iphone17pro',
        osVersion: '26.0',
        screen: IOS_SCREEN,
        sample: '/sample-replay-ios.json',
        withoutKey: 'planned',
      },
    ],
    'react-native': [
      {
        os: 'android',
        flavor: 'bare',
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_ANDROID),
        device: 'pixel7',
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: null,
        withoutKey: 'planned',
      },
      {
        os: 'ios',
        flavor: 'bare',
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_REACT_NATIVE_IOS),
        device: 'iphone17pro',
        osVersion: '26.0',
        screen: IOS_SCREEN,
        sample: null,
        withoutKey: 'planned',
      },
      {
        os: 'android',
        flavor: 'expo',
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_EXPO_ANDROID),
        device: 'pixel7',
        osVersion: null,
        screen: ANDROID_SCREEN,
        sample: null,
        withoutKey: 'planned',
      },
      {
        os: 'ios',
        flavor: 'expo',
        publicKey: key(import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_EXPO_IOS),
        device: 'iphone17pro',
        osVersion: '26.0',
        screen: IOS_SCREEN,
        sample: null,
        withoutKey: 'planned',
      },
    ],
  } as Partial<Record<PlatformSlug, PhoneApp[]>>,
}

export const demo = {
  enabled: true,
  /** How long a demo records. The app stops at the same length. */
  seconds: 30,
  /** How long the page waits for the first events before it gives up. */
  giveUpSeconds: 120,
  /** When the page says the visitor may be in Appetize's queue. */
  queueHintSeconds: 30,
  /** How long recordings are kept, as the privacy note says. */
  keptDays: 7,
}

/** The platform's example apps on Appetize, one per phone; none when it has no demo. */
export function phoneApps(slug: PlatformSlug): PhoneApp[] {
  return appetize.apps[slug] ?? []
}

/** Whether a visitor can start this app's live demo. */
export function appDemoIsOn(app: PhoneApp): boolean {
  return demo.enabled && app.publicKey !== null
}

/** Whether this app shows its phone demo: the live demo, or its sample replay while the demo is off. */
export function appHasPhoneDemo(app: PhoneApp): boolean {
  return app.publicKey !== null || (app.withoutKey === 'sample' && app.sample !== null)
}

/** Whether a visitor can start one of the platform's live demos. */
export function demoIsOn(slug: PlatformSlug): boolean {
  return phoneApps(slug).some(appDemoIsOn)
}

/** Whether the platform shows a phone demo for one of its apps. */
export function hasPhoneDemo(slug: PlatformSlug): boolean {
  return phoneApps(slug).some(appHasPhoneDemo)
}

/** Whether any platform's live demo can be started. */
export function anyDemoIsOn(): boolean {
  return platforms.some((platform) => demoIsOn(platform.slug))
}

export const platforms: Platform[] = [
  {
    slug: 'android',
    name: 'Android',
    summary: 'Records Jetpack Compose and Android Views screens, in Kotlin.',
    status: 'recording',
    statusLabel: 'Recording now',
  },
  {
    slug: 'ios',
    name: 'iOS',
    summary: 'Records SwiftUI and UIKit screens, in Swift.',
    status: 'recording',
    statusLabel: 'In simulators',
  },
  {
    slug: 'react-native',
    name: 'React Native',
    tabName: 'React Native/Expo',
    summary: 'Records React Native screens through the Android and iOS SDKs, with a TypeScript API.',
    status: 'recording',
    statusLabel: 'Not on npm yet',
  },
  {
    slug: 'flutter',
    name: 'Flutter',
    summary: "Will record Flutter's own widget tree, in Dart.",
    status: 'planned',
    statusLabel: 'Planned',
  },
]

export function platformBySlug(slug: string): Platform | undefined {
  return platforms.find((platform) => platform.slug === slug)
}

/**
 * Pages of the spec site, which is published under /docs. Only accepted pages are published,
 * and never the decisions, which are internal (decision 0022).
 */
export const docs = {
  home: '/docs/',
  start: '/docs/guide/',
  // Each platform's install page is linked from the overview's platform table.
  install: '/docs/guide/#platforms',
  masking: '/docs/guide/android/record#privacy',
  structure: '/docs/guide/#how-it-works',
  format: '/docs/guide/replay',
  delivery: '/docs/guide/android/record#start-recording',
  webViews: '/docs/features/004-web-views',
  controls: '/docs/features/002-controls-as-they-look',
  vectors: '/docs/features/001-vector-drawings',
}
