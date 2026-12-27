#!/usr/bin/env node
// Adds a Content-Security-Policy to every page the website prerendered.
// GitHub Pages sends no headers of a site's choosing, so the policy goes in a
// <meta> tag at the top of <head>. Each page's inline scripts (the theme script
// and TanStack's hydration data) are allowed by their SHA-256 hash; every other
// script must come from this site.
//
// Runs after `vite build` (see package.json). The spec site under /docs is
// VitePress's own and is left as it is.

import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

import {
  appetizeMode,
  measurementId,
  webAddress,
} from "../src/lib/buildSettings.ts";
import { collectorUrl } from "../src/site.config.ts";

const output = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../dist/client",
);
const collector = new URL(process.env.VITE_COLLECTOR_URL || collectorUrl)
  .origin;
// Vite gives the site its settings; this script runs in Node and reads the same one itself.
const embed = appetizeMode(process.env.VITE_APPETIZE_MODE) === "embed";
// Google Analytics, for a visitor who accepts it: the hosts Google lists for a site without ads
// (https://developers.google.com/tag-platform/security/guides/csp). Its pictures need no entry,
// since they may come from any https host.
const counts = measurementId(process.env.VITE_GA_MEASUREMENT_ID) !== null;
const tagManager = "https://www.googletagmanager.com";
// rrweb's recorder, which the SDKs load in the pages of an app's web view. The example apps show this
// site in one (their row PLC-10). The folder and not one file: an app keeps the rrweb release its SDK
// came with, so apps in use ask for different ones. The SDKs check their default file by its hash. No
// page of the site loads it itself.
const webViewRecorder = "https://cdn.rrweb.com/record/";
// The web builds of the Flutter and Kotlin Multiplatform example apps, which their demos show in a
// frame: each only when the build was given its address. The two are usually on one site.
const webDemos = [
  ...new Set(
    [process.env.VITE_FLUTTER_WEB_DEMO_URL, process.env.VITE_KMP_WEB_DEMO_URL]
      .map(webAddress)
      .filter((address) => address !== null)
      .map((address) => new URL(address).origin),
  ),
];

function policy(scriptHashes) {
  const directives = {
    "default-src": ["'self'"],
    "script-src": [
      "'self'",
      ...scriptHashes,
      ...(embed ? ["https://js.appetize.io"] : []),
      ...(counts ? [tagManager] : []),
      webViewRecorder,
    ],
    // rrweb's player and React set styles inline.
    "style-src": ["'self'", "'unsafe-inline'"],
    // A replay shows the images the app showed, from wherever the app loaded them.
    "img-src": ["'self'", "data:", "blob:", "https:"],
    "font-src": ["'self'", "data:"],
    "connect-src": [
      "'self'",
      collector,
      ...(counts
        ? [tagManager, "https://*.google-analytics.com", "https://*.google.com"]
        : []),
    ],
    // The replay draws in an iframe of this page; embed mode adds Appetize's phone, and a web
    // demo the site its web build is served from.
    "frame-src": [
      "'self'",
      ...(embed ? ["https://appetize.io"] : []),
      ...webDemos,
    ],
    "object-src": ["'none'"],
    "base-uri": ["'self'"],
    "form-action": ["'none'"],
  };
  return Object.entries(directives)
    .map(([name, values]) => `${name} ${values.join(" ")}`)
    .join("; ");
}

/**
 * The pages under a folder, each by its path from the output: `android.html`, and `flutter/web.html`
 * or `kmp/web.html` for the address of a demo. The spec site's folder is not read.
 */
function pagesIn(folder) {
  return fs
    .readdirSync(path.join(output, folder), { withFileTypes: true })
    .flatMap((entry) => {
      const inside = path.join(folder, entry.name);
      if (entry.isDirectory()) return inside === "docs" ? [] : pagesIn(inside);
      return entry.name.endsWith(".html") ? [inside] : [];
    });
}

const pages = fs.existsSync(output) ? pagesIn("") : [];
if (pages.length === 0) {
  console.error(`add-csp: no pages in ${output}. Run vite build first.`);
  process.exit(1);
}

for (const name of pages) {
  const file = path.join(output, name);
  let html = fs.readFileSync(file, "utf8");
  if (html.includes('http-equiv="Content-Security-Policy"')) continue;
  const hashes = new Set();
  for (const match of html.matchAll(
    /<script(?![^>]*\ssrc=)[^>]*>([\s\S]*?)<\/script>/g,
  )) {
    hashes.add(
      `'sha256-${crypto.createHash("sha256").update(match[1], "utf8").digest("base64")}'`,
    );
  }
  const head = html.match(/<head[^>]*>/);
  if (!head) {
    console.error(`add-csp: ${name} has no <head>.`);
    process.exit(1);
  }
  const meta = `<meta http-equiv="Content-Security-Policy" content="${policy([...hashes])}">`;
  html = html.replace(head[0], `${head[0]}${meta}`);
  fs.writeFileSync(file, html);
}

console.log(
  `add-csp: a Content-Security-Policy on ${pages.length} pages, connecting to ${collector}${counts ? " and, once a visitor accepts, to Google Analytics" : ""}.`,
);
