#!/usr/bin/env node
// Captures the iOS example app's catalog row by row, beside the replay of its recording.
//
// For every row of every section, on the SwiftUI side and the UIKit side, it opens the app on that
// row with `-startRoute`, waits until the recording settles, and takes a screenshot of the
// simulator. Then it draws the recording's last frame in a headless Chrome, with the rrweb player
// the collector service replays recordings with, and takes a screenshot of it at the same size. It
// puts the two side by side with the places that differ marked, and lists every capture in
// `manifest.json` and `summary.md`.
//
// Needs Node 22 or newer (for its WebSocket), Xcode's simctl, Google Chrome, the collector service
// running, its packages installed (`pnpm install`), and the app installed on a booted simulator.
// Nothing else.
//
// Usage, from the repo root:
//   node .agents/skills/ios-catalog-audit/scripts/capture.mjs --devices <udid>,<udid> [options]
//
// Options:
//   --devices <udid>,...    the simulators, which share the captures: each takes the next one. The
//                           app opens on one at a time, until its recording has begun
//   --device <udid>         one simulator; "booted" when only one is booted (default)
//   --sides swiftui,uikit   which side of the app (default both)
//   --sections TXT,INP      which catalog sections (default all)
//   --rows TXT-12,INP-U01   only these rows and the screens they open
//   --conditions light,dark,rtl   which conditions (default light)
//   --no-screens            leave out the screens that rows open
//   --out <dir>             where the captures go (default a new folder in the system's temp folder)
//   --again                 capture again what the folder holds already
//   --collector <url>       the collector service (default http://localhost:4100)
//   --chrome <path>         Chrome or Chromium (default Google Chrome in /Applications, or $CHROME_PATH)
//   --list                  print what would be captured and stop
//   --clean <list.md>       delete from the collector the recordings of the run in --out that the
//                           list does not name, and stop

import { execFileSync, spawn } from 'node:child_process'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, relative, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../../../..')
const APP = join(ROOT, 'apps/ios/App')
const BUNDLE_ID = 'io.rrmobile.demo'
/** The rrweb player the collector service replays recordings with. */
const PLAYER = join(ROOT, 'apps/collector-service/node_modules/rrweb-player/dist')
// Each condition sets every argument, so a simulator carries nothing over from its last capture.
const CONDITIONS = {
  light: ['-theme', 'light', '-rtl', 'NO'],
  dark: ['-theme', 'dark', '-rtl', 'NO'],
  rtl: ['-theme', 'light', '-rtl', 'YES'],
}
/** How long a screen may keep changing before it is captured as it is, in milliseconds. */
const SETTLE_LIMIT = 10_000
/** The top of the screen the status bar covers, in points. The replay has no status bar. */
const STATUS_BAR = 62
/** The side of a square the comparison averages, in points. */
const BLOCK = 8
/** How far apart two averaged squares may be, as a distance between colors, before they differ. */
const THRESHOLD = 28

// MARK: Arguments

function parseArgs(argv) {
  const args = { sides: ['swiftui', 'uikit'], conditions: ['light'], screens: true }
  for (let i = 0; i < argv.length; i++) {
    const key = argv[i]
    const value = () => {
      const next = argv[++i]
      if (next === undefined) fail(`${key} needs a value.`)
      return next
    }
    const list = () => value().split(',').map((part) => part.trim()).filter(Boolean)
    if (key === '--device') args.devices = [value()]
    else if (key === '--devices') args.devices = list()
    else if (key === '--sides') args.sides = list()
    else if (key === '--sections') args.sections = list().map((code) => code.toUpperCase())
    else if (key === '--rows') args.rows = list().map((row) => row.toUpperCase())
    else if (key === '--conditions') args.conditions = list()
    else if (key === '--no-screens') args.screens = false
    else if (key === '--out') args.out = resolve(value())
    else if (key === '--again') args.again = true
    else if (key === '--collector') args.collector = value().replace(/\/+$/, '')
    else if (key === '--chrome') args.chrome = value()
    else if (key === '--list') args.list = true
    else if (key === '--clean') args.clean = resolve(value())
    else if (key === '--help' || key === '-h') {
      console.log(readFileSync(fileURLToPath(import.meta.url), 'utf8').split('\n').filter((line) => line.startsWith('//')).map((line) => line.slice(3)).join('\n'))
      process.exit(0)
    } else fail(`Unknown option ${key}. --help lists them.`)
  }
  for (const side of args.sides) if (side !== 'swiftui' && side !== 'uikit') fail(`--sides takes swiftui and uikit, not ${side}.`)
  for (const condition of args.conditions) if (!CONDITIONS[condition]) fail(`--conditions takes light, dark and rtl, not ${condition}.`)
  args.devices ??= ['booted']
  args.collector ??= 'http://localhost:4100'
  args.chrome ??= process.env.CHROME_PATH ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  return args
}

function fail(message) {
  console.error(`capture: ${message}`)
  process.exit(1)
}

// MARK: The catalog, from the app's source

function swiftFiles(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) =>
    entry.isDirectory() ? swiftFiles(join(dir, entry.name)) : entry.name.endsWith('.swift') ? [join(dir, entry.name)] : [],
  )
}

function matches(files, pattern) {
  const found = new Set()
  for (const file of files) for (const match of readFileSync(file, 'utf8').matchAll(pattern)) found.add(match[1])
  return found
}

const byId = (a, b) => a.localeCompare(b, 'en', { numeric: true })

/** The rows of each side, the screens that rows open by a start route, and those only a tap opens. */
function catalog() {
  const swiftUI = swiftFiles(join(APP, 'Catalog'))
  const uiKit = swiftFiles(join(APP, 'UIKit/Catalog'))
  const sections = readFileSync(join(APP, 'Catalog/CatalogSections.swift'), 'utf8')
  const swiftUIScreens = sections.match(/static let ids: Set<String> = \[([\s\S]*?)\]/)?.[1] ?? ''
  return {
    swiftui: {
      rows: [...matches(swiftUI, /\bElement\(\s*id:\s*"([A-Z]{3}-\d+)"/g)].sort(byId),
      screens: [...swiftUIScreens.matchAll(/"([^"]+)"/g)].map((match) => match[1]).sort(byId),
      taps: [...matches(swiftUI, /\bCoverButton\([^)]*?id:\s*"([A-Z]{3}-[A-Za-z0-9-]+)"/g)].sort(byId),
    },
    uikit: {
      rows: [...matches(uiKit, /\bUKElementRow\(\s*id:\s*"([A-Z]{3}-U?\d+)"/g)].sort(byId),
      // The keys of the sections' `demos`: a row's own screen. A ternary's string is not one.
      screens: [...matches(uiKit, /(?<!\?\s*)"([A-Z]{3}-U?\d+-[a-z0-9-]+)"\s*:/g)].sort(byId),
      taps: [...matches(uiKit, /\bUKCoverButton\([^)]*?id:\s*"([A-Z]{3}-[A-Za-z0-9-]+)"/g)].sort(byId),
    },
  }
}

/** Every capture the arguments ask for, in the order they are taken. */
function plan(args) {
  const { swiftui, uikit } = catalog()
  const sides = { swiftui, uikit }
  const wanted = (id) =>
    (!args.sections || args.sections.includes(id.slice(0, 3))) &&
    (!args.rows || args.rows.some((row) => id === row || id.startsWith(`${row}-`)))
  const captures = []
  for (const condition of args.conditions) {
    for (const side of args.sides) {
      const { rows, screens } = sides[side]
      const ids = [...rows.map((id) => ({ id, kind: 'row' })), ...(args.screens ? screens.map((id) => ({ id, kind: 'screen' })) : [])]
      ids.sort((a, b) => byId(a.id, b.id))
      for (const { id, kind } of ids) {
        if (!wanted(id)) continue
        const section = id.slice(0, 3)
        const route = `${side === 'uikit' ? 'uikit/' : ''}catalog/${section}/${id}`
        captures.push({ condition, side, section, id, kind, route })
      }
    }
  }
  return captures
}

// MARK: The simulator and the collector

function simctl(...args) {
  return execFileSync('xcrun', ['simctl', ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] })
}

const sleep = (ms) => new Promise((done) => setTimeout(done, ms))

/** Asks the collector, three times at most: it can fail while it writes a recording. */
async function getJSON(url) {
  for (let attempt = 1; ; attempt++) {
    const response = await fetch(url)
    if (response.ok) return response.json()
    if (attempt === 3) throw new Error(`${url} answered ${response.status}`)
    await sleep(300)
  }
}

/**
 * The app opens on one simulator at a time, and the next waits until that launch's recording has
 * begun. A new recording then belongs to the launch that waits for it, whichever simulator it is on.
 */
let opening = Promise.resolve()
function oneAtATime(task) {
  const run = opening.then(task)
  opening = run.catch(() => {})
  return run
}

/** The recordings that a capture has taken. */
const claimed = new Set()

/** Opens the app on a route on a simulator, and waits for its recording to settle. */
async function openApp(args, device, capture) {
  let started = Date.now()
  // Another app, such as one on an Android emulator, may send to the same collector.
  const screen = `${capture.side === 'uikit' ? 'uikit/' : ''}catalog/`
  let recording = await oneAtATime(async () => {
    started = Date.now()
    simctl('launch', '--terminate-running-process', device, BUNDLE_ID, '-startRoute', capture.route, ...CONDITIONS[capture.condition])
    while (Date.now() - started < SETTLE_LIMIT) {
      await sleep(250)
      const all = await getJSON(`${args.collector}/api/recordings`)
      const found = all.find(
        (one) =>
          !claimed.has(one.id) &&
          one.createdAt >= started - 500 &&
          one.rrmobile?.platform === 'ios' &&
          one.screens.some((name) => name.startsWith(screen)),
      )
      if (found) {
        claimed.add(found.id)
        return found
      }
    }
    return null
  })
  if (!recording) return { recording: null, settled: false }
  // Settled: no new event for 1.5 seconds, at least 2.5 seconds after the app opened.
  let count = -1
  let still = Date.now()
  while (Date.now() - started < SETTLE_LIMIT) {
    await sleep(300)
    recording = await getJSON(`${args.collector}/api/recordings/${recording.id}`)
    if (recording.eventCount !== count) {
      count = recording.eventCount
      still = Date.now()
    } else if (Date.now() - still >= 1500 && Date.now() - started >= 2500) {
      return { recording, settled: true }
    }
  }
  return { recording, settled: false }
}

/**
 * Converts a recording's events with the converter in this checkout, as the collector converts them
 * with its own: the uploader's own events are left out. A run audits the converter it is run from.
 */
let converter
async function convert(events) {
  converter ??= await import(pathToFileURL(join(ROOT, 'sdks/converter/src/index.ts')).href)
  let warnings = 0
  const own = (event) => event.type === 5 && ['recording-meta', 'pageview-meta'].includes(event.data?.tag)
  try {
    const instance = new converter.Converter({ onWarning: () => warnings++ })
    return { events: instance.convertAll(events.filter((event) => !own(event))), warnings, refused: null }
  } catch (error) {
    if (error instanceof converter.ConverterError) return { events: null, warnings, refused: error.message }
    throw error
  }
}

/** The size of the screen the recording was made on, in points, as numbers. */
function screenSize(recording) {
  const width = Number(recording.viewport?.width)
  const height = Number(recording.viewport?.height)
  return width > 0 && height > 0 ? { width, height } : { width: 402, height: 874 }
}

// MARK: Chrome, over the DevTools protocol

class Chrome {
  static async launch(path) {
    if (!existsSync(path)) fail(`No Chrome at ${path}. Pass --chrome or set CHROME_PATH.`)
    const profile = mkdtempSync(join(tmpdir(), 'rrmobile-audit-chrome-'))
    const process_ = spawn(
      path,
      ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', '--no-default-browser-check', '--hide-scrollbars', '--mute-audio', 'about:blank'],
      { stdio: 'ignore' },
    )
    const portFile = join(profile, 'DevToolsActivePort')
    for (let i = 0; i < 100 && !existsSync(portFile); i++) await sleep(100)
    if (!existsSync(portFile)) fail('Chrome did not start.')
    const port = readFileSync(portFile, 'utf8').split('\n')[0]
    const { webSocketDebuggerUrl } = await getJSON(`http://127.0.0.1:${port}/json/version`)
    const chrome = new Chrome(process_, profile, new WebSocket(webSocketDebuggerUrl))
    await new Promise((done, failed) => {
      chrome.socket.addEventListener('open', done, { once: true })
      chrome.socket.addEventListener('error', failed, { once: true })
    })
    return chrome
  }

  constructor(process_, profile, socket) {
    this.process = process_
    this.profile = profile
    this.socket = socket
    this.next = 1
    this.waiting = new Map()
    socket.addEventListener('message', (event) => {
      const message = JSON.parse(event.data)
      const pending = this.waiting.get(message.id)
      if (!pending) return
      this.waiting.delete(message.id)
      if (message.error) pending.failed(new Error(`${pending.method}: ${message.error.message}`))
      else pending.done(message.result)
    })
  }

  send(method, params = {}, sessionId) {
    const id = this.next++
    this.socket.send(JSON.stringify({ id, method, params, sessionId }))
    return new Promise((done, failed) => this.waiting.set(id, { done, failed, method }))
  }

  async page(width, height) {
    const { targetId } = await this.send('Target.createTarget', { url: 'about:blank' })
    const { sessionId } = await this.send('Target.attachToTarget', { targetId, flatten: true })
    const page = {
      send: (method, params) => this.send(method, params, sessionId),
      evaluate: async (expression) => {
        const { result, exceptionDetails } = await page.send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true })
        if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text)
        return result.value
      },
      close: () => this.send('Target.closeTarget', { targetId }),
    }
    await page.send('Page.enable')
    await page.send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1, mobile: false })
    return page
  }

  async close() {
    const exited = new Promise((done) => this.process.once('exit', done))
    this.process.kill()
    await Promise.race([exited, sleep(5000)])
    rmSync(this.profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 })
  }
}

/**
 * Draws the recording's last frame with the collector's rrweb player, at the size of the screen it
 * was recorded on, and takes a screenshot of it at the phone screenshot's width in pixels. Also
 * says what the converter made of the recording.
 */
async function replayShot(chrome, args, recording, widthPx, file) {
  const response = await fetch(`${args.collector}/api/recordings/${recording.id}/events`)
  if (!response.ok) throw new Error(`The collector answered ${response.status} for the recording's events.`)
  const converted = await convert(await response.json())
  if (converted.refused) return { refused: converted.refused, warnings: converted.warnings, file: null }
  const warnings = converted.warnings
  // Written as JSON, so that only JSON reaches the page's script.
  const events = JSON.stringify(converted.events)
  const viewport = screenSize(recording)
  const page = await chrome.page(viewport.width + 40, viewport.height + 40)
  try {
    await page.evaluate(readFileSync(join(PLAYER, 'rrweb-player.umd.cjs'), 'utf8'))
    const style = `${readFileSync(join(PLAYER, 'style.css'), 'utf8')}
      body { margin: 0 }
      .rr-player { box-shadow: none !important; border-radius: 0 !important }
      .replayer-mouse, .replayer-mouse-tail { display: none !important }`
    const state = await page.evaluate(`(async () => {
      const style = document.createElement('style')
      style.textContent = ${JSON.stringify(style)}
      document.head.append(style)
      const Player = window.rrwebPlayer.default ?? window.rrwebPlayer
      const player = new Player({
        target: document.body,
        props: { events: ${events}, width: ${viewport.width}, height: ${viewport.height}, autoPlay: false, showController: false, mouseTail: false },
      })
      // The player shows the screen just before an event at the time it goes to: past the last one.
      player.goto(player.getMetaData().totalTime + 1000, false)
      const frame = document.querySelector('.replayer-wrapper iframe')
      const until = Date.now() + 5000
      // Pictures and fonts load after the frame is built.
      while (Date.now() < until) {
        const pictures = [...(frame?.contentDocument?.images ?? [])]
        if (frame?.contentDocument?.body && pictures.every((picture) => picture.complete)) break
        await new Promise((done) => setTimeout(done, 100))
      }
      await frame?.contentDocument?.fonts?.ready
      await new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)))
      const rect = document.querySelector('.replayer-wrapper')?.getBoundingClientRect()
      return { drawn: !!frame?.contentDocument?.body?.childElementCount, rect: rect && { x: rect.x, y: rect.y, width: rect.width, height: rect.height } }
    })()`)
    if (!state.drawn || !state.rect) return { refused: null, warnings, file: null, status: 'the player drew nothing' }
    const { data } = await page.send('Page.captureScreenshot', {
      format: 'png',
      captureBeyondViewport: true,
      clip: { ...state.rect, scale: widthPx / state.rect.width },
    })
    writeFileSync(file, Buffer.from(data, 'base64'))
    return { refused: null, warnings, file }
  } finally {
    await page.close().catch(() => {})
  }
}

/** Puts the phone and the replay side by side, marks the squares that differ, and scores them. */
async function comparison(chrome, capture, phone, replay, viewport, file) {
  const page = await chrome.page(400, 400)
  try {
    const result = await page.evaluate(`(async () => {
      const load = (data) => new Promise((done, failed) => {
        const image = new Image()
        image.onload = () => done(image)
        image.onerror = () => failed(new Error('A picture did not load.'))
        image.src = 'data:image/png;base64,' + data
      })
      const [phone, replay] = await Promise.all([load(${JSON.stringify(readFileSync(phone).toString('base64'))}), load(${JSON.stringify(readFileSync(replay).toString('base64'))})])
      const width = ${viewport.width}
      const height = Math.round(width * phone.height / phone.width)
      const block = ${BLOCK}, top = ${STATUS_BAR}
      const columns = Math.ceil(width / block), rows = Math.ceil(height / block)
      // Each picture shrunk to one pixel a square: a pixel is the average of its square.
      const shrink = (image) => {
        const canvas = document.createElement('canvas')
        canvas.width = columns
        canvas.height = rows
        const context = canvas.getContext('2d')
        context.imageSmoothingQuality = 'high'
        context.drawImage(image, 0, 0, columns, rows)
        return context.getImageData(0, 0, columns, rows).data
      }
      const a = shrink(phone), b = shrink(replay)
      const differing = []
      let counted = 0
      for (let y = Math.ceil(top / block); y < rows; y++) {
        for (let x = 0; x < columns; x++) {
          const i = (y * columns + x) * 4
          counted++
          const distance = Math.hypot(a[i] - b[i], a[i + 1] - b[i + 1], a[i + 2] - b[i + 2])
          if (distance > ${THRESHOLD}) differing.push([x, y])
        }
      }
      const gap = 12, header = 28
      const canvas = document.createElement('canvas')
      canvas.width = width * 3 + gap * 2
      canvas.height = height + header
      const context = canvas.getContext('2d')
      context.fillStyle = '#ffffff'
      context.fillRect(0, 0, canvas.width, canvas.height)
      context.fillStyle = '#111111'
      context.font = '600 15px -apple-system, Helvetica, sans-serif'
      const score = counted ? differing.length / counted : 0
      context.fillText(${JSON.stringify(`${capture.id} · ${capture.side === 'uikit' ? 'UIKit' : 'SwiftUI'} · ${capture.condition}`)} + ' · ' + (score * 100).toFixed(1) + '% differs', 4, 19)
      context.font = '13px -apple-system, Helvetica, sans-serif'
      context.fillStyle = '#666666'
      context.fillText('phone', width - 44, 19)
      context.fillText('replay', width * 2 + gap - 44, 19)
      context.fillText('what differs', width * 3 + gap * 2 - 82, 19)
      context.drawImage(phone, 0, header, width, height)
      context.drawImage(replay, width + gap, header, width, height)
      context.globalAlpha = 0.35
      context.drawImage(phone, (width + gap) * 2, header, width, height)
      context.globalAlpha = 0.55
      context.fillStyle = '#ff1f4b'
      for (const [x, y] of differing) context.fillRect((width + gap) * 2 + x * block, header + y * block, block, block)
      context.globalAlpha = 1
      context.fillStyle = 'rgba(0, 0, 0, 0.06)'
      context.fillRect((width + gap) * 2, header, width, top)
      return { score, png: canvas.toDataURL('image/png').split(',')[1] }
    })()`)
    writeFileSync(file, Buffer.from(result.png, 'base64'))
    return Math.round(result.score * 1000) / 10
  } finally {
    await page.close().catch(() => {})
  }
}

// MARK: The run

function pngWidth(file) {
  return readFileSync(file).readUInt32BE(16)
}

function writeSummary(out, entries, args) {
  const lines = ['# Catalog captures', '', `${entries.length} captures. The percentage is the share of the screen below the status bar that differs; it orders the review and proves nothing by itself.`, '']
  const groups = new Map()
  for (const entry of entries) {
    const key = `${entry.condition} · ${entry.side === 'uikit' ? 'UIKit' : 'SwiftUI'}`
    if (!groups.has(key)) groups.set(key, [])
    groups.get(key).push(entry)
  }
  for (const [key, group] of groups) {
    lines.push(`## ${key}`, '', '| Row | Differs | Flags | Pair | Recording |', '| --- | --- | --- | --- | --- |')
    for (const entry of [...group].sort((a, b) => (b.score ?? 101) - (a.score ?? 101))) {
      const flags = [
        !entry.recordingId && 'no recording',
        entry.recordingId && !entry.settled && 'kept changing',
        entry.refused && 'converter refused',
        entry.warnings > 0 && `${entry.warnings} converter warnings`,
        entry.recordingId && !entry.refused && !entry.files.replay && `no replay (${entry.error ?? entry.problem ?? 'unknown'})`,
      ].filter(Boolean)
      const score = entry.score === null || entry.score === undefined ? '–' : `${entry.score}%`
      const pair = entry.files.pair ? `[pair](${entry.files.pair})` : '–'
      lines.push(`| ${entry.id}${entry.kind === 'screen' ? ' (screen)' : ''} | ${score} | ${flags.join(', ') || '–'} | ${pair} | ${entry.recordingId ?? '–'} |`)
    }
    lines.push('')
  }
  const sides = catalog()
  lines.push('## Not opened by the script', '', 'These rows open a full-screen cover with a tap, so no start route reaches it. Sheets, alerts, menus and other overlays also open only with a tap.', '')
  for (const side of args.sides) {
    const taps = sides[side].taps.filter((id) => !args.sections || args.sections.includes(id.slice(0, 3)))
    lines.push(`- ${side === 'uikit' ? 'UIKit' : 'SwiftUI'}: ${taps.join(', ') || 'none in these sections'}`)
  }
  lines.push('')
  writeFileSync(join(out, 'summary.md'), lines.join('\n'))
}

/** Deletes the run's recordings that the list of issues does not name. */
async function clean(args) {
  if (!args.out) fail('--clean needs --out, the folder of the run.')
  const list = readFileSync(args.clean, 'utf8')
  const { entries } = JSON.parse(readFileSync(join(args.out, 'manifest.json'), 'utf8'))
  let deleted = 0
  for (const id of new Set(entries.map((entry) => entry.recordingId).filter(Boolean))) {
    if (list.includes(id)) continue
    const response = await fetch(`${args.collector}/api/recordings/${id}`, { method: 'DELETE' })
    if (response.ok) deleted++
  }
  console.log(`Deleted ${deleted} recordings. The list names the others, which are kept.`)
}

async function main() {
  const args = parseArgs(process.argv.slice(2))
  if (args.clean) return clean(args)
  const captures = plan(args)
  if (args.list) {
    for (const capture of captures) console.log(`${capture.condition}\t${capture.side}\t${capture.kind}\t${capture.id}\t-startRoute ${capture.route}`)
    console.log(`${captures.length} captures.`)
    return
  }
  if (!captures.length) fail('Nothing to capture: check --sections and --rows.')
  await getJSON(`${args.collector}/api/recordings`).catch(() => fail(`The collector does not answer at ${args.collector}. Start it with: pnpm --filter collector-service dev`))
  for (const device of args.devices) {
    try {
      simctl('get_app_container', device, BUNDLE_ID)
    } catch {
      fail(`${BUNDLE_ID} is not installed on the simulator ${device}, or the simulator is not booted.`)
    }
  }

  const out = args.out ?? mkdtempSync(join(tmpdir(), 'rrmobile-ios-audit-'))
  mkdirSync(out, { recursive: true })
  const manifestFile = join(out, 'manifest.json')
  const manifest = existsSync(manifestFile) ? JSON.parse(readFileSync(manifestFile, 'utf8')) : { entries: [] }
  const key = (entry) => `${entry.condition}/${entry.side}/${entry.id}`
  const done = new Map(manifest.entries.map((entry) => [key(entry), entry]))
  console.log(`Capturing ${captures.length} into ${out}, on ${args.devices.length} simulator${args.devices.length === 1 ? '' : 's'}`)

  const chrome = await Chrome.launch(args.chrome)
  const stop = async () => {
    await chrome.close()
    process.exit(130)
  }
  process.on('SIGINT', stop)
  process.on('SIGTERM', stop)

  const pending = captures.filter((capture) => args.again || !done.get(key(capture))?.files?.pair)
  let taken = 0
  let recorded = captures.length - pending.length
  const record = (entry, began) => {
    done.set(key(entry), entry)
    manifest.entries = [...done.values()]
    writeFileSync(manifestFile, JSON.stringify(manifest, null, 2))
    recorded++
    const result = entry.score === null ? (entry.error ?? entry.refused ?? entry.problem ?? 'no recording') : `${entry.score}%`
    const seconds = ((Date.now() - began) / 1000).toFixed(0)
    console.log(`[${recorded}/${captures.length}] ${entry.condition} ${entry.side} ${entry.id} on ${entry.device.slice(0, 8)}: ${result} (${seconds} s)`)
  }

  // The replay of one capture is taken while the app opens on the next.
  const finish = async (entry, recording, base) => {
    try {
      const shot = await replayShot(chrome, args, recording, pngWidth(`${base}.phone.png`), `${base}.replay.png`)
      entry.refused = shot.refused
      entry.warnings = shot.warnings
      if (shot.status) entry.problem = shot.status
      if (shot.file) {
        entry.files.replay = relative(out, shot.file)
        const viewport = screenSize(recording)
        entry.score = await comparison(chrome, entry, `${base}.phone.png`, shot.file, viewport, `${base}.pair.png`)
        entry.files.pair = relative(out, `${base}.pair.png`)
      }
    } catch (error) {
      entry.error = error instanceof Error ? error.message : String(error)
    }
    return entry
  }

  // Each simulator takes the next capture. The replay of its capture is taken while it opens the next.
  const worker = async (device) => {
    let previous = Promise.resolve()
    while (taken < pending.length) {
      const capture = pending[taken++]
      const began = Date.now()
      const folder = join(out, capture.condition, capture.side)
      mkdirSync(folder, { recursive: true })
      const base = join(folder, capture.id)
      const entry = { ...capture, device, recordingId: null, settled: false, score: null, files: {} }
      let finishing = Promise.resolve(entry)
      try {
        const { recording, settled } = await openApp(args, device, capture)
        entry.settled = settled
        if (recording) {
          entry.recordingId = recording.id
          entry.screens = recording.screens
          entry.events = recording.eventCount
          simctl('io', device, 'screenshot', '--type=png', `${base}.phone.png`)
          entry.files.phone = relative(out, `${base}.phone.png`)
          finishing = finish(entry, recording, base)
        }
      } catch (error) {
        entry.error = error instanceof Error ? error.message : String(error)
      }
      previous = Promise.all([previous, finishing]).then(([, finished]) => record(finished, began))
    }
    await previous
  }

  try {
    await Promise.all(args.devices.map(worker))
  } finally {
    await chrome.close()
  }
  writeSummary(out, manifest.entries, args)
  console.log(`Done. ${join(out, 'summary.md')}`)
}

await main()
