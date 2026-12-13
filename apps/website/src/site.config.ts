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
  repoUrl: null as string | null,
}

/**
 * The deployed collector that receives the demo's recordings and serves them by token.
 * `VITE_COLLECTOR_URL` points the site at another one while it is developed.
 */
export const collectorUrl: string = (import.meta.env?.VITE_COLLECTOR_URL as string | undefined) ?? 'https://collector.rrmobile.io'

export const appetize = {
  /**
   * The Appetize app's public key. The demo is off while this is null. `VITE_APPETIZE_PUBLIC_KEY` sets it in a
   * build; the website workflow takes it from the repository variable `APPETIZE_PUBLIC_KEY_ANDROID`.
   */
  publicKey: ((import.meta.env?.VITE_APPETIZE_PUBLIC_KEY as string | undefined) || null) as string | null,
  device: 'pixel7',
  /** `window` for Appetize's Free plan; `embed` once a plan that allows embedding is bought. */
  mode: 'window' as 'window' | 'embed',
}

export const demo = {
  enabled: true,
  /** How long a demo records. The app stops at the same length. */
  seconds: 60,
  /** How long the page waits for the first events before it gives up. */
  giveUpSeconds: 120,
  /** When the page says the visitor may be in Appetize's queue. */
  queueHintSeconds: 30,
  /** How long recordings are kept, as the privacy note says. */
  keptDays: 7,
}

export const demoIsOn = demo.enabled && appetize.publicKey !== null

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
    summary: 'Will record SwiftUI and UIKit screens, in Swift.',
    status: 'planned',
    statusLabel: 'Planned',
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

/** Pages of the spec site, which is published under /docs. Only accepted pages are published. */
export const docs = {
  home: '/docs/',
  masking: '/docs/architecture/decisions/0007-default-masking',
  structure: '/docs/architecture/decisions/0016-vector-drawings-by-their-paths',
  format: '/docs/architecture/decisions/0003-wireframe-format-and-converter',
  delivery: '/docs/architecture/decisions/0005-callback-and-uploader-plugins',
  webViews: '/docs/features/004-web-views',
  controls: '/docs/features/002-controls-as-they-look',
  vectors: '/docs/features/001-vector-drawings',
  decisions: '/docs/architecture/decisions/',
}
