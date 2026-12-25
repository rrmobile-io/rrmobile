// Builds the converter as one file for a page: a classic script that sets the global
// `rrmobileConverter` to what the package exports. A page loads it with one <script> and one
// integrity hash, where the modules in dist/ would take a bundler or several requests.
//
//   node scripts/build-global.mjs [outfile]
//
// The file is dist/convert.js unless another is named. It holds the package's own
// code and nothing else: the converter has no dependencies.

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

import { build } from "esbuild";

const root = fileURLToPath(new URL("..", import.meta.url));
const { name, version } = JSON.parse(
  readFileSync(`${root}package.json`, "utf8"),
);

export const GLOBAL_NAME = "rrmobileConverter";
export const GLOBAL_FILE = "dist/convert.js";

/** Builds the file and gives back its path. */
export async function buildGlobal(outfile = `${root}${GLOBAL_FILE}`) {
  await build({
    absWorkingDir: root,
    entryPoints: ["src/index.ts"],
    outfile,
    bundle: true,
    format: "iife",
    globalName: GLOBAL_NAME,
    // Every browser that a Flutter web app runs in.
    target: "es2020",
    minify: true,
    legalComments: "none",
    banner: {
      js: `/*! ${name} ${version} | MIT License | https://github.com/rrmobile-io/rrmobile */`,
    },
    logLevel: "warning",
  });
  return outfile;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  console.log(await buildGlobal(process.argv[2]));
}
