#!/usr/bin/env node
// Writes sitemap.xml and robots.txt into the built site, the docs under /docs
// included. The sitemap lists the canonical address of every page, so an
// address that only opens another page at some place, such as a demo's, is
// left out by itself. A page without a canonical address fails the build, and
// so does one whose canonical address is no page.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const output = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../dist/client",
);
const site = "https://www.rrmobile.io";

const pages = fs
  .readdirSync(output, { recursive: true })
  .map((file) => file.split(path.sep).join("/"))
  .filter(
    (file) =>
      file.endsWith(".html") && path.posix.basename(file) !== "404.html",
  );

const addressOf = (file) =>
  `${site}/${file.replace(/(^|\/)index\.html$/, "$1").replace(/\.html$/, "")}`;
const addresses = new Set(pages.map(addressOf));

const listed = new Set();
const wrong = [];
for (const file of pages) {
  const canonical = fs
    .readFileSync(path.join(output, file), "utf8")
    .match(/<link rel="canonical" href="([^"]+)"/)?.[1];
  if (canonical === undefined) wrong.push(`${file} has no canonical address`);
  else if (!addresses.has(canonical))
    wrong.push(`${file} names ${canonical}, which is no page`);
  else listed.add(canonical);
}

if (listed.size === 0) wrong.push("the site has no pages");
if (wrong.length > 0) {
  console.error(
    `add-sitemap: ${wrong.length} problems:\n  ${wrong.join("\n  ")}`,
  );
  process.exit(1);
}

const escape = (text) => text.replaceAll("&", "&amp;").replaceAll("<", "&lt;");
const urls = [...listed]
  .sort()
  .map((address) => `  <url><loc>${escape(address)}</loc></url>`);
fs.writeFileSync(
  path.join(output, "sitemap.xml"),
  `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls.join("\n")}\n</urlset>\n`,
);
fs.writeFileSync(
  path.join(output, "robots.txt"),
  `User-agent: *\nAllow: /\n\nSitemap: ${site}/sitemap.xml\n`,
);
console.log(
  `add-sitemap: ${listed.size} of ${pages.length} pages listed; the others name one of these as their canonical address.`,
);
