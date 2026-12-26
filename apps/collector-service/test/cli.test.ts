import { once } from "node:events";
import { mkdir, mkdtemp, rm, writeFile } from "node:fs/promises";
import { request as httpRequest } from "node:http";
import type { AddressInfo } from "node:net";
import { homedir, tmpdir } from "node:os";
import path from "node:path";

import { afterEach, beforeEach, describe, expect, it } from "vitest";
import { WebSocket } from "ws";

import { hostAllowed, originAllowed } from "../src/cli/hosts.ts";
import { readOptions } from "../src/cli/options.ts";
import { createCollector } from "../src/cli/serve.ts";
import type { Collector } from "../src/cli/serve.ts";
import {
  ingest,
  socketIngest,
  socketRefusal,
} from "../src/server/ingest.server.ts";
import { readEvents } from "../src/server/storage.server.ts";

describe("readOptions", () => {
  it("listens on this computer only when nothing is said", () => {
    expect(readOptions([], {})).toMatchObject({
      port: 4100,
      host: "127.0.0.1",
      dataDir: path.join(homedir(), ".rrmobile", "local-replay"),
      sample: false,
    });
  });

  it("takes --host with and without an address", () => {
    expect(readOptions(["--host"], {}).host).toBe("0.0.0.0");
    expect(readOptions(["--host", "--sample"], {})).toMatchObject({
      host: "0.0.0.0",
      sample: true,
    });
    expect(readOptions(["--host", "192.168.1.4"], {}).host).toBe("192.168.1.4");
  });

  it("takes the command line over the environment", () => {
    const env = {
      PORT: "5000",
      LOCAL_REPLAY_HOST: "0.0.0.0",
      LOCAL_REPLAY_ALLOWED_HOSTS: "a.example, b.example",
    };
    expect(readOptions([], env)).toMatchObject({
      port: 5000,
      host: "0.0.0.0",
      allowedHosts: ["a.example", "b.example"],
    });
    expect(readOptions(["--port", "5001"], env).port).toBe(5001);
  });

  it("refuses what is not a port and what is not an option", () => {
    expect(() => readOptions(["--port", "x"], {})).toThrow(
      '"x" is not a port.',
    );
    expect(() => readOptions(["--prot", "1"], {})).toThrow("--prot");
  });
});

describe("hostAllowed", () => {
  it("answers to localhost, to addresses and to the name of this computer", () => {
    for (const host of [
      "localhost",
      "localhost:4100",
      "app.localhost",
      "10.0.2.2:4100",
      "[::1]:4100",
      "mac",
      "mac.local:4100",
    ])
      expect(hostAllowed(host, [], "mac"), host).toBe(true);
  });

  it("refuses any other name until it is allowed", () => {
    for (const host of [
      undefined,
      "",
      "evil.example",
      "localhost.evil.example",
      "127.0.0.1.evil.example",
      "a b",
    ])
      expect(hostAllowed(host, [], "mac"), String(host)).toBe(false);
    expect(hostAllowed("Tunnel.example", ["tunnel.example"], "mac")).toBe(true);
  });
});

describe("originAllowed", () => {
  it("takes what an app and a page of this computer send", () => {
    for (const origin of [
      undefined,
      "http://localhost:3000",
      "https://localhost",
      "http://192.168.1.4:8080",
      "http://mac.local",
    ])
      expect(originAllowed(origin, [], "mac"), String(origin)).toBe(true);
  });

  it("refuses a page of another site until it is allowed", () => {
    for (const origin of [
      "https://evil.example",
      "https://localhost.evil.example",
      "null",
      "",
    ])
      expect(originAllowed(origin, [], "mac"), origin).toBe(false);
    expect(
      originAllowed("https://staging.example", ["staging.example"], "mac"),
    ).toBe(true);
  });
});

describe("createCollector", () => {
  let folder: string;
  let collector: Collector;
  let base: string;

  beforeEach(async () => {
    folder = await mkdtemp(path.join(tmpdir(), "collector-"));
    process.env.COLLECTOR_DATA_DIR = path.join(folder, "data");
    await mkdir(path.join(folder, "client", "assets"), { recursive: true });
    await writeFile(path.join(folder, "client", "assets", "a.js"), "built");
    await writeFile(path.join(folder, "secret.txt"), "secret");
    const fetch = (request: Request) =>
      request.method === "POST"
        ? ingest(request, "posted")
        : new Response(`page ${new URL(request.url).pathname}`);
    collector = createCollector(
      { default: { fetch }, socketIngest, socketRefusal },
      path.join(folder, "client"),
      [],
    );
    collector.server.listen(0, "127.0.0.1");
    await once(collector.server, "listening");
    base = `127.0.0.1:${(collector.server.address() as AddressInfo).port}`;
  });

  afterEach(async () => {
    await collector.stop();
    delete process.env.COLLECTOR_DATA_DIR;
    await rm(folder, { recursive: true, force: true });
  });

  /** A request with its path as it is written here, which fetch would tidy. */
  const get = (target: string, host = base) =>
    new Promise<{ status: number; body: string }>((resolve, reject) => {
      const [name, port] = base.split(":");
      httpRequest(
        { host: name, port, path: target, headers: { Host: host } },
        (response) => {
          let body = "";
          response.on("data", (chunk) => (body += String(chunk)));
          response.on("end", () =>
            resolve({ status: response.statusCode ?? 0, body }),
          );
        },
      )
        .on("error", reject)
        .end();
    });

  it("sends the files of the page, and gives the rest to the app", async () => {
    expect(await get("/assets/a.js")).toEqual({ status: 200, body: "built" });
    expect(await get("/live")).toEqual({ status: 200, body: "page /live" });
  });

  it("sends no file from outside the page", async () => {
    for (const target of [
      "/../secret.txt",
      "/%2e%2e/secret.txt",
      "/assets/..%2f..%2fsecret.txt",
      "/%00",
      "/%zz",
    ])
      expect((await get(target)).body, target).toMatch(/^page /);
  });

  it("does not answer to a name it does not know", async () => {
    expect((await get("/", "evil.example")).status).toBe(403);
    const socket = new WebSocket(`ws://${base}/recordings/r/events/ws`, {
      headers: { Host: "evil.example" },
    });
    const [error] = (await once(socket, "error")) as [Error];
    expect(error.message).toContain("403");
  });

  it("takes nothing from a page of another site", async () => {
    const headers = { Origin: "https://evil.example" };
    const response = await fetch(`http://${base}/recordings/posted/events`, {
      method: "POST",
      headers,
      body: '{"type":4,"timestamp":1}',
    });
    expect(response.status).toBe(403);
    const socket = new WebSocket(`ws://${base}/recordings/posted/events/ws`, {
      headers,
    });
    const [error] = (await once(socket, "error")) as [Error];
    expect(error.message).toContain("403");
    expect(await readEvents("posted")).toBeNull();
  });

  it("stores what is posted", async () => {
    const response = await fetch(`http://${base}/recordings/posted/events`, {
      method: "POST",
      body: '{"type":4,"timestamp":1}',
    });
    expect(await response.json()).toEqual({ ok: true, received: 1 });
    expect(await readEvents("posted")).toHaveLength(1);
  });

  it("stores what a WebSocket sent before it stops", async () => {
    const socket = new WebSocket(
      `ws://${base}/recordings/socket/events/ws?token=local`,
    );
    await once(socket, "open");
    socket.send('{"type":4,"timestamp":1}');
    // An answer to the second message says that the first one arrived.
    socket.send("not an event");
    await once(socket, "message");
    await collector.stop();
    expect(await readEvents("socket")).toHaveLength(1);
  });
});
