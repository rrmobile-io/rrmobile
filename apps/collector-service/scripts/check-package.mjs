#!/usr/bin/env node
// Checks the collector as it is published: starts build/package with the made-up recording and nothing
// installed beside it, and looks at what it answers. Run scripts/build-package.mjs first.
//
//   node scripts/check-package.mjs                             starts build/package
//   node scripts/check-package.mjs --url http://localhost:4100 looks at one that runs, started with --sample

import { spawn } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const app = path.resolve(import.meta.dirname, "..");
const folder = fs.mkdtempSync(path.join(os.tmpdir(), "collector-package-"));
const given = process.argv[2] === "--url" ? process.argv[3] : null;
const base = given ?? "http://localhost:4199";
let collector;

function stop(problem) {
  collector?.kill();
  fs.rmSync(folder, { recursive: true, force: true });
  if (problem) console.error(problem);
  process.exit(problem ? 1 : 0);
}

if (!given) {
  // A copy outside the repo, where Node finds no node_modules to fall back on.
  fs.cpSync(path.join(app, "build", "package"), path.join(folder, "package"), {
    recursive: true,
  });
  const args = [
    path.join(folder, "package", "local-replay.mjs"),
    "--port",
    "4199",
    "--data",
    path.join(folder, "data"),
    "--sample",
  ];
  collector = spawn(process.execPath, args, {
    cwd: folder,
    stdio: ["ignore", "ignore", "inherit"],
  });
  collector.once("exit", (code) => stop(`The collector stopped with ${code}.`));
}

async function text(address) {
  const response = await fetch(base + address);
  if (!response.ok) throw new Error(`${address} answered ${response.status}.`);
  return response.text();
}

async function check() {
  let recording;
  for (let i = 0; i < 50 && !recording; i++) {
    recording = JSON.parse(await text("/api/recordings").catch(() => "[]"))[0];
    if (!recording) await new Promise((resolve) => setTimeout(resolve, 200));
  }
  if (!recording)
    throw new Error("The made-up recording did not arrive within 10 seconds.");

  const events = JSON.parse(
    await text(`/api/recordings/${recording.id}/events?format=rrweb`),
  );
  const count = Array.isArray(events)
    ? events.length
    : (events.events?.length ?? 0);
  if (!count) throw new Error("The recording was not converted.");

  const page = await text(`/sessions/${recording.id}`);
  const files = new Set(
    [...page.matchAll(/\/assets\/[\w.-]+\.(?:js|css)/g)].map(([file]) => file),
  );
  if (!files.size)
    throw new Error("The page names no script and no style sheet.");
  for (const file of files) await text(file);
  return `The collector works: ${count} rrweb events of the made-up recording, and a page with ${files.size} files.`;
}

check().then(
  (answer) => {
    console.log(answer);
    collector?.removeAllListeners("exit");
    stop();
  },
  (error) => stop(error.message),
);
