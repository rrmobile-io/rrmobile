#!/usr/bin/env node
// Builds the collector as it is published to npm, under the name local-replay, in build/package: one JavaScript file that needs
// nothing installed, and the files of the page. The Docker image holds the same folder.
//
//   pnpm --filter collector-service package

import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

import { build } from "esbuild";

const app = path.resolve(import.meta.dirname, "..");
const out = path.join(app, "build", "package");
const from = (...parts) => path.join(app, ...parts);
const { version } = JSON.parse(
  fs.readFileSync(from("npm", "package.json"), "utf8"),
);

execFileSync(
  process.execPath,
  [
    from("node_modules", "vite", "bin", "vite.js"),
    "build",
    "--logLevel",
    "warn",
  ],
  {
    cwd: app,
    stdio: "inherit",
  },
);

fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(out, { recursive: true });
fs.cpSync(from("dist", "client"), path.join(out, "client"), {
  recursive: true,
  filter: (file) => path.basename(file) !== ".vite",
});

const { metafile } = await build({
  absWorkingDir: app,
  entryPoints: ["src/cli/main.ts"],
  outfile: path.join(out, "local-replay.mjs"),
  bundle: true,
  minify: true,
  platform: "node",
  format: "esm",
  target: "node22",
  metafile: true,
  logLevel: "warning",
  legalComments: "none",
  alias: { "collector:app": from("dist", "server", "server.js") },
  define: {
    "process.env.NODE_ENV": '"production"',
    LOCAL_REPLAY_VERSION: JSON.stringify(version),
  },
  // Some packages in the bundle still call require() for Node's own modules.
  banner: {
    js: 'import { createRequire as nodeRequire } from "node:module"; const require = nodeRequire(import.meta.url);',
  },
});

// The framework writes the full path of each route's source into the server. Nothing reads it, and it
// says where this repo is on the machine that builds.
const bundle = path.join(out, "local-replay.mjs");
fs.writeFileSync(
  bundle,
  fs.readFileSync(bundle, "utf8").replaceAll(`${app}${path.sep}`, ""),
);

// ------------------------------------------------------------ licenses ---

// The packages whose code or fonts are in the build: what the two builds of Vite list, what the
// bundle above took in, and what only the style sheet names.
const packages = new Map();
const add = (name, packageVersion, license, text) => {
  if (!name.startsWith("@rrmobile/"))
    packages.set(`${name} ${packageVersion}`, { license, text });
};

function addFolder(folder) {
  const {
    name,
    version: packageVersion,
    license,
  } = JSON.parse(fs.readFileSync(path.join(folder, "package.json"), "utf8"));
  const file = fs
    .readdirSync(folder)
    .find((entry) => /^(licen[cs]e|ofl)/i.test(entry));
  add(
    name,
    packageVersion,
    license,
    file ? fs.readFileSync(path.join(folder, file), "utf8") : null,
  );
}

for (const side of ["client", "server"]) {
  for (const item of JSON.parse(
    fs.readFileSync(from("dist", side, ".vite", "license.json"), "utf8"),
  )) {
    add(item.name, item.version, item.identifier, item.text);
  }
}
for (const input of Object.keys(metafile.inputs)) {
  const folder = /^(.*\/node_modules\/(?:@[^/]+\/)?[^/]+)\//.exec(
    path.resolve(app, input),
  )?.[1];
  if (folder) addFolder(folder);
}
for (const name of fs.readdirSync(from("node_modules", "@fontsource-variable")))
  addFolder(from("node_modules", "@fontsource-variable", name));
for (const name of ["tailwindcss", "rrweb-player"])
  addFolder(from("node_modules", name));

// rrweb's packages name the MIT license and carry no text. This is the one of their repo,
// https://github.com/rrweb-io/rrweb/blob/main/LICENSE, whose other lines are those of our own.
const mit = fs.readFileSync(path.join(app, "..", "..", "LICENSE"), "utf8");
for (const [name, item] of packages) {
  if (!item.text && /^(@rrweb\/|rrweb)/.test(name) && item.license === "MIT")
    item.text = mit.replace(
      /^Copyright .*$/m,
      "Copyright (c) 2018 Contributors (https://github.com/rrweb-io/rrweb/graphs/contributors)",
    );
}

const missing = [...packages]
  .filter(([, { text }]) => !text)
  .map(([name]) => name);
if (missing.length)
  throw new Error(
    `No license text in: ${missing.join(", ")}. The package has to carry it.`,
  );

const sections = [...packages]
  .sort(([a], [b]) => a.localeCompare(b))
  .map(
    ([name, { license, text }]) =>
      `## ${name}\n\nLicense: ${license ?? "not named"}\n${text ? `\n\`\`\`text\n${text.trim()}\n\`\`\`\n` : ""}`,
  );
fs.writeFileSync(
  path.join(out, "THIRD-PARTY-LICENSES.md"),
  `# Third-party licenses\n\nlocal-replay is one file, so the packages it is built from are inside it.\n\n${sections.join("\n")}`,
);

// --------------------------------------------------------------- files ---

for (const [source, name] of [
  [from("npm", "package.json"), "package.json"],
  [from("npm", "README.md"), "README.md"],
  [from("CHANGELOG.md"), "CHANGELOG.md"],
  [path.join(app, "..", "..", "LICENSE"), "LICENSE"],
]) {
  fs.copyFileSync(source, path.join(out, name));
}
fs.chmodSync(path.join(out, "local-replay.mjs"), 0o755);

// Everything in the folder is published, so nothing in it may name a folder of this machine.
const repo = path.resolve(app, "..", "..");
for (const entry of fs.readdirSync(out, {
  recursive: true,
  withFileTypes: true,
})) {
  if (!entry.isFile()) continue;
  const text = fs.readFileSync(
    path.join(entry.parentPath, entry.name),
    "latin1",
  );
  for (const folder of [repo, os.homedir()]) {
    if (text.includes(folder))
      throw new Error(
        `${entry.name} names a folder of this machine, ${folder}. It must not be published.`,
      );
  }
}

console.log(
  `Built ${version} in ${path.relative(process.cwd(), out)}, with ${packages.size} packages inside.`,
);
