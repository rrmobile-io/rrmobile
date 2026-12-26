#!/usr/bin/env node
// Checks that every link and asset of the website's pages leads to a file in
// the built site, resolved the way GitHub Pages resolves it: the path itself,
// the path with `.html`, or `index.html` inside it. The spec site under /docs
// counts like every other page: its build shows a link to a page it leaves out,
// such as a draft or a decision, as plain text (decision 0029).
// Exits with 1 when one leads nowhere.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const output = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../dist/client",
);

function* htmlFiles(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) yield* htmlFiles(full);
    else if (entry.name.endsWith(".html")) yield full;
  }
}

function resolves(link) {
  const clean = decodeURIComponent(link.split("#")[0].split("?")[0]);
  if (clean === "") return true;
  const target = path.join(output, clean);
  const candidates = clean.endsWith("/")
    ? [path.join(target, "index.html")]
    : [target, `${target}.html`, path.join(target, "index.html")];
  return candidates.some(
    (candidate) => fs.existsSync(candidate) && fs.statSync(candidate).isFile(),
  );
}

if (!fs.existsSync(output)) {
  console.error(`check-links: ${output} does not exist. Build the site first.`);
  process.exit(1);
}

const broken = [];
let checked = 0;
for (const file of htmlFiles(output)) {
  const page = "/" + path.relative(output, file).split(path.sep).join("/");
  const html = fs.readFileSync(file, "utf8");
  for (const match of html.matchAll(/\s(?:href|src)="(\/(?!\/)[^"]*)"/g)) {
    const link = match[1];
    checked += 1;
    if (!resolves(link)) broken.push(`${page} → ${link}`);
  }
}

if (broken.length > 0) {
  console.error(
    `check-links: ${broken.length} links lead nowhere:\n  ${[...new Set(broken)].join("\n  ")}`,
  );
  process.exit(1);
}
console.log(
  `check-links: ${checked} links checked; every link of the website leads to a page.`,
);
