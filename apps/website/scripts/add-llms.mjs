#!/usr/bin/env node
// Finishes the files the docs' build writes for AI tools: llms.txt,
// llms-full.txt and the Markdown copy of each page. Their links get full
// addresses, since such a file is read away from the site, and a link to a
// page the docs leave out becomes its text, as it does in the pages. Then
// llms.txt is copied to the top of the site, where tools look for it.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const output = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../dist/client",
);
const docs = path.join(output, "docs");
const site = "https://www.rrmobile.io";

const isFile = (file) => fs.existsSync(file) && fs.statSync(file).isFile();
const isPage = (address) => {
  const file = path.join(output, decodeURIComponent(address));
  return address.endsWith("/")
    ? isFile(path.join(file, "index.html"))
    : isFile(file) || isFile(`${file}.html`);
};

let linked = 0;
let unlinked = 0;
const files = fs
  .readdirSync(docs, { recursive: true })
  .filter((file) => /(\.md|^llms(-full)?\.txt)$/.test(file));
for (const file of files) {
  const full = path.join(docs, file);
  const text = fs
    .readFileSync(full, "utf8")
    .replace(
      /\[([^\]]*)\]\((\/[^)\s#]*)(#[^)\s]*)?\)/g,
      (_, label, link, fragment = "") => {
        // The docs write a link from their own top, `/guide/replay`; the site serves it under /docs.
        const address = link.startsWith("/docs/") ? link : `/docs${link}`;
        if (!isPage(address)) {
          unlinked += 1;
          return label;
        }
        linked += 1;
        return `[${label}](${site}${address}${fragment})`;
      },
    );
  fs.writeFileSync(full, text);
}

const list = path.join(docs, "llms.txt");
if (!isFile(list) || linked === 0) {
  console.error(
    "add-llms: the docs have no llms.txt, or no links in it. Build the docs first.",
  );
  process.exit(1);
}
fs.copyFileSync(list, path.join(output, "llms.txt"));
console.log(
  `add-llms: ${linked} links in ${files.length} files have full addresses, and ${unlinked} to pages left out are plain text.`,
);
