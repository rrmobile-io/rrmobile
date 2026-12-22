#!/usr/bin/env node
// Captures the React Native example app's catalog row by row, beside the replay of its recording.
//
// For every row of every section, and every screen a row opens, it opens the app on it with a link
// such as rrmobiledemo://catalog/TXT/TXT-04, waits until the recording settles, and takes a
// screenshot of the phone. Then it draws the recording's last frame in a headless Chrome, with the
// rrweb player the collector service replays recordings with, and takes a screenshot of it at the
// same size. It puts the two side by side with the places that differ marked, and lists every
// capture in `manifest-<platform>.json` and `summary-<platform>.md`.
//
// Each device runs one condition, light, dark or right-to-left, which the script sets on it at the
// start and takes off at the end. Every device of a run is of one platform.
//
// Needs Node 22 or newer (for its WebSocket), adb for Android or Xcode's simctl for iOS, Google
// Chrome, the collector service running, its packages installed (`pnpm install`), Metro running
// for the app, and the app's debug build installed on every device. Nothing else.
//
// Usage, from the repo root:
//   node .agents/skills/react-native-catalog-audit/scripts/capture.mjs --platform android \
//     --devices emulator-5554=light,emulator-5556=dark,emulator-5558=rtl [options]
//
// Options:
//   --platform android|ios  the platform of the devices
//   --devices <id>=<condition>,...   the emulators (adb serials) or simulators (UDIDs), each with
//                           its condition: light, dark or rtl. Every device takes every capture
//   --sections TXT,INP      which catalog sections (default all)
//   --rows TXT-12,INP-01    only these rows and the screens they open
//   --no-screens            leave out the screens that rows open
//   --out <dir>             where the captures go (default a new folder in the system's temp folder)
//   --again                 capture again what the folder holds already
//   --collector <url>       the collector service (default http://localhost:4100)
//   --chrome <path>         Chrome or Chromium (default Google Chrome in /Applications, or $CHROME_PATH)
//   --list                  print what would be captured and stop
//   --reset                 take the conditions off the devices, and stop
//   --clean <list.md>       delete from the collector the recordings of the run in --out that the
//                           list does not name, and stop

import { execFileSync, spawn } from 'node:child_process'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, relative, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '../../../..')
const SECTIONS = join(ROOT, 'apps/react-native/src/catalog/sections')
/** The app's id on both platforms, its link scheme, and the key it records with. */
const APP_ID = 'io.rrmobile.demo.reactnative'
const SCHEME = 'rrmobiledemo'
const API_KEY = 'public_key_react_native'
/** The rrweb player the collector service replays recordings with. */
const PLAYER = join(ROOT, 'apps/collector-service/node_modules/rrweb-player/dist')
const CONDITIONS = ['light', 'dark', 'rtl']
/** React Native keeps the forced direction here, and reads it as the app starts. */
const RTL_KEY = 'RCTI18nUtil_forceRTL'
const ANDROID_RTL_PREFS = 'shared_prefs/com.facebook.react.modules.i18nmanager.I18nUtil.xml'
/** How long a screen may keep changing before it is captured as it is, in milliseconds. */
const SETTLE_LIMIT = 12_000
/** The top of the screen the status bar covers, in points. The replay has no status bar. */
const STATUS_BAR = { android: 40, ios: 62 }
/** The side of a square the comparison averages, in points. */
const BLOCK = 8
/** How far apart two averaged squares may be, as a distance between colors, before they differ. */
const THRESHOLD = 28

// MARK: Arguments

function parseArgs(argv) {
  const args = { screens: true }
  for (let i = 0; i < argv.length; i++) {
    const key = argv[i]
    const value = () => {
      const next = argv[++i]
      if (next === undefined) fail(`${key} needs a value.`)
      return next
    }
    const list = () => value().split(',').map((part) => part.trim()).filter(Boolean)
    if (key === '--platform') args.platform = value()
    else if (key === '--devices') args.devices = list().map((part) => {
      const [id, condition] = part.split('=')
      return { id, condition }
    })
    else if (key === '--sections') args.sections = list().map((code) => code.toUpperCase())
    else if (key === '--rows') args.rows = list().map((row) => row.toUpperCase())
    else if (key === '--no-screens') args.screens = false
    else if (key === '--out') args.out = resolve(value())
    else if (key === '--again') args.again = true
    else if (key === '--collector') args.collector = value().replace(/\/+$/, '')
    else if (key === '--chrome') args.chrome = value()
    else if (key === '--list') args.list = true
    else if (key === '--reset') args.reset = true
    else if (key === '--clean') args.clean = resolve(value())
    else if (key === '--help' || key === '-h') {
      console.log(readFileSync(fileURLToPath(import.meta.url), 'utf8').split('\n').filter((line) => line.startsWith('//')).map((line) => line.slice(3)).join('\n'))
      process.exit(0)
    } else fail(`Unknown option ${key}. --help lists them.`)
  }
  if (!args.clean) {
    if (args.platform !== 'android' && args.platform !== 'ios') fail('--platform takes android or ios.')
    if (!args.devices?.length && !args.list) fail('--devices names the devices and their conditions, such as emulator-5554=light.')
    for (const device of args.devices ?? []) {
      if (!device.id || !CONDITIONS.includes(device.condition)) fail(`--devices takes <device>=light, dark or rtl, not ${device.id}=${device.condition}.`)
    }
  }
  args.devices ??= []
  args.collector ??= 'http://localhost:4100'
  args.chrome ??= process.env.CHROME_PATH ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  return args
}

function fail(message) {
  console.error(`capture: ${message}`)
  process.exit(1)
}

// MARK: The catalog, from the app's source

function sourceFiles(dir) {
  return readdirSync(dir, { withFileTypes: true }).flatMap((entry) =>
    entry.isDirectory() ? sourceFiles(join(dir, entry.name)) : /\.tsx?$/.test(entry.name) ? [join(dir, entry.name)] : [],
  )
}

function matches(files, pattern) {
  const found = new Set()
  for (const file of files) for (const match of readFileSync(file, 'utf8').matchAll(pattern)) found.add(match[1])
  return found
}

const byId = (a, b) => a.localeCompare(b, 'en', { numeric: true })

/** The rows, and the screens rows open: the keys of the sections' `demos`. */
function catalog() {
  const files = sourceFiles(SECTIONS)
  return {
    rows: [...matches(files, /<Element\s+id="([A-Z]{3}-[A-Z]*\d+)"/g)].sort(byId),
    screens: [...matches(files, /^\s+'([A-Z]{3}-[A-Z]*\d+-[A-Za-z0-9-]+)':/gm)].sort(byId),
  }
}

/** Every capture the arguments ask for, in the order they are taken, for one device's condition. */
function plan(args, condition) {
  const { rows, screens } = catalog()
  const wanted = (id) =>
    (!args.sections || args.sections.includes(id.slice(0, 3))) &&
    (!args.rows || args.rows.some((row) => id === row || id.startsWith(`${row}-`)))
  const ids = [...rows.map((id) => ({ id, kind: 'row' })), ...(args.screens ? screens.map((id) => ({ id, kind: 'screen' })) : [])]
  ids.sort((a, b) => byId(a.id, b.id))
  return ids
    .filter(({ id }) => wanted(id))
    .map(({ id, kind }) => ({
      condition,
      platform: args.platform,
      section: id.slice(0, 3),
      id,
      kind,
      route: kind === 'row' ? `catalog/${id.slice(0, 3)}/${id}` : `demo/${id}`,
    }))
}

// MARK: The devices

function run(command, ...args) {
  return execFileSync(command, args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] })
}
const simctl = (...args) => run('xcrun', 'simctl', ...args)
const adb = (serial, ...args) => run(process.env.ADB ?? 'adb', '-s', serial, ...args)

function checkInstalled(platform, device) {
  try {
    if (platform === 'android') {
      if (!adb(device.id, 'shell', 'pm', 'path', APP_ID).includes('package:')) throw new Error()
    } else simctl('get_app_container', device.id, APP_ID)
  } catch {
    fail(`${APP_ID} is not installed on ${device.id}, or the device is not running.`)
  }
}

function stopIOS(device) {
  try {
    simctl('terminate', device.id, APP_ID)
  } catch {
    // It was not running.
  }
}

/** Sets a device's condition: the system's dark mode, and React Native's forced direction. */
function setCondition(platform, device, condition) {
  const dark = condition === 'dark'
  const rtl = condition === 'rtl'
  if (platform === 'android') {
    adb(device.id, 'shell', 'cmd', 'uimode', 'night', dark ? 'yes' : 'no')
    adb(device.id, 'shell', 'am', 'force-stop', APP_ID)
    // The file is written as the app's own, through run-as, which a debug build allows.
    const prefs = `<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n<boolean name="RCTI18nUtil_allowRTL" value="true" />\n<boolean name="${RTL_KEY}" value="${rtl}" />\n</map>\n`
    execFileSync(process.env.ADB ?? 'adb', ['-s', device.id, 'shell', `run-as ${APP_ID} sh -c 'mkdir -p shared_prefs && cat > ${ANDROID_RTL_PREFS}'`], { input: prefs })
  } else {
    simctl('ui', device.id, 'appearance', dark ? 'dark' : 'light')
    stopIOS(device)
    const container = simctl('get_app_container', device.id, APP_ID, 'data').trim()
    simctl('spawn', device.id, 'defaults', 'write', join(container, 'Library/Preferences', APP_ID), RTL_KEY, '-bool', rtl ? 'YES' : 'NO')
  }
}

/** Opens the app afresh on a route. */
function launch(platform, device, route) {
  const url = `${SCHEME}://${route}`
  if (platform === 'android') {
    adb(device.id, 'shell', 'am', 'start', '-W', '-S', '-a', 'android.intent.action.VIEW', '-d', url, APP_ID)
  } else {
    stopIOS(device)
    simctl('openurl', device.id, url)
  }
}

function screenshot(platform, device, file) {
  if (platform === 'android') {
    writeFileSync(file, execFileSync(process.env.ADB ?? 'adb', ['-s', device.id, 'exec-out', 'screencap', '-p'], { maxBuffer: 64 * 1024 * 1024 }))
  } else simctl('io', device.id, 'screenshot', '--type=png', file)
}

// MARK: The collector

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
 * The app opens on one device at a time, and the next waits until that launch's recording has
 * begun. A new recording then belongs to the launch that waits for it, whichever device it is on.
 */
let opening = Promise.resolve()
function oneAtATime(task) {
  const result = opening.then(task)
  opening = result.catch(() => {})
  return result
}

/** The recordings that a capture has taken. */
const claimed = new Set()

/**
 * How far a device's clock is ahead of this computer's, in milliseconds. An emulator's clock can be
 * seconds off, and a recording's first event is stamped by the device. A simulator uses this clock.
 */
const clockOffsets = new Map()
function clockOffset(platform, device) {
  if (platform !== 'android') return 0
  if (!clockOffsets.has(device.id)) {
    const before = Date.now()
    const seconds = Number(adb(device.id, 'shell', 'date', '+%s').trim())
    clockOffsets.set(device.id, Number.isFinite(seconds) ? seconds * 1000 + 500 - (before + Date.now()) / 2 : 0)
  }
  return clockOffsets.get(device.id)
}

/** Opens the app on a route on a device, and waits for its recording to settle. */
/** Whether the recording has reached the screen of the capture: catalog/TXT for a row, catalog/TXT/TXT-04-… for a screen. */
function reached(recording, capture) {
  const screen = capture.kind === 'screen' ? `catalog/${capture.section}/${capture.id}` : `catalog/${capture.section}`
  return recording.screens?.some((name) => name.startsWith(screen)) ?? false
}

async function openApp(args, device, capture) {
  let started = Date.now()
  const offset = clockOffset(args.platform, device)
  let recording = await oneAtATime(async () => {
    started = Date.now()
    launch(args.platform, device, capture.route)
    while (Date.now() - started < SETTLE_LIMIT) {
      await sleep(250)
      const all = await getJSON(`${args.collector}/api/recordings`)
      // A device that was slow to start can send its recording after its own wait ended: its first
      // event is then older than this launch, by the device's clock, and the recording is not this
      // capture's. The clock is read to the second, hence the margin.
      const found = all.find(
        (one) =>
          !claimed.has(one.id) &&
          one.createdAt >= started - 500 &&
          (one.firstEventAt === undefined || one.firstEventAt >= started + offset - 3000) &&
          one.apiKey === API_KEY &&
          one.rrmobile?.platform === args.platform,
      )
      if (found) {
        claimed.add(found.id)
        return found
      }
    }
    return null
  })
  if (!recording) return { recording: null, settled: false }
  // Settled: the recording has reached the screen the link opens, and no new event came for 1.5
  // seconds, at least 3 seconds after the app opened. A long screen's snapshot can reach the
  // collector seconds after the app shows it, and the quiet before it would end the wait too soon.
  let count = -1
  let still = Date.now()
  while (Date.now() - started < SETTLE_LIMIT) {
    await sleep(300)
    recording = await getJSON(`${args.collector}/api/recordings/${recording.id}`)
    if (recording.eventCount !== count) {
      count = recording.eventCount
      still = Date.now()
    } else if (reached(recording, capture) && Date.now() - still >= 1500 && Date.now() - started >= 3000) {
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
  return width > 0 && height > 0 ? { width, height } : { width: 411, height: 914 }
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

  async page(width, height, scale = 1) {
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
    // Android's screens are a fraction of a point wide, such as 411.4: Chrome takes whole pixels.
    await page.send('Emulation.setDeviceMetricsOverride', { width: Math.ceil(width), height: Math.ceil(height), deviceScaleFactor: scale, mobile: false })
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
  // Drawn at one pixel a point: headless Chrome draws the player's frame at that scale whatever it
  // is asked for, and the comparison shrinks both pictures to points anyway.
  const page = await chrome.page(viewport.width + 40, viewport.height + 40)
  try {
    await page.evaluate(readFileSync(join(PLAYER, 'rrweb-player.umd.cjs'), 'utf8'))
    const style = `${readFileSync(join(PLAYER, 'style.css'), 'utf8')}
      body { margin: 0 }
      .rr-player { box-shadow: none !important; border-radius: 0 !important }
      .replayer-mouse, .replayer-mouse-tail { display: none !important }
      /* The player centers its frame with a transform. An Android screen is a fraction of a point
         wide, such as 411.4, so the frame would land a fraction of a pixel off, and Chrome would
         draw every edge soft: a box that another one covers exactly would show at its edges. */
      .replayer-wrapper { left: 0 !important; top: 0 !important; transform: none !important }`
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
      clip: { ...state.rect, scale: 1 },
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
      const block = ${BLOCK}, top = ${STATUS_BAR[capture.platform]}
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
      context.fillText(${JSON.stringify(`${capture.id} · ${capture.platform} · ${capture.condition}`)} + ' · ' + (score * 100).toFixed(1) + '% differs', 4, 19)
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

function writeSummary(out, platform, entries) {
  const lines = ['# Catalog captures', '', `${entries.length} captures. The percentage is the share of the screen below the status bar that differs; it orders the review and proves nothing by itself.`, '']
  const groups = new Map()
  for (const entry of entries) {
    const key = `${entry.platform} · ${entry.condition}`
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
        entry.files.replay && entry.problem,
      ].filter(Boolean)
      const score = entry.score === null || entry.score === undefined ? '–' : `${entry.score}%`
      const pair = entry.files.pair ? `[pair](${entry.files.pair})` : '–'
      lines.push(`| ${entry.id}${entry.kind === 'screen' ? ' (screen)' : ''} | ${score} | ${flags.join(', ') || '–'} | ${pair} | ${entry.recordingId ?? '–'} |`)
    }
    lines.push('')
  }
  lines.push('## Not opened by the script', '', 'Sheets, alerts, menus, pickers and other overlays that open only with a tap, and every state a row reaches only by a tap or a gesture.', '')
  writeFileSync(join(out, `summary-${platform}.md`), lines.join('\n'))
}

/** Deletes the run's recordings that the list of issues does not name. */
async function clean(args) {
  if (!args.out) fail('--clean needs --out, the folder of the run.')
  const list = readFileSync(args.clean, 'utf8')
  const entries = ['android', 'ios']
    .map((platform) => join(args.out, `manifest-${platform}.json`))
    .filter((file) => existsSync(file))
    .flatMap((file) => JSON.parse(readFileSync(file, 'utf8')).entries)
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
  if (args.list) {
    const captures = plan(args, args.devices[0]?.condition ?? 'light')
    for (const capture of captures) console.log(`${capture.kind}\t${capture.id}\t${SCHEME}://${capture.route}`)
    console.log(`${captures.length} captures on each device.`)
    return
  }
  for (const device of args.devices) checkInstalled(args.platform, device)
  if (args.reset) {
    for (const device of args.devices) setCondition(args.platform, device, 'light')
    console.log('The devices are back in light, left to right.')
    return
  }
  await getJSON(`${args.collector}/api/recordings`).catch(() => fail(`The collector does not answer at ${args.collector}. Start it with: pnpm --filter collector-service dev`))
  const all = args.devices.flatMap((device) => plan(args, device.condition).map((capture) => ({ ...capture, device })))
  if (!all.length) fail('Nothing to capture: check --sections and --rows.')

  const out = args.out ?? mkdtempSync(join(tmpdir(), 'rrmobile-react-native-audit-'))
  mkdirSync(out, { recursive: true })
  // One manifest a platform, so that an Android run and an iOS run can share the folder at once.
  const manifestFile = join(out, `manifest-${args.platform}.json`)
  const manifest = existsSync(manifestFile) ? JSON.parse(readFileSync(manifestFile, 'utf8')) : { entries: [] }
  const key = (entry) => `${entry.platform}/${entry.condition}/${entry.id}`
  const done = new Map(manifest.entries.map((entry) => [key(entry), entry]))
  console.log(`Capturing ${all.length} into ${out}, on ${args.devices.length} device${args.devices.length === 1 ? '' : 's'}`)

  for (const device of args.devices) setCondition(args.platform, device, device.condition)
  const chrome = await Chrome.launch(args.chrome)
  const stop = async () => {
    await chrome.close()
    process.exit(130)
  }
  process.on('SIGINT', stop)
  process.on('SIGTERM', stop)

  let recorded = all.filter((capture) => !args.again && done.get(key(capture))?.files?.pair).length
  const record = (entry, began) => {
    done.set(key(entry), entry)
    manifest.entries = [...done.values()]
    writeFileSync(manifestFile, JSON.stringify(manifest, null, 2))
    recorded++
    const result = entry.score === null ? (entry.error ?? entry.refused ?? entry.problem ?? 'no recording') : `${entry.score}%`
    const seconds = ((Date.now() - began) / 1000).toFixed(0)
    console.log(`[${recorded}/${all.length}] ${entry.platform} ${entry.condition} ${entry.id} on ${entry.device}: ${result} (${seconds} s)`)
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

  // Each device takes every capture in its own condition.
  const worker = async (device) => {
    let previous = Promise.resolve()
    for (const capture of all.filter((one) => one.device === device)) {
      if (!args.again && done.get(key(capture))?.files?.pair) continue
      const began = Date.now()
      const folder = join(out, capture.platform, capture.condition)
      mkdirSync(folder, { recursive: true })
      const base = join(folder, capture.id)
      const entry = { ...capture, device: device.id, recordingId: null, settled: false, score: null, files: {} }
      let finishing = Promise.resolve(entry)
      try {
        const { recording, settled } = await openApp(args, device, capture)
        entry.settled = settled
        if (recording) {
          entry.recordingId = recording.id
          entry.screens = recording.screens
          // The screen the link opens: catalog/TXT for a row, catalog/TXT/TXT-04-… for a screen.
          if (!reached(recording, capture)) entry.problem = 'the link did not open its screen'
          entry.events = recording.eventCount
          screenshot(args.platform, device, `${base}.phone.png`)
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
    for (const device of args.devices) {
      try {
        setCondition(args.platform, device, 'light')
      } catch {
        // The device went away; --reset takes the condition off later.
      }
    }
  }
  writeSummary(out, args.platform, manifest.entries)
  console.log(`Done. ${join(out, `summary-${args.platform}.md`)}`)
}

await main()
