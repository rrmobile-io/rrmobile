#!/usr/bin/env node
// Builds www.rrmobile.io as GitHub Pages serves it: the spec site with its base
// set to /docs/, then the website with its security policy, then the docs
// copied into the website's output, then the files for AI tools and the sitemap
// of both, then a check that every link of the website leads to a page.
//
//   pnpm --filter website build:pages     output: apps/website/dist/client

import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const website = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "..",
);
const root = path.resolve(website, "../..");
const output = path.join(website, "dist/client");
const docsOutput = path.join(root, "specs/.vitepress/dist");

const run = (command, args, cwd, env = {}) =>
  execFileSync(command, args, {
    cwd,
    stdio: "inherit",
    env: { ...process.env, ...env },
  });

console.log("\n· The spec site, under /docs/");
run("pnpm", ["exec", "vitepress", "build", "specs"], root, {
  DOCS_BASE: "/docs/",
  DOCS_HOME_URL: "/",
});

console.log("\n· The website, with its security policy");
run("pnpm", ["run", "build"], website);

console.log("\n· The docs, copied into the website");
fs.rmSync(path.join(output, "docs"), { recursive: true, force: true });
fs.cpSync(docsOutput, path.join(output, "docs"), { recursive: true });

console.log("\n· The files for AI tools");
run("node", [path.join(website, "scripts/add-llms.mjs")], website);

console.log("\n· The sitemap");
run("node", [path.join(website, "scripts/add-sitemap.mjs")], website);

console.log("\n· Links");
run("node", [path.join(website, "scripts/check-links.mjs")], website);
