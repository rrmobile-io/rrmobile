#!/usr/bin/env node
// The packaged collector's command. scripts/build-package.mjs bundles it with the build of the app.

import { mkdir } from "node:fs/promises";
import type { AddressInfo } from "node:net";
import { networkInterfaces } from "node:os";
import path from "node:path";

import * as app from "collector:app";

import { sampleEvents, sampleId } from "../../scripts/sample-recording.mjs";
import { EVERY_NETWORK, HELP, THIS_COMPUTER, readOptions } from "./options.ts";
import type { Options } from "./options.ts";
import { createCollector } from "./serve.ts";

/** The version of the package, which the build fills in. */
declare const LOCAL_REPLAY_VERSION: string;

function fail(message: string): never {
  console.error(message);
  process.exit(1);
}

/** The addresses other devices on the network can use. */
const networkAddresses = () =>
  Object.values(networkInterfaces())
    .flatMap((addresses) => addresses ?? [])
    .filter((address) => address.family === "IPv4" && !address.internal)
    .map((address) => address.address);

function welcome(options: Options, port: number): string {
  const lines = [
    `rrmobile local-replay ${LOCAL_REPLAY_VERSION}`,
    "",
    `  Watch       http://localhost:${port}`,
    `  serverUrl   http://localhost:${port}/recordings/{recordingId}/events/ws`,
    `  Recordings  ${options.dataDir}`,
    "",
  ];
  // In a container the port, the folder and the network are what `docker run` made of them.
  if (process.env.LOCAL_REPLAY_IN_CONTAINER)
    return [
      lines[0],
      "",
      `  Listening on port ${port} of the container.`,
      "",
    ].join("\n");

  if (
    options.host === THIS_COMPUTER ||
    options.host === "localhost" ||
    options.host === "::1"
  ) {
    lines.push(
      "  Only this computer can open it. For a phone on your Wi-Fi, start it with --host.",
    );
  } else {
    const addresses =
      options.host === EVERY_NETWORK ? networkAddresses() : [options.host];
    for (const address of addresses)
      lines.push(
        `  On your network, use http://${address}:${port} in place of http://localhost:${port}`,
      );
    lines.push(
      "",
      "  There is no login: anyone on this network can open the recordings.",
    );
  }
  return [...lines, "  Press Ctrl+C to stop.", ""].join("\n");
}

async function addSample(
  { host, apiKeys }: Options,
  port: number,
): Promise<void> {
  const name =
    host === EVERY_NETWORK
      ? THIS_COMPUTER
      : host.includes(":")
        ? `[${host}]`
        : host;
  const response = await fetch(
    `http://${name}:${port}/recordings/${sampleId()}/events`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKeys.split(",")[0]?.trim() || "public_key_sample"}`,
      },
      body: sampleEvents.map((event) => JSON.stringify(event)).join("\n"),
    },
  );
  if (!response.ok)
    console.error(
      `The made-up recording could not be added: ${await response.text()}`,
    );
}

let options: Options;
try {
  options = readOptions(process.argv.slice(2), process.env);
} catch (error) {
  fail(`${(error as Error).message}\nRun it with --help to see the options.`);
}
if (options.help) {
  console.log(HELP);
  process.exit(0);
}
if (options.version) {
  console.log(LOCAL_REPLAY_VERSION);
  process.exit(0);
}

// Recordings are for this user only. A folder that exists keeps the rights it has.
await mkdir(options.dataDir, { recursive: true, mode: 0o700 }).catch(
  (error: Error) =>
    fail(`Recordings cannot be kept in ${options.dataDir}: ${error.message}`),
);
// The names the collector's own code reads.
process.env.COLLECTOR_DATA_DIR = options.dataDir;
process.env.COLLECTOR_API_KEY = options.apiKeys;

const collector = createCollector(
  app,
  path.join(import.meta.dirname, "client"),
  options.allowedHosts,
);
collector.server.once("error", (error: NodeJS.ErrnoException) =>
  fail(
    error.code === "EADDRINUSE"
      ? `Port ${options.port} is in use, perhaps by another local-replay. Choose another with --port.`
      : `local-replay could not start: ${error.message}`,
  ),
);
collector.server.listen(options.port, options.host, () => {
  const { port } = collector.server.address() as AddressInfo;
  console.log(welcome(options, port));
  if (options.sample) void addSample(options, port);
});

let stopping = false;
for (const signal of ["SIGINT", "SIGTERM"] as const) {
  process.on(signal, () => {
    if (stopping) process.exit(1);
    stopping = true;
    void collector.stop().finally(() => process.exit(0));
  });
}
