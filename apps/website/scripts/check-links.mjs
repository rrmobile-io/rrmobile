#!/usr/bin/env node
// Checks that every link and asset of the website's pages leads to a file in
// the built site, resolved the way GitHub Pages resolves it: the path itself,
// the path with `.html`, or `index.html` inside it. Links into /docs count.
// Exits with 1 when one leads nowhere.
//
// The spec site's own pages are left out: its published pages may link to pages
// that are still drafts, which VitePress leaves out on purpose. Those are
// counted and reported, not failed.

import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const output = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../dist/client')

function* htmlFiles(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name)
    if (entry.isDirectory()) yield* htmlFiles(full)
    else if (entry.name.endsWith('.html')) yield full
  }
}

function resolves(link) {
  const clean = decodeURIComponent(link.split('#')[0].split('?')[0])
  if (clean === '') return true
  const target = path.join(output, clean)
  const candidates = clean.endsWith('/') ? [path.join(target, 'index.html')] : [target, `${target}.html`, path.join(target, 'index.html')]
  return candidates.some((candidate) => fs.existsSync(candidate) && fs.statSync(candidate).isFile())
}

if (!fs.existsSync(output)) {
  console.error(`check-links: ${output} does not exist. Build the site first.`)
  process.exit(1)
}

const broken = []
let docsBroken = 0
let checked = 0
for (const file of htmlFiles(output)) {
  const page = '/' + path.relative(output, file).split(path.sep).join('/')
  const inDocs = page.startsWith('/docs/')
  const html = fs.readFileSync(file, 'utf8')
  for (const match of html.matchAll(/\s(?:href|src)="(\/(?!\/)[^"]*)"/g)) {
    const link = match[1]
    checked += 1
    if (resolves(link)) continue
    if (inDocs) docsBroken += 1
    else broken.push(`${page} → ${link}`)
  }
}

if (docsBroken > 0) console.log(`check-links: the spec site has ${docsBroken} links to pages it does not publish (drafts). Not checked.`)
if (broken.length > 0) {
  console.error(`check-links: ${broken.length} links lead nowhere:\n  ${[...new Set(broken)].join('\n  ')}`)
  process.exit(1)
}
console.log(`check-links: ${checked} links checked; every link of the website leads to a page.`)
