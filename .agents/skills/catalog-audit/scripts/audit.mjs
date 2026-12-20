#!/usr/bin/env node
// Catalog audit: walks the catalog of the Android example app on a device, and compares what
// the screen shows with what the recorder sent to the collector service.
//
//   node .agents/skills/catalog-audit/scripts/audit.mjs run --toolkit views
//   node .agents/skills/catalog-audit/scripts/audit.mjs run --toolkit compose --sections TXT,SEL
//   node .agents/skills/catalog-audit/scripts/audit.mjs open --toolkit views --section TXT
//   node .agents/skills/catalog-audit/scripts/audit.mjs capture --name txt-1
//   node .agents/skills/catalog-audit/scripts/audit.mjs scroll
//
// Options: --serial <device> (default: the only device), --collector <url> (default
// http://localhost:4100), --out <folder> (default: a new folder in the system's temporary
// folder; never a folder of this repo), --pages <most pages a section> (default 40).
//
// It needs adb, a device with the debug build of apps/android installed, and the collector
// service running. It reads no pixels itself: the screenshots it saves are for the reviewer.

import { execFileSync } from 'node:child_process'
import { mkdirSync, mkdtempSync, readFileSync, writeFileSync, existsSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { tmpdir } from 'node:os'
import { dirname, join, resolve, sep } from 'node:path'
import { fileURLToPath } from 'node:url'

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '../../../..')
const APP = 'io.rrmobile.demo'
const [command, ...rest] = process.argv.slice(2)
const options = {}
for (let i = 0; i < rest.length; i += 2) options[rest[i].replace(/^--/, '')] = rest[i + 1]

const collector = options.collector ?? 'http://localhost:4100'
const ADB = process.env.ANDROID_HOME ? join(process.env.ANDROID_HOME, 'platform-tools', 'adb') : 'adb'
const serial = options.serial ?? onlyDevice()
const sleep = (ms) => new Promise((done) => setTimeout(done, ms))

function adb(args, encoding = 'utf8') {
  return execFileSync(ADB, ['-s', serial, ...args], { encoding, maxBuffer: 64 * 1024 * 1024 })
}

function onlyDevice() {
  const lines = execFileSync(ADB, ['devices'], { encoding: 'utf8' }).split('\n').slice(1)
  const devices = lines.filter((line) => line.endsWith('\tdevice')).map((line) => line.split('\t')[0])
  if (devices.length !== 1) fail(`Name the device with --serial. Connected: ${devices.join(', ') || 'none'}`)
  return devices[0]
}

function fail(message) {
  console.error(message)
  process.exit(2)
}

function outFolder() {
  const folder = options.out ? resolve(options.out) : mkdtempSync(join(tmpdir(), 'catalog-audit-'))
  if ((folder + sep).startsWith(REPO + sep)) fail('--out must be outside this repo: findings and screenshots are not kept in it.')
  mkdirSync(folder, { recursive: true })
  return folder
}

/** The section codes of a toolkit's catalog, read from the app's own list. */
function sections(toolkit) {
  const file = toolkit === 'views' ? 'views/catalog/ViewsCatalogSections.kt' : 'catalog/CatalogSections.kt'
  const source = readFileSync(join(REPO, 'apps/android/app/src/main/java/io/rrmobile/demo', file), 'utf8')
  const pattern = toolkit === 'views' ? /ViewsCatalogSection\("([A-Z]{3})"/g : /code = "([A-Z]{3})"[^\n]*route = Routes/g
  return [...source.matchAll(pattern)].map((match) => match[1])
}

function density() {
  return Number(adb(['shell', 'wm', 'density']).match(/(\d+)\s*$/)[1]) / 160
}

async function open(toolkit, section) {
  adb(['shell', 'am', 'force-stop', APP])
  adb(['logcat', '-c'])
  adb(['reverse', 'tcp:4100', 'tcp:4100'])
  const before = new Set((await recordings()).map((recording) => recording.id))
  const level = Number(adb(['shell', 'getprop', 'ro.build.version.sdk']).trim())
  adb(['shell', 'am', 'start', '-n', `${APP}/.MainActivity`, '--es', 'rrmobileOpen', `${toolkit}/catalog/${section}`])
  for (let i = 0; i < 30; i++) {
    await sleep(500)
    // Other devices may be recording to the same collector: take this device's recording only.
    const fresh = (await recordings()).find(
      (recording) => !before.has(recording.id) && recording.rrmobile?.platform === 'android' && recording.rrmobile?.apiLevel === level,
    )
    if (fresh) {
      await sleep(2500)
      return fresh.id
    }
  }
  fail(`No recording reached ${collector} after opening ${toolkit}/catalog/${section}. Is recording on in the app's settings?`)
}

async function recordings() {
  const answer = await fetch(`${collector}/api/recordings`).catch(() => fail(`The collector service does not answer at ${collector}.`))
  return answer.json()
}

/** The wireframe tree as it stands after every event the collector holds. */
async function tree(recordingId) {
  const events = await (await fetch(`${collector}/api/recordings/${recordingId}/events`)).json()
  let root = null
  const byId = new Map()
  const index = (node, parent) => {
    node.parent = parent
    byId.set(node.id, node)
    for (const child of node.children ?? []) index(child, node)
  }
  const forget = (node) => {
    byId.delete(node.id)
    for (const child of node.children ?? []) forget(child)
  }
  for (const event of events) {
    if (event.type === 2) {
      byId.clear()
      root = structuredClone(event.data.node)
      index(root, null)
    } else if (event.type === 3 && event.data.source === 0 && root) {
      for (const remove of event.data.removes) {
        const node = byId.get(remove.id)
        if (!node?.parent) continue
        node.parent.children = node.parent.children.filter((child) => child !== node)
        forget(node)
      }
      for (const add of event.data.adds) {
        const parent = byId.get(add.parentId)
        if (!parent) continue
        parent.children ??= []
        const node = structuredClone(add.node)
        const at = add.nextId == null ? -1 : parent.children.findIndex((child) => child.id === add.nextId)
        if (at < 0) parent.children.push(node)
        else parent.children.splice(at, 0, node)
        index(node, parent)
      }
      for (const text of event.data.texts) if (byId.has(text.id)) byId.get(text.id).text = text.value
      for (const change of event.data.attributes) {
        const node = byId.get(change.id)
        if (!node) continue
        for (const [key, value] of Object.entries(change.attributes)) {
          if (value === null) delete node[key]
          else if (key === 'style') {
            node.style = { ...node.style, ...value }
            for (const name of Object.keys(value)) if (value[name] === null) delete node.style[name]
          } else node[key] = value
        }
      }
    }
  }
  return { root, events }
}

function walk(node, visit, left = 0, top = 0) {
  if (!node) return
  visit(node, left, top)
  for (const child of node.children ?? []) walk(child, visit, left, top)
}

/** What the device shows: every node of the accessibility tree that is on screen. */
function screen(scale) {
  let xml = ''
  for (let attempt = 0; attempt < 3 && !xml.includes('<hierarchy'); attempt++) {
    try {
      xml = adb(['exec-out', 'uiautomator', 'dump', '/dev/tty'])
    } catch {
      xml = ''
    }
  }
  const nodes = []
  for (const match of xml.matchAll(/<node ([^>]*?)\/?>/g)) {
    const attribute = (name) => decode(match[1].match(new RegExp(` ?${name}="([^"]*)"`))?.[1] ?? '')
    const bounds = attribute('bounds').match(/\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]/)
    if (!bounds) continue
    const [x1, y1, x2, y2] = bounds.slice(1).map((value) => Number(value) / scale)
    nodes.push({
      id: attribute('resource-id').replace(/^.*:id\//, ''),
      type: attribute('class').split('.').pop(),
      text: attribute('text'),
      password: attribute('password') === 'true',
      x: x1,
      y: y1,
      width: x2 - x1,
      height: y2 - y1,
    })
  }
  return nodes
}

function decode(text) {
  return text
    .replace(/&#(\d+);/g, (_, code) => String.fromCodePoint(Number(code)))
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&apos;/g, "'")
    .replace(/&amp;/g, '&')
}

const plain = (text) => String(text ?? '').replace(/\s+/g, ' ').trim()

/** Compares one screenful with the wireframes. Returns the findings. */
function compare(nodes, root, viewport) {
  const findings = []
  const texts = []
  let masked = 0
  walk(root, (node) => {
    if (typeof node.text === 'string') texts.push(plain(node.text))
    if (typeof node.value === 'string') texts.push(plain(node.value))
    if (typeof node.placeholder === 'string') texts.push(plain(node.placeholder))
    if (/^[*•\s]+$/.test(node.text ?? '') && plain(node.text)) masked++
    if (!(node.width > 0 && node.height > 0)) return
    // A wireframe's place is counted from its parent, so it is named by its nearest identifier.
    let named = node
    while (named && !named.identifier) named = named.parent
    const where = `${Math.round(node.width)}x${Math.round(node.height)}${named ? ' in ' + named.identifier : ''}`
    if (node.type === 'image' && !node.src && !node.vector) findings.push({ kind: 'empty-image', detail: where })
    if (node.type === 'placeholder') findings.push({ kind: 'placeholder', detail: `${node.label ?? 'no label'} ${where}` })
  })
  const all = texts.join('\n')
  for (const node of nodes) {
    const text = plain(node.text)
    if (!text || node.password || node.height <= 0 || node.y >= viewport.height) continue
    if (all.includes(text)) continue
    // A text may be recorded in parts: a paragraph each, or around an inline box. Then every
    // word of it is still there.
    const words = text.split(/[^\p{L}\p{N}]+/u).filter((word) => word.length > 2)
    if (words.length > 1 && words.every((word) => all.includes(word))) continue
    findings.push({ kind: masked ? 'text-missing-or-masked' : 'text-missing', detail: `"${text.slice(0, 80)}"${node.id ? ' in ' + node.id : ''}` })
  }
  return { findings, masked }
}

/** Errors the app or the recorder wrote to the device's log since the section was opened. */
function logErrors() {
  const log = adb(['logcat', '-d', '-v', 'brief'])
  const lines = log.split('\n').filter((line) => /FATAL EXCEPTION|The SDK reported an error|E\/rrmobile/i.test(line))
  return lines.map((line) => ({ kind: 'log-error', detail: line.trim().slice(0, 200) }))
}

async function capture(folder, name, recordingId, scale) {
  const png = adb(['exec-out', 'screencap', '-p'], 'buffer')
  writeFileSync(join(folder, `${name}-device.png`), png)
  const nodes = screen(scale)
  const { root, events } = await tree(recordingId)
  const meta = events.findLast((event) => event.type === 4)?.data ?? {}
  writeFileSync(join(folder, `${name}-wireframes.json`), JSON.stringify(root, (key, value) => (key === 'parent' ? undefined : value), 1))
  const result = root ? compare(nodes, root, { width: meta.width, height: meta.height }) : { findings: [{ kind: 'no-snapshot', detail: 'the recording has no full snapshot' }], masked: 0 }
  return { ...result, hash: createHash('sha1').update(JSON.stringify(nodes)).digest('hex') }
}

function scroll() {
  const [, width, height] = adb(['shell', 'wm', 'size']).match(/(\d+)x(\d+)\s*$/).map(Number)
  // Near the left edge, where the page's own margin is: a swipe in the middle moves a list or a
  // picker inside the page instead of the page.
  const x = Math.round(width * 0.03)
  adb(['shell', 'input', 'swipe', String(x), String(Math.round(height * 0.72)), String(x), String(Math.round(height * 0.3)), '600'])
}

const stateFile = join(tmpdir(), `catalog-audit-${serial}.json`)

if (command === 'sections') {
  console.log(sections(options.toolkit ?? 'views').join(' '))
} else if (command === 'open') {
  const id = await open(options.toolkit ?? 'views', options.section ?? fail('Name the section with --section.'))
  const folder = outFolder()
  writeFileSync(stateFile, JSON.stringify({ id, folder }))
  console.log(`recording ${id}\nreplay ${collector}/sessions/${id}\nfiles ${folder}`)
} else if (command === 'scroll') {
  scroll()
  await sleep(1500)
} else if (command === 'capture') {
  if (!existsSync(stateFile)) fail('Run "open" first.')
  const { id, folder } = JSON.parse(readFileSync(stateFile, 'utf8'))
  const name = options.name ?? `page-${Date.now()}`
  const result = await capture(folder, name, id, density())
  console.log(`screenshot ${join(folder, name + '-device.png')}\nreplay ${collector}/sessions/${id}`)
  for (const finding of [...result.findings, ...logErrors()]) console.log(`${finding.kind}: ${finding.detail}`)
} else if (command === 'run') {
  const toolkit = options.toolkit ?? fail('Name the catalog with --toolkit views or --toolkit compose.')
  const wanted = options.sections ? options.sections.split(',') : sections(toolkit)
  const folder = outFolder()
  const scale = density()
  const most = Number(options.pages ?? 40)
  const report = []
  for (const section of wanted) {
    const id = await open(toolkit, section)
    const found = new Map()
    let pages = 0
    let last = ''
    for (; pages < most; pages++) {
      const result = await capture(folder, `${toolkit}-${section}-${String(pages + 1).padStart(2, '0')}`, id, scale)
      if (result.hash === last) break
      last = result.hash
      for (const finding of result.findings) {
        const key = `${finding.kind}: ${finding.detail}`
        if (!found.has(key)) found.set(key, { ...finding, page: pages + 1 })
      }
      scroll()
      await sleep(1500)
    }
    for (const finding of logErrors()) found.set(`${finding.kind}: ${finding.detail}`, { ...finding, page: 0 })
    report.push({ toolkit, section, recording: id, replay: `${collector}/sessions/${id}`, pages, findings: [...found.values()] })
    console.log(`${toolkit} ${section}: ${pages} pages, ${found.size} findings`)
  }
  writeFileSync(join(folder, `report-${toolkit}.json`), JSON.stringify(report, null, 1))
  const lines = [`# Catalog audit: ${toolkit} on ${serial}`, '']
  for (const entry of report) {
    lines.push(`## ${entry.section} (${entry.pages} pages)`, '', `Replay: ${entry.replay}`, '')
    if (!entry.findings.length) lines.push('Nothing found by the script.', '')
    for (const finding of entry.findings) lines.push(`- [ ] ${finding.kind}${finding.page ? ` (page ${finding.page})` : ''}: ${finding.detail}`)
    lines.push('')
  }
  writeFileSync(join(folder, `report-${toolkit}.md`), lines.join('\n'))
  console.log(`report ${join(folder, `report-${toolkit}.md`)}`)
} else {
  fail('Commands: sections, open, scroll, capture, run. See the top of this file.')
}
