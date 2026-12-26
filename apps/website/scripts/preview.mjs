#!/usr/bin/env node
// Serves the built site the way GitHub Pages does: `/android` finds
// `android.html`, a folder finds its `index.html`, and an unknown address gets
// `404.html` with status 404.
//
//   pnpm --filter website preview      http://localhost:4300

import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";

const output = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../dist/client",
);
const port = Number(process.env.PORT) || 4300;

const TYPES = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".json": "application/json",
  ".svg": "image/svg+xml",
  ".woff2": "font/woff2",
  ".txt": "text/plain; charset=utf-8",
  ".md": "text/markdown; charset=utf-8",
  ".png": "image/png",
  ".xml": "application/xml",
};

function find(urlPath) {
  const clean = path
    .normalize(decodeURIComponent(urlPath))
    .replace(/^(\.\.[/\\])+/, "");
  const target = path.join(output, clean);
  if (!target.startsWith(output)) return null;
  const candidates = urlPath.endsWith("/")
    ? [path.join(target, "index.html")]
    : [target, `${target}.html`, path.join(target, "index.html")];
  return (
    candidates.find(
      (candidate) =>
        fs.existsSync(candidate) && fs.statSync(candidate).isFile(),
    ) ?? null
  );
}

http
  .createServer((request, response) => {
    const urlPath = new URL(request.url ?? "/", "http://localhost").pathname;
    const file = find(urlPath);
    const status = file ? 200 : 404;
    const served = file ?? path.join(output, "404.html");
    response.writeHead(status, {
      "Content-Type": TYPES[path.extname(served)] ?? "application/octet-stream",
    });
    fs.createReadStream(served).pipe(response);
  })
  .listen(port, () =>
    console.log(`Serving ${output} at http://localhost:${port}`),
  );
