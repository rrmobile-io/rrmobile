#!/usr/bin/env node
// Compares rrweb's recording interface with specs/api/rrweb-parity.md.
//
// 1. Coverage: every option, sampling key, input kind, plugin field, method,
//    event type, source, interaction and annotation type of the tracked rrweb
//    release must be named on the parity page.
// 2. Drift: when rrweb's latest release is newer than the tracked one, lists
//    what was added to or removed from each of those lists.
//
// No dependencies; needs Node 20 or newer and network access.
//
//   node .agents/skills/rrweb-sync/scripts/check.mjs
//     --json               machine-readable output
//     --fail-when-behind   exit 3 when rrweb has a newer release
//     --from <version>     use this as the tracked release (for testing)
//     --to <version>       compare with this release, not npm's latest
//
// Exit codes: 0 fine, 1 coverage gap or the check could not run, 3 behind.

import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../../..')
const PARITY_PAGE = 'specs/api/rrweb-parity.md'
const RAW = 'https://raw.githubusercontent.com/rrweb-io/rrweb'
const DIST_TAGS = 'https://registry.npmjs.org/-/package/@rrweb/record/dist-tags'

// The files that define rrweb's recording interface. If rrweb moves one, the
// fetch fails and this list has to be updated, together with the parity page.
const FILES = {
  options: 'packages/rrweb/src/types.ts',
  record: 'packages/rrweb/src/record/index.ts',
  types: 'packages/types/src/index.ts',
  snapshot: 'packages/rrweb-snapshot/src/types.ts',
  client: 'packages/browser-client/src/index.ts',
}

// ------------------------------------------------------------- arguments ----

const args = process.argv.slice(2)
const flag = (name) => args.includes(name)
const value = (name) => (args.includes(name) ? args[args.indexOf(name) + 1] : undefined)
const asJson = flag('--json')

function fail(message) {
  if (asJson) console.log(JSON.stringify({ ok: false, error: message }, null, 2))
  else console.error(`rrweb-sync: ${message}`)
  process.exit(1)
}

// --------------------------------------------------------------- parsing ----

/** The text between the brace that follows `start` and its matching brace. */
function block(text, start) {
  const at = text.search(start)
  if (at === -1) return null
  const open = text.indexOf('{', at)
  let depth = 0
  for (let i = open; i < text.length; i++) {
    if (text[i] === '{') depth++
    else if (text[i] === '}' && --depth === 0) return text.slice(open + 1, i)
  }
  return null
}

/** The keys written at the top level of a type's body. */
function keys(body) {
  if (body === null) return null
  const found = []
  let depth = 0
  for (const line of body.split('\n')) {
    const code = line.replace(/\/\/.*$/, '')
    const trimmed = code.trim()
    const isComment = trimmed.startsWith('*') || trimmed.startsWith('/*')
    if (depth === 0 && !isComment) {
      const m = trimmed.match(/^(?:'([^']+)'|([A-Za-z_]\w*))\??\s*:/)
      if (m) found.push(m[1] || m[2])
    }
    if (!isComment) for (const ch of code) depth += '({'.includes(ch) ? 1 : ')}'.includes(ch) ? -1 : 0
  }
  return found
}

/** The members of an enum, in order. */
function members(body) {
  if (body === null) return null
  return body
    .split('\n')
    .map((line) => line.replace(/\/\/.*$/, '').trim().match(/^'?(\w+)'?\s*(?:=[^,]*)?,?$/))
    .filter(Boolean)
    .map((m) => m[1])
}

function all(text, regex) {
  return [...text.matchAll(regex)].map((m) => m[1] || m[2])
}

/**
 * Every list the parity page has to cover, read from rrweb's source.
 * For the tracked release a list that cannot be read is an error, because the
 * coverage check would pass without it. For a newer release it is reported
 * with the drift, so one changed type does not hide the other changes.
 */
function readInterface(src, version, strict) {
  const annotation = src.types.match(/export type annotationData =([\s\S]*?);\n/)
  const lists = {
    'record options': keys(block(src.options, /export type recordOptions<T> = \{/)),
    'sampling keys': keys(block(src.types, /export type SamplingStrategy = Partial<\{/)),
    'input kinds': keys(block(src.snapshot, /export type MaskInputOptions = Partial<\{/)),
    'record plugin fields': keys(block(src.types, /export type RecordPlugin<[^>]*> = \{/)),
    'record methods': all(src.record, /^record\.(\w+) =/gm),
    'event types': members(block(src.types, /export enum EventType \{/)),
    'incremental sources': members(block(src.types, /export enum IncrementalSource \{/)),
    interactions: members(block(src.types, /export enum MouseInteractions \{/)),
    'annotation types': annotation ? all(annotation[1], /type: '(\w+)'/g) : null,
    // Not checked for coverage: the uploader's page is not written yet.
    'browser-client options': src.client ? keys(block(src.client, /export type clientConfig = \{/)) : [],
    'browser-client calls': src.client ? all(src.client, /^export (?:async )?function (\w+)|^export const (\w+)/gm) : [],
  }
  for (const [name, list] of Object.entries(lists)) {
    if (list && (list.length > 0 || name.startsWith('browser-client'))) continue
    if (strict)
      fail(`Could not read the ${name} of rrweb ${version}. rrweb changed how they are written; update the parsing in this script.`)
    unreadable.push(name)
    lists[name] = []
  }
  return lists
}

// Lists that could not be read from the newer release.
const unreadable = []

// -------------------------------------------------------------- fetching ----

async function get(url) {
  let res
  try {
    res = await fetch(url)
  } catch (error) {
    fail(`Could not reach ${new URL(url).host}: ${error.cause?.code || error.message}`)
  }
  return res
}

async function fetchInterface(version, strict) {
  const src = {}
  for (const [name, file] of Object.entries(FILES)) {
    const res = await get(`${RAW}/rrweb%40${version}/${file}`)
    if (res.status === 404 && name === 'client') {
      src[name] = '' // older releases have no browser-client
    } else if (!res.ok) {
      fail(`${file} is missing at tag rrweb@${version} (HTTP ${res.status}). If rrweb moved the file, update FILES in this script and the file table on the parity page.`)
    } else {
      src[name] = await res.text()
    }
  }
  return readInterface(src, version, strict)
}

// ------------------------------------------------------------------ main ----

const pagePath = path.join(ROOT, PARITY_PAGE)
if (!fs.existsSync(pagePath)) fail(`${PARITY_PAGE} does not exist.`)
const page = fs.readFileSync(pagePath, 'utf8')

const trackedOnPage = page.match(/^\|\s*rrweb release\s*\|\s*([\w.-]+)\s*\|/m)?.[1]
if (!trackedOnPage) fail(`${PARITY_PAGE} has no "rrweb release" row in its Tracked release table.`)
const tracked = value('--from') || trackedOnPage

let latest = value('--to')
if (!latest) {
  const res = await get(DIST_TAGS)
  if (!res.ok) fail(`npm answered HTTP ${res.status} for the @rrweb/record dist-tags.`)
  latest = (await res.json()).latest
  if (!latest) fail('npm reported no "latest" tag for @rrweb/record.')
}

const trackedLists = await fetchInterface(tracked, true)

// Coverage: a name counts as covered when the page has it in code, as `name`
// or, for a method, as `record.name`.
const missing = []
const escape = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
for (const [list, names] of Object.entries(trackedLists)) {
  if (list.startsWith('browser-client')) continue
  const prefix = list === 'record methods' ? 'record\\.' : ''
  for (const name of names) {
    if (!new RegExp('`' + prefix + escape(name) + '(?![\\w-])').test(page)) missing.push({ list, name })
  }
}

// Drift: what the latest release added or removed.
const behind = latest !== tracked
const changes = []
if (behind) {
  const latestLists = await fetchInterface(latest, false)
  for (const list of Object.keys(trackedLists)) {
    if (unreadable.includes(list)) continue
    const before = trackedLists[list]
    const after = latestLists[list]
    const added = after.filter((n) => !before.includes(n))
    const removed = before.filter((n) => !after.includes(n))
    if (added.length || removed.length) changes.push({ list, added, removed })
  }
}

if (process.env.GITHUB_OUTPUT) {
  fs.appendFileSync(process.env.GITHUB_OUTPUT, `tracked=${tracked}\nlatest=${latest}\nbehind=${behind}\n`)
}

if (asJson) {
  console.log(JSON.stringify({ ok: missing.length === 0, tracked, latest, behind, missing, changes, unreadable }, null, 2))
} else {
  console.log(`rrweb-sync: the specs track rrweb ${tracked}; rrweb's latest release is ${latest}.`)
  console.log('')
  if (missing.length === 0) {
    console.log(`Coverage: every part of the rrweb ${tracked} interface is named on ${PARITY_PAGE}.`)
  } else {
    console.log(`Coverage: ${missing.length} name(s) of rrweb ${tracked} are missing from ${PARITY_PAGE}:`)
    for (const { list, name } of missing) console.log(`  - ${name} (${list})`)
  }
  console.log('')
  if (!behind) {
    console.log('Drift: none. The tracked release is the latest.')
  } else if (changes.length === 0 && unreadable.length === 0) {
    console.log(`Drift: rrweb ${latest} is newer, and none of the tracked lists changed.`)
    console.log('Read the release notes for changed defaults or behavior, then update the tracked release on the parity page.')
  } else {
    console.log(`Drift: rrweb ${latest} is newer. Changes since ${tracked}:`)
    for (const { list, added, removed } of changes) {
      console.log(`  ${list}:`)
      for (const name of added) console.log(`    + ${name}`)
      for (const name of removed) console.log(`    - ${name}`)
    }
    for (const list of unreadable) {
      console.log(`  ${list}: could not be read in rrweb ${latest}. Compare this list by hand, then update the parsing in this script.`)
    }
    console.log('')
    console.log(`Compare: https://github.com/rrweb-io/rrweb/compare/rrweb%40${tracked}...rrweb%40${latest}`)
    console.log('Follow .agents/skills/rrweb-sync/SKILL.md to bring the parity page up to date.')
  }
}

if (missing.length) process.exit(1)
if (behind && flag('--fail-when-behind')) process.exit(3)
