// What the settings in site.config.ts say about the demos: which platform has one, whether it can be
// started, how long it records and the address it has.

import { appetize, demo, platformBySlug, platforms } from "../site.config.ts";
import type {
  PhoneApp,
  PhoneOs,
  Platform,
  PlatformSlug,
} from "../site.config.ts";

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
