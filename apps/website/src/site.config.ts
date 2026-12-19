// Everything about the site that changes without a code change: the name, the
// addresses, the Appetize app, the demo and each platform's status. Changing the
// Appetize plan, the collector's address or a platform's status is a change to
// this file only.

export type PlatformSlug = 'android' | 'ios' | 'flutter' | 'react-native'

export interface Platform {
  slug: PlatformSlug
  name: string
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

/** An example app on Appetize, for its platform's live demo. */
export interface PhoneApp {
  /**
   * The Appetize app's public key. Its demo is off while this is null. `VITE_APPETIZE_PUBLIC_KEY_ANDROID` and
   * `VITE_APPETIZE_PUBLIC_KEY_IOS` set them in a build; the website workflow takes them from the repository
   * variables of the same names without `VITE_`.
   */
  publicKey: string | null
  /** Appetize's name for the phone. */
  device: string
  /** The OS version, pinned to one the SDK was checked on. Null leaves it to Appetize. */
  osVersion: string | null
  /** The app's screen in the recording's own units: the shape of the replay, and of the phone's window. */
  screen: { width: number; height: number }
  /** A recording of the app's shop, converted to rrweb events, that plays while no demo runs. */
  sample: string
  /** With no key: the sample replay and a note that the demo opens soon, or the panel that says it is on its way. */
  withoutKey: 'sample' | 'planned'
}

export const appetize = {
  /** `window` for Appetize's Free plan; `embed` once a plan that allows embedding is bought. */
  mode: 'window' as 'window' | 'embed',
  apps: {
    android: {
      publicKey: ((import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_ANDROID as string | undefined) || null) as string | null,
      device: 'pixel7',
      osVersion: null,
      screen: { width: 411.4, height: 914.3 },
      sample: '/sample-replay.json',
      withoutKey: 'sample',
    },
    ios: {
      publicKey: ((import.meta.env?.VITE_APPETIZE_PUBLIC_KEY_IOS as string | undefined) || null) as string | null,
      device: 'iphone17pro',
      osVersion: '26.0',
      screen: { width: 402, height: 874 },
      sample: '/sample-replay-ios.json',
      withoutKey: 'planned',
    },
  } as Partial<Record<PlatformSlug, PhoneApp>>,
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

/** The platform's example app on Appetize, or null when it has none. */
export function phoneApp(slug: PlatformSlug): PhoneApp | null {
  return appetize.apps[slug] ?? null
}

/** Whether a visitor can start the platform's live demo. */
export function demoIsOn(slug: PlatformSlug): boolean {
  return demo.enabled && Boolean(phoneApp(slug)?.publicKey)
}

/** Whether the platform shows its phone demo: the live demo, or its sample replay while the demo is off. */
export function hasPhoneDemo(slug: PlatformSlug): boolean {
  const app = phoneApp(slug)
  return app !== null && (app.publicKey !== null || app.withoutKey === 'sample')
}

/** Whether any platform's live demo can be started. */
export function anyDemoIsOn(): boolean {
  return platforms.some((platform) => demoIsOn(platform.slug))
}

export const platforms: Platform[] = [
  {
    slug: 'android',
    name: 'Android',
    summary: 'Records Jetpack Compose screens, in Kotlin.',
    status: 'recording',
    statusLabel: 'Recording now',
  },
  {
    slug: 'ios',
    name: 'iOS',
    summary: 'Records SwiftUI screens, with the UIKit views in them, in Swift.',
    status: 'recording',
    statusLabel: 'In simulators',
  },
  {
    slug: 'flutter',
    name: 'Flutter',
    summary: "Will record Flutter's own widget tree, in Dart.",
    status: 'planned',
    statusLabel: 'Planned',
  },
  {
    slug: 'react-native',
    name: 'React Native',
    summary: 'Will record through the Android and iOS SDKs.',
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
