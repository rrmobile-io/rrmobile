// An example app's web build, which the demo runs in a frame of the page: the visitor's own
// browser runs the app, and no phone from Appetize is used. The Flutter app and the Kotlin
// Multiplatform app each have one.

import type { PlatformSlug } from "../site.config.ts";

/**
 * The address the frame opens: the web build's, with the demo token in its fragment, where
 * the app looks for it. A fragment is sent to no server, and it is the frame's address, not
 * the page's, that holds it.
 */
export function webDemoUrl(address: string, token: string): string {
  const url = new URL(address);
  url.hash = `rrmobileDemo=${token}`;
  return url.href;
}

/**
 * What the frame may do: run the app's scripts as its own site, and nothing else. No popups,
 * no forms, no downloads, and no way to send the page elsewhere.
 */
export const WEB_DEMO_SANDBOX = "allow-scripts allow-same-origin";

/**
 * What each web build loads from sites other than its own and the collector, as measured in its
 * build of 2026-12-24. The footer says it, and the demo's note points there. The product photos,
 * from dummyjson.com, are named there too.
 *
 * Flutter's: the two scripts the Flutter SDK records the web with, the tiles of the shop's store
 * map, and a font for a character the app's own fonts lack. Kotlin Multiplatform's holds rrweb's
 * recorder and rrmobile's converter in its own files, and its shop has no map on the web: only
 * such a font is left.
 */
export const WEB_DEMO_LOADS: Partial<Record<PlatformSlug, string>> = {
  flutter:
    "rrweb's recorder from cdn.rrweb.com, rrmobile's converter from unpkg.com, the shop's store map from tile.openstreetmap.org, and a font the app lacks from fonts.gstatic.com",
  kmp: "a font the app lacks from fonts.gstatic.com",
};
