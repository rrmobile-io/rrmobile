// Tests of the package's script for the web, assets/rrmobile_flutter.js, against the converter
// and a stand-in for rrweb that calls a record plugin the way rrweb 2 does
// (specs/feature-specs/016-flutter-on-the-web.md). Run from the repo root:
//   node --test sdks/flutter/rrmobile_record/test/script/
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { test } from 'node:test'

import * as converter from '../../../../convert/src/index.ts'
import { BUILT, build } from '../../script/build.mjs'

const source = readFileSync(BUILT, 'utf8')
const NAME = 'rrmobile/flutter@1'
const OWN_IDS = 2 ** 41

test('the script is what its parts make it: run script/build.mjs after a change to one', () => {
  assert.ok(source === build())
})

/** Loads a copy of the script of its own, with timers the test runs by hand. */
function load(extra = {}) {
  const timers = []
  const page = { setTimeout: (run) => timers.push(run), ...extra }
  new Function('globalThis', source)(page)
  const flush = () => {
    while (timers.length) timers.shift()()
  }
  return { rrmobileFlutter: page.rrmobileFlutter, flush, page }
}

const element = (id, tagName, attributes = {}, childNodes = []) => ({ type: 2, id, tagName, attributes, childNodes })
const blocked = { class: 'rr-block', rr_width: '10px', rr_height: '10px' }

/** A page as rrweb records it: the view's real frame, and Flutter's view with two HTML views in its scene. */
function pageTree({ own = blocked, slots = [0, 1] } = {}) {
  const clips = slots.map((slot, at) =>
    element(70 + at, 'flt-clip', {}, [
      element(80 + at, 'flt-platform-view-slot', {}, [element(90 + at, 'slot', { name: `flt-pv-slot-${slot}` })]),
    ]),
  )
  return {
    type: 0,
    id: 1,
    childNodes: [
      element(2, 'html', {}, [
        element(3, 'body', {}, [
          element(44, 'iframe', { 'data-rrmobile-view': 'v' }),
          element(45, 'flutter-view', {}, [
            element(46, 'flt-glass-pane', {}, [
              element(50, 'flt-scene-host', {}, [
                element(51, 'flt-scene', {}, [
                  element(60, 'flt-canvas-container', blocked),
                  ...clips,
                  element(61, 'flt-canvas-container', blocked),
                ]),
              ]),
            ]),
            element(47, 'flt-text-editing-host', own),
            element(48, 'flt-semantics-host', blocked),
          ]),
        ]),
      ]),
    ],
  }
}

/** Calls a record plugin as rrweb's `record` does: every event passes `eventProcessor` before `emit`. */
function rrweb(plugin) {
  const out = []
  let clock = 1000
  const emit = (event) => out.push(plugin.eventProcessor({ ...event, timestamp: ++clock }))
  // rrweb makes a callback for each document it observes.
  const callback = () => (payload) => emit({ type: 6, data: { plugin: plugin.name, payload } })
  const stops = []
  return {
    out,
    emit,
    snapshot: (tree = pageTree()) => {
      emit({ type: 4, data: { href: 'http://localhost/', width: 800, height: 600 } })
      emit({ type: 2, data: { node: tree, initialOffset: { left: 0, top: 0 } } })
    },
    // rrweb takes its first full snapshot, and then observes the page.
    start(tree) {
      this.snapshot(tree)
      stops.push(plugin.observer(callback(), {}, {}))
    },
    observeFrame: () => stops.push(plugin.observer(callback(), {}, {})),
    stop: () => stops.splice(0).forEach((stop) => stop()),
  }
}

function setUp({ tree, extra } = {}) {
  const { rrmobileFlutter, flush, page } = load(extra)
  const plugin = rrmobileFlutter()
  const guest = rrmobileFlutter.guest
  const calls = []
  guest.useConverter(converter)
  guest.connect({
    started: () => calls.push(['started']),
    stopped: () => calls.push(['stopped']),
    wanted: (key, layers) => calls.push(['wanted', key, layers === null ? null : JSON.parse(layers)]),
    unblocked: (tags) => calls.push(['unblocked', JSON.parse(tags)]),
    failed: (message) => calls.push(['failed', message]),
  })
  guest.addView('v', null)
  const recording = rrweb(plugin)
  recording.start(tree)
  flush()
  return { rrmobileFlutter, plugin, guest, calls, recording, flush, page }
}

const meta = { href: 'Home', width: 412, height: 700, rrmobile: { version: 1, platform: 'flutter', toolkit: 'flutter', sdk: '0.1.0' } }
const text = (id, value, y = 0) => ({ id, type: 'text', x: 0, y, width: 100, height: 20, text: value, style: { color: '#000000', fontSize: 14 } })
const screen = (children) => JSON.stringify({ meta, node: { id: 1, type: 'root', x: 0, y: 0, width: 412, height: 700, children } })

const ids = (node, into = []) => {
  into.push(node.id)
  for (const child of node.childNodes || []) ids(child, into)
  return into
}
const attaches = (out, parent) => out.filter((e) => e.type === 3 && e.data.isAttachIframe && e.data.adds[0].parentId === parent)
const texts = (node, into = []) => {
  if (node.type === 3 && !node.isStyle) into.push(node.textContent)
  for (const child of node.childNodes || []) texts(child, into)
  return into
}

test('the plugin has rrweb\'s shape, and returns an event of rrweb\'s as it is', () => {
  const { rrmobileFlutter } = load()
  const plugin = rrmobileFlutter()
  assert.equal(plugin.name, NAME)
  assert.equal(typeof plugin.observer, 'function')
  const event = { type: 3, data: { source: 1, positions: [] }, timestamp: 5 }
  assert.equal(plugin.eventProcessor(event), event)
  assert.match(rrmobileFlutter.blockSelector, /flt-text-editing-host/)
})

test('a whole hand-over enters as the document of the view\'s frame, with no event of the plugin\'s name', () => {
  const { guest, calls, recording } = setUp()
  assert.deepEqual(calls, [['started'], ['wanted', 'v', null]])
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), true)
  const [attach] = attaches(recording.out, 44)
  assert.ok(attach, 'the frame got a document')
  assert.equal(attach.data.source, 0)
  assert.deepEqual(texts(attach.data.adds[0].node), ['Hello'])
  assert.ok(ids(attach.data.adds[0].node).every((id) => id > OWN_IDS), 'node IDs are far from rrweb\'s own')
  assert.ok(recording.out.every((e) => !(e.type === 6 && e.data.plugin === NAME)))
  const stamps = recording.out.map((e) => e.timestamp)
  assert.deepEqual(stamps, [...stamps].sort((a, b) => a - b), 'rrweb\'s timestamps, in order')
  assert.ok(!recording.out.some((e) => e.type === 4 && e.data.href === 'Home'), 'the converter\'s meta event is dropped')
})

test('each whole hand-over uses node IDs the recording has not used before', () => {
  const { guest, recording } = setUp()
  guest.tree('v', 0, screen([text(2, 'One')]), null)
  guest.tree('v', 0, screen([text(2, 'One')]), null)
  const [first, second] = attaches(recording.out, 44).map((e) => new Set(ids(e.data.adds[0].node)))
  assert.ok(first.size > 3)
  assert.ok([...second].every((id) => !first.has(id)))
})

test('a change enters as the converter\'s mutation with the layer\'s node IDs', () => {
  const { guest, recording } = setUp()
  guest.tree('v', 0, screen([text(2, 'Old')]), null)
  const [attach] = attaches(recording.out, 44)
  const had = new Set(ids(attach.data.adds[0].node))
  const before = recording.out.length
  guest.change('v', 0, JSON.stringify({ source: 0, removes: [], adds: [], texts: [{ id: 2, value: 'New' }], attributes: [] }))
  const added = recording.out.slice(before)
  assert.equal(added.length, 1)
  assert.equal(added[0].type, 3)
  assert.equal(added[0].data.source, 0)
  const touched = [...added[0].data.texts.map((t) => t.id), ...added[0].data.adds.map((a) => a.parentId), ...added[0].data.removes.map((r) => r.parentId)]
  assert.ok(touched.length > 0)
  assert.ok(touched.every((id) => had.has(id)), 'the change names nodes of the hand-over')
  assert.match(JSON.stringify(added[0]), /New/)
})

test('a scroll position follows a whole hand-over as a scroll event, and a scroll keeps the layer\'s IDs', () => {
  const { guest, recording } = setUp()
  const list = { id: 5, type: 'view', x: 0, y: 0, width: 412, height: 600, scrollX: 0, scrollY: 120, contentWidth: 412, contentHeight: 2000, children: [text(6, 'Row')] }
  guest.tree('v', 0, screen([list]), null)
  const [attach] = attaches(recording.out, 44)
  const had = new Set(ids(attach.data.adds[0].node))
  const scrolls = recording.out.filter((e) => e.type === 3 && e.data.source === 3)
  assert.equal(scrolls.length, 1)
  assert.equal(scrolls[0].data.y, 120)
  assert.ok(had.has(scrolls[0].data.id))
  assert.ok(recording.out.indexOf(scrolls[0]) > recording.out.indexOf(attach))
  guest.change('v', 0, JSON.stringify({ source: 3, id: 5, x: 0, y: 300 }))
  const last = recording.out.at(-1)
  assert.deepEqual([last.data.source, last.data.id, last.data.y], [3, scrolls[0].data.id, 300])
})

test('a layer above 0 gets a frame of the recording only, after the element of the HTML view it is over', () => {
  const { guest, recording } = setUp()
  guest.tree('v', 0, screen([text(2, 'Under')]), null)
  const before = recording.out.length
  assert.equal(guest.hasPlace('flt-pv-slot-0'), true)
  assert.equal(guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-0'), true)
  const [frame, attach] = recording.out.slice(before)
  const add = frame.data.adds[0]
  assert.deepEqual([add.parentId, add.previousId, add.node.tagName], [51, 70, 'iframe'])
  assert.ok(add.node.id >= OWN_IDS)
  assert.match(add.node.attributes.style, /width:412px;height:700px/)
  assert.equal(attach.data.isAttachIframe, true)
  assert.equal(attach.data.adds[0].parentId, add.node.id)
  assert.deepEqual(texts(attach.data.adds[0].node), ['Over'])
  assert.match(JSON.stringify(attach), /html, body \{ background: transparent !important; \}/)
  assert.doesNotMatch(JSON.stringify(attaches(recording.out, 44)[0]), /html, body \{ background: transparent/)
  guest.removeLayer('v', 1)
  assert.deepEqual(recording.out.at(-1).data.removes, [{ parentId: 51, id: add.node.id }])
})

test('a layer whose HTML view the plugin cannot find has no place', () => {
  const { guest, recording } = setUp()
  const before = recording.out.length
  assert.equal(guest.hasPlace('flt-pv-slot-9'), false)
  assert.equal(guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-9'), false)
  assert.equal(recording.out.length, before)
})

test('a layer handed over before Flutter made the element of its HTML view is asked for when rrweb records it', () => {
  const { guest, calls, recording, flush } = setUp({ tree: pageTree({ slots: [] }) })
  guest.tree('v', 0, screen([text(2, 'Under')]), null)
  assert.equal(guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-4'), false)
  calls.length = 0
  recording.emit({
    type: 3,
    data: {
      source: 0, texts: [], attributes: [], removes: [],
      adds: [{ parentId: 51, nextId: 61, node: element(170, 'flt-clip', {}, [element(180, 'flt-platform-view-slot', {}, [element(190, 'slot', { name: 'flt-pv-slot-4' })])]) }],
    },
  })
  flush()
  assert.deepEqual(calls, [['wanted', 'v', [1]]])
  assert.equal(guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-4'), true)
  assert.equal(recording.out.find((e) => e.data.adds?.[0]?.node.tagName === 'iframe').data.adds[0].previousId, 170)
})

test('after a full snapshot of rrweb\'s the guest is asked for every layer, and the frames are added again', () => {
  const { guest, calls, recording, flush } = setUp()
  guest.tree('v', 0, screen([text(2, 'Under')]), null)
  guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-1')
  calls.length = 0
  recording.snapshot()
  flush()
  assert.deepEqual(calls, [['wanted', 'v', [0, 1]]])
  const before = recording.out.length
  guest.tree('v', 0, screen([text(2, 'Under')]), null)
  guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-1')
  const added = recording.out.slice(before)
  assert.equal(added.filter((e) => e.data.isAttachIframe).length, 2)
  assert.equal(added.filter((e) => e.data.adds[0]?.node.tagName === 'iframe').length, 1)
  assert.equal(added.find((e) => e.data.adds[0]?.node.tagName === 'iframe').data.adds[0].previousId, 71)
})

test('when rrweb records the real frame\'s own empty document, the guest is asked for layer 0 again', () => {
  const { guest, calls, recording, flush } = setUp()
  guest.tree('v', 0, screen([text(2, 'Hello')]), null)
  calls.length = 0
  recording.emit({ type: 3, data: { source: 0, removes: [], texts: [], attributes: [], isAttachIframe: true, adds: [{ parentId: 44, nextId: null, node: { type: 0, id: 200, childNodes: [] } }] } })
  flush()
  assert.deepEqual(calls, [['wanted', 'v', [0]]])
})

test('a hand-over before rrweb records waits, and is asked for when it does', () => {
  const { rrmobileFlutter, flush } = load()
  const guest = rrmobileFlutter.guest
  const calls = []
  guest.useConverter(converter)
  guest.connect({ wanted: (key, layers) => calls.push([key, layers && JSON.parse(layers)]) })
  guest.addView('v', null)
  assert.equal(guest.isRecording(), false)
  assert.equal(guest.tree('v', 0, screen([text(2, 'Early')]), null), false)
  const recording = rrweb(rrmobileFlutter())
  recording.start()
  flush()
  assert.equal(guest.isRecording(), true)
  assert.deepEqual(calls, [['v', [0]]])
})

test('Flutter\'s own element recorded unblocked: the guest is told, and nothing is added', () => {
  const { guest, calls, recording } = setUp({ tree: pageTree({ own: {} }) })
  assert.deepEqual(calls, [['started'], ['unblocked', ['flt-text-editing-host']]])
  const before = recording.out.length
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), false)
  assert.equal(recording.out.length, before)
})

test('rrweb observing a frame of the page does not start anew, and the last stop ends the recording', () => {
  const { guest, calls, recording } = setUp()
  guest.tree('v', 0, screen([text(2, 'Hello')]), null)
  calls.length = 0
  recording.observeFrame()
  const before = recording.out.length
  guest.change('v', 0, JSON.stringify({ source: 0, removes: [], adds: [], texts: [{ id: 2, value: 'Still here' }], attributes: [] }))
  assert.equal(recording.out.length, before + 1)
  recording.stop()
  assert.deepEqual(calls, [['stopped']])
  assert.equal(guest.isRecording(), false)
})

test('Flutter takes the element of an HTML view out and makes a new one: the layer\'s frame moves', () => {
  const { guest, calls, recording, flush } = setUp()
  guest.tree('v', 0, screen([text(2, 'Under')]), null)
  guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-0')
  const old = recording.out.find((e) => e.data.adds?.[0]?.node.tagName === 'iframe').data.adds[0].node.id
  calls.length = 0
  recording.emit({
    type: 3,
    data: {
      source: 0, texts: [], attributes: [], removes: [{ parentId: 51, id: 70 }],
      adds: [{ parentId: 51, nextId: 61, node: element(170, 'flt-clip', {}, [element(180, 'flt-platform-view-slot', {}, [element(190, 'slot', { name: 'flt-pv-slot-0' })])]) }],
    },
  })
  flush()
  assert.deepEqual(calls, [['wanted', 'v', [1]]])
  const before = recording.out.length
  guest.tree('v', 1, screen([text(3, 'Over')]), 'flt-pv-slot-0')
  const [gone, frame] = recording.out.slice(before)
  assert.deepEqual(gone.data.removes, [{ parentId: 51, id: old }])
  assert.equal(frame.data.adds[0].previousId, 170)
  assert.notEqual(frame.data.adds[0].node.id, old)
})

test('an event beside the screen: rrweb\'s own as it is, and the converter\'s for one in the wireframe format', () => {
  const { guest, recording } = setUp()
  guest.tree('v', 0, screen([text(2, 'Hello')]), null)
  guest.event('v', JSON.stringify({ type: 5, data: { tag: 'checkout', payload: { step: 2 } } }), false)
  assert.deepEqual(recording.out.at(-1).data, { tag: 'checkout', payload: { step: 2 } })
  assert.equal(recording.out.at(-1).type, 5)
  guest.event('v', JSON.stringify({ type: 6, data: { plugin: 'app/cart@1', payload: { items: 3 } } }), false)
  assert.deepEqual(recording.out.at(-1).data, { plugin: 'app/cart@1', payload: { items: 3 } })
})

test('start gives rrweb the plugin and the selector of Flutter\'s own elements, and emit gets each event', () => {
  let given = null
  const record = (options) => {
    given = options
    return () => {}
  }
  const { rrmobileFlutter } = load({ rrweb: { record } })
  const emitted = []
  rrmobileFlutter.guest.start({ maskAllInputs: true, blockSelector: '.mine' }, (json, isCheckout) => emitted.push([JSON.parse(json), isCheckout]))
  assert.equal(given.plugins[0], rrmobileFlutter())
  assert.equal(given.maskAllInputs, true)
  assert.equal(given.blockSelector, '.mine, ' + rrmobileFlutter.blockSelector)
  given.emit({ type: 4, data: {}, timestamp: 1 }, true)
  assert.deepEqual(emitted, [[{ type: 4, data: {}, timestamp: 1 }, true]])
})

test('an annotation is passed on, and no meta event or snapshot enters beside rrweb\'s own', () => {
  const { guest, recording } = setUp()
  // Before anything was handed over: an annotation needs no layer.
  guest.event('v', JSON.stringify({ type: 8, data: { type: 'timelineMarker', text: 'Paid' } }), true)
  assert.equal(recording.out.at(-1).type, 8)
  assert.deepEqual(recording.out.at(-1).data, { type: 'timelineMarker', text: 'Paid' })
  guest.tree('v', 0, screen([text(2, 'Hello')]), null)
  const before = recording.out.length
  // rrweb's player starts from the last meta event before the time it is sent to, and expects a
  // full snapshot of the page after it: a meta event of the guest's would leave a replay empty.
  guest.event('v', JSON.stringify({ type: 4, data: { href: 'Checkout', width: 412, height: 700 } }), true)
  guest.event('v', JSON.stringify({ type: 2, data: { node: { id: 1, type: 'root', width: 1, height: 1 } } }), true)
  assert.equal(recording.out.length, before)
})

test('a second copy of the script leaves the first in place', () => {
  const { rrmobileFlutter, page } = load()
  new Function('globalThis', source)(page)
  assert.equal(page.rrmobileFlutter, rrmobileFlutter)
  assert.equal(page.rrmobileFlutter(), rrmobileFlutter())
})

test('the view\'s frame goes under Flutter\'s own element, found by Flutter\'s ID of the view', () => {
  const made = []
  const view = {
    offsetLeft: 10, offsetTop: 20, offsetWidth: 300, offsetHeight: 400,
    parentNode: { insertBefore: (frame, before) => made.push([frame, before]) },
  }
  const asked = []
  const document = {
    querySelector: (selector) => {
      asked.push(selector)
      return selector.includes('flt-view-id') ? view : null
    },
    createElement: (tag) => ({ tag, attributes: {}, setAttribute(name, value) { this.attributes[name] = value } }),
  }
  view.ownerDocument = document
  const { rrmobileFlutter } = load({ document, getComputedStyle: () => ({ position: 'static' }) })
  rrmobileFlutter.guest.addView(3)
  assert.deepEqual(asked, ['flutter-view[flt-view-id="3"]'])
  const [frame, before] = made[0]
  assert.equal(before, view)
  assert.equal(frame.tag, 'iframe')
  assert.equal(frame.attributes['data-rrmobile-view'], '3')
  assert.equal(frame.attributes['aria-hidden'], 'true')
  assert.match(frame.attributes.style, /left:10px;top:20px;width:300px;height:400px;/)
  assert.match(frame.attributes.style, /pointer-events:none/)
})

test('a script named in the options is loaded with its integrity hash', () => {
  const added = []
  const document = {
    createElement: () => ({}),
    head: { appendChild: (script) => added.push(script) },
  }
  const { rrmobileFlutter } = load({ document })
  const results = []
  rrmobileFlutter.guest.loadScript('https://cdn.example.com/rrweb.js', 'sha384-abc', (ok) => results.push(ok))
  const script = added[0]
  assert.equal(script.src, 'https://cdn.example.com/rrweb.js')
  assert.equal(script.integrity, 'sha384-abc')
  assert.equal(script.crossOrigin, 'anonymous')
  script.onerror()
  script.onload()
  assert.deepEqual(results, [false, true])
})

test('where an HTML view stands, for a layer that waits for its place (rule 58)', () => {
  const page = { visibilityState: 'visible', content: null }
  const document = {
    get visibilityState() {
      return page.visibilityState
    },
    querySelector: (selector) => (selector === '[slot="flt-pv-slot-7"]' ? page.content : null),
  }
  const frames = []
  const { guest, recording, flush } = setUp({ extra: { document, requestAnimationFrame: (run) => frames.push(run) } })
  const draw = () => frames.splice(0).forEach((run) => run())
  // rrweb recorded its place.
  assert.equal(guest.place('flt-pv-slot-0'), 'known')
  // The browser has drawn no frame since the last look: Flutter drew nothing either.
  assert.equal(guest.place('flt-pv-slot-7'), 'hidden')
  assert.equal(guest.place('flt-pv-slot-7'), 'hidden')
  // It drew, and Flutter does not show the view.
  draw()
  assert.equal(guest.place('flt-pv-slot-7'), 'none')
  assert.equal(guest.place('flt-pv-slot-7'), 'hidden')
  // A page that is told it is hidden.
  draw()
  page.visibilityState = 'hidden'
  assert.equal(guest.place('flt-pv-slot-7'), 'hidden')
  page.visibilityState = 'visible'
  // Flutter shows it inside its scene, and rrweb has yet to record that.
  page.content = { assignedSlot: { closest: (selector) => (selector === 'flt-scene' ? {} : null) } }
  assert.equal(guest.place('flt-pv-slot-7'), 'coming')
  // Flutter shows it somewhere the plugin does not look.
  page.content = { assignedSlot: { closest: () => null } }
  assert.equal(guest.place('flt-pv-slot-7'), 'unknown')
  recording.stop()
  flush()
})

/** A page that started rrweb before Flutter: Flutter's elements come as changes, in one event. */
function flutterArrives(recording, own = {}) {
  const add = (parentId, node) => ({ parentId, nextId: null, node })
  recording.emit({
    type: 3,
    data: {
      source: 0, removes: [], texts: [], attributes: [],
      adds: [
        add(3, element(44, 'iframe', { 'data-rrmobile-view': 'v' })),
        add(3, element(45, 'flutter-view')),
        add(45, element(47, 'flt-text-editing-host', own)),
        add(45, element(48, 'flt-semantics-host', own)),
        add(45, element(46, 'flt-glass-pane')),
        add(46, element(50, 'flt-scene-host')),
        add(50, element(51, 'flt-scene')),
        add(51, element(60, 'flt-canvas-container', own)),
        // rrweb read the canvas with its container, before the SDK's mark reached the container.
        ...(own.rr_width ? [] : [add(60, element(62, 'canvas', { width: '10' }))]),
      ],
    },
  })
  // The SDK's marks, a moment later.
  recording.emit({
    type: 3,
    data: { source: 0, removes: [], texts: [], adds: [], attributes: [47, 48, 60].map((id) => ({ id, attributes: { class: 'rr-block' } })) },
  })
}
const emptyPage = () => ({ type: 0, id: 1, childNodes: [element(2, 'html', {}, [element(3, 'body')])] })

test('Flutter starts after rrweb: its elements come unmarked for a moment, and that is not held against the page', () => {
  const { guest, calls, recording, flush } = setUp({ tree: emptyPage() })
  flutterArrives(recording)
  flush()
  assert.deepEqual(calls.filter(([name]) => name === 'unblocked'), [])
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), true)
})

test('rrweb records a change inside one of Flutter\'s own elements later: it does not block them, and the guest is told (rule 62)', () => {
  const { guest, calls, recording, flush } = setUp({ tree: emptyPage() })
  flutterArrives(recording)
  flush()
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), true)
  // The user puts the cursor into a Flutter field: Flutter makes its input. A page whose rrweb
  // blocked the host would record nothing of it.
  recording.emit({
    type: 3,
    data: { source: 0, removes: [], texts: [], attributes: [], adds: [{ parentId: 47, nextId: null, node: element(63, 'input', { 'data-rr-is-password': 'true' }) }] },
  })
  flush()
  assert.deepEqual(calls.at(-1), ['unblocked', ['flt-text-editing-host']])
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), false)
})

test('a later change to a canvas that rrweb read before the mark is not held against the page', () => {
  const { guest, calls, recording, flush } = setUp({ tree: emptyPage() })
  flutterArrives(recording)
  flush()
  // rrweb records a changed attribute of a node it knows, inside a blocked element too.
  recording.emit({ type: 3, data: { source: 0, removes: [], texts: [], adds: [], attributes: [{ id: 62, attributes: { width: '824' } }] } })
  flush()
  assert.deepEqual(calls.filter(([name]) => name === 'unblocked'), [])
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), true)
})

test('a page that gives the selector records nothing inside them, whenever Flutter starts', () => {
  const { guest, calls, recording, flush } = setUp({ tree: emptyPage() })
  flutterArrives(recording, blocked)
  flush()
  // What rrweb records of a blocked element later is the element itself only.
  recording.emit({ type: 3, data: { source: 0, removes: [], texts: [], adds: [], attributes: [{ id: 60, attributes: { style: 'width: 824px' } }] } })
  flush()
  assert.deepEqual(calls.filter(([name]) => name === 'unblocked'), [])
  assert.equal(guest.tree('v', 0, screen([text(2, 'Hello')]), null), true)
})

// A page whose rrweb started before Flutter, blocks nothing of Flutter's and masks passwords
// only: rrweb reads a new input before the SDK's mark has reached it.
const input = (id, attributes = {}) => element(id, 'input', { class: 'flt-text-editing', ...attributes })
const mutation = (data) => ({ type: 3, data: { source: 0, removes: [], texts: [], attributes: [], adds: [], ...data } })

test('the text rrweb read in a Flutter field is replaced by stars before emit (rule 59)', () => {
  const { calls, recording, flush } = setUp({ tree: emptyPage() })
  flutterArrives(recording)
  flush()
  // The field gets the focus again: Flutter makes a new input that holds the field's text.
  recording.emit(mutation({ adds: [{ parentId: 47, nextId: null, node: input(63, { value: 'Made up' }) }] }))
  const added = recording.out.at(-1).data.adds[0].node
  assert.equal(added.attributes.value, '*******')
  assert.equal(added.attributes.class, 'flt-text-editing')
  // A changed value, a changed input and a text inside the host, each the same way.
  recording.emit(mutation({ attributes: [{ id: 63, attributes: { value: 'Made up 2', style: 'top: 1px' } }] }))
  assert.deepEqual(recording.out.at(-1).data.attributes[0].attributes, { value: '*********', style: 'top: 1px' })
  recording.emit({ type: 3, data: { source: 5, id: 63, text: 'Made up 3', isChecked: false } })
  assert.deepEqual(recording.out.at(-1).data, { source: 5, id: 63, text: '*********', isChecked: false })
  recording.emit(
    mutation({
      adds: [
        { parentId: 47, nextId: null, node: element(64, 'textarea', { value: 'Two\nlines' }) },
        { parentId: 64, nextId: null, node: { type: 3, id: 65, textContent: 'Two\nlines' } },
      ],
    }),
  )
  assert.equal(recording.out.at(-1).data.adds[0].node.attributes.value, '*********')
  assert.equal(recording.out.at(-1).data.adds[1].node.textContent, '*********')
  recording.emit(mutation({ texts: [{ id: 65, value: 'Three' }] }))
  assert.equal(recording.out.at(-1).data.texts[0].value, '*****')
  // And the page is told that its rrweb does not block Flutter's elements (rule 62).
  flush()
  assert.deepEqual(calls.at(-1), ['unblocked', ['flt-text-editing-host']])
})

test('a full snapshot that holds a Flutter field\'s text gets stars too', () => {
  const tree = pageTree({ own: {} })
  const host = tree.childNodes[0].childNodes[0].childNodes[1].childNodes[1]
  assert.equal(host.tagName, 'flt-text-editing-host')
  host.childNodes.push(element(100, 'form', {}, [input(101, { value: 'Made up' }), input(102, { type: 'submit' })]))
  const { recording } = setUp({ tree })
  const full = recording.out.find((event) => event.type === 2)
  const form = full.data.node.childNodes[0].childNodes[0].childNodes[1].childNodes[1].childNodes[0]
  assert.equal(form.childNodes[0].attributes.value, '*******')
  assert.deepEqual(form.childNodes[1].attributes, { class: 'flt-text-editing', type: 'submit' })
})

test('an input of the page\'s own is rrweb\'s: the plugin does not touch it', () => {
  const { recording, flush } = setUp({ tree: emptyPage() })
  flutterArrives(recording)
  flush()
  const add = mutation({ adds: [{ parentId: 3, nextId: null, node: element(63, 'input', { value: 'The page' }) }] })
  recording.emit(add)
  assert.equal(recording.out.at(-1).data.adds[0].node.attributes.value, 'The page')
  recording.emit({ type: 3, data: { source: 5, id: 63, text: 'The page 2', isChecked: false } })
  assert.equal(recording.out.at(-1).data.text, 'The page 2')
  recording.emit(mutation({ attributes: [{ id: 63, attributes: { value: 'The page 3' } }] }))
  assert.equal(recording.out.at(-1).data.attributes[0].attributes.value, 'The page 3')
})

// ---- the HTML inside a Flutter screen (rule 17) -------------------------------------------------

const textNode = (id, textContent, more = {}) => ({ type: 3, id, textContent, ...more })
const NOTHING = { source: 0, texts: [], attributes: [], removes: [], adds: [] }

/** What an app put into its HTML view: a text, a form control, a style and a meter. */
const htmlContent = () =>
  element(201, 'div', {}, [
    textNode(202, 'Made up 4111'),
    element(203, 'input', { value: 'typed here' }),
    element(204, 'style', {}, [textNode(205, '.a { color: red }', { isStyle: true })]),
    element(206, 'meter', { value: '0.5' }),
  ])

/** The page with an HTML view in Flutter's element for it, and `word` as the Dart guest said it. */
function htmlPage(word = {}, content = [htmlContent()]) {
  const tree = pageTree()
  const pane = tree.childNodes[0].childNodes[0].childNodes[1].childNodes[0]
  assert.equal(pane.tagName, 'flt-glass-pane')
  pane.childNodes.push(element(200, 'flt-platform-view', { slot: 'flt-pv-slot-0', ...word }, content))
  return tree
}
const viewIn = (event) => event.data.node.childNodes[0].childNodes[0].childNodes[1].childNodes[0].childNodes.at(-1)
const OPEN = { 'data-rrmobile-html': 'open' }

test('the selector blocks an HTML view that the guest said nothing of', () => {
  const { rrmobileFlutter } = load()
  assert.match(rrmobileFlutter.blockSelector, /, flt-platform-view:not\(\[data-rrmobile-html\]\)$/)
})

test('an HTML view that nothing was said of is taken out of the snapshot and of every later event (rule 17)', () => {
  const { recording, calls } = setUp({ tree: htmlPage() })
  const view = viewIn(recording.out.find((event) => event.type === 2))
  assert.equal(view.tagName, 'flt-platform-view')
  assert.deepEqual(view.childNodes, [])
  const emit = (event) => {
    recording.emit(event)
    return recording.out.at(-1).data
  }
  // What changes inside it, node by node as rrweb adds it.
  assert.deepEqual(
    emit(
      mutation({
        adds: [
          { parentId: 201, nextId: null, node: element(210, 'p') },
          { parentId: 210, nextId: null, node: textNode(211, 'Made up 4222') },
          { parentId: 3, nextId: null, node: element(300, 'p') },
        ],
        texts: [{ id: 202, value: 'Made up 4333' }, { id: 211, value: 'Made up 4444' }],
        attributes: [{ id: 203, attributes: { value: 'typed more' } }],
        removes: [{ parentId: 201, id: 206 }],
      }),
    ),
    { ...NOTHING, adds: [{ parentId: 3, nextId: null, node: element(300, 'p') }] },
  )
  // A frame inside it, and the page that the frame loads.
  emit(mutation({ adds: [{ parentId: 201, nextId: null, node: element(220, 'iframe', { src: 'https://example.com/' }) }] }))
  const framed = { type: 0, id: 221, childNodes: [element(222, 'html', {}, [textNode(223, 'Made up 4555')])] }
  assert.deepEqual(emit(mutation({ isAttachIframe: true, adds: [{ parentId: 220, nextId: null, node: framed }] })).adds, [])
  assert.deepEqual(emit(mutation({ texts: [{ id: 223, value: 'Made up 4666' }] })).texts, [])
  // What the user does inside it.
  assert.deepEqual(emit({ type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } }), NOTHING)
  assert.deepEqual(emit({ type: 3, data: { source: 2, type: 2, id: 201, x: 10, y: 10 } }), NOTHING)
  assert.deepEqual(emit({ type: 3, data: { source: 3, id: 201, x: 0, y: 40 } }), NOTHING)
  assert.deepEqual(emit({ type: 3, data: { source: 14, ranges: [{ start: 202, startOffset: 0, end: 202, endOffset: 4 }] } }), NOTHING)
  // The pointer is over the view, and a replay knows no node inside it.
  assert.deepEqual(emit({ type: 3, data: { source: 1, positions: [{ x: 10, y: 10, id: 202, timeOffset: 0 }] } }).positions, [
    { x: 10, y: 10, id: 200, timeOffset: 0 },
  ])
  assert.doesNotMatch(JSON.stringify(recording.out), /Made up|typed|example\.com/)
  assert.deepEqual(calls.filter(([name]) => name === 'failed'), [])
})

test('an HTML view that the guest opened is recorded as rrweb read it', () => {
  const { recording } = setUp({ tree: htmlPage(OPEN) })
  assert.deepEqual(viewIn(recording.out.find((event) => event.type === 2)).childNodes, [htmlContent()])
  const events = [
    mutation({
      adds: [{ parentId: 201, nextId: 204, node: textNode(211, 'Made up 4222') }],
      texts: [{ id: 202, value: 'Made up 4333' }],
      attributes: [{ id: 203, attributes: { value: 'typed more' } }],
      removes: [{ parentId: 201, id: 206 }],
    }),
    { type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } },
    { type: 3, data: { source: 2, type: 2, id: 201, x: 10, y: 10 } },
    { type: 3, data: { source: 1, positions: [{ x: 10, y: 10, id: 202, timeOffset: 0 }] } },
  ]
  for (const event of events) {
    recording.emit(structuredClone(event))
    assert.deepEqual(recording.out.at(-1).data, event.data)
  }
})

test('a masked HTML view: stars for its texts and typed values, and its styles as they are', () => {
  const { recording } = setUp({ tree: htmlPage({ ...OPEN, 'data-rrmobile-mask': '' }) })
  const [div] = viewIn(recording.out.find((event) => event.type === 2)).childNodes
  // The white space stays, as where rrweb masks a text.
  assert.equal(div.childNodes[0].textContent, '**** ** ****')
  assert.equal(div.childNodes[1].attributes.value, '**********')
  assert.equal(div.childNodes[2].childNodes[0].textContent, '.a { color: red }')
  assert.equal(div.childNodes[3].attributes.value, '0.5')
  const emit = (event) => {
    recording.emit(event)
    return recording.out.at(-1).data
  }
  const changed = emit(
    mutation({
      adds: [
        { parentId: 201, nextId: null, node: textNode(211, 'Made up') },
        { parentId: 204, nextId: null, node: textNode(212, '.b { top: 0 }') },
        { parentId: 201, nextId: null, node: element(213, 'textarea', { value: 'typed' }) },
      ],
      texts: [{ id: 202, value: 'Made up 2' }, { id: 205, value: '.a { color: blue }' }],
      attributes: [{ id: 203, attributes: { value: 'typed more' } }, { id: 206, attributes: { value: '0.7' } }],
    }),
  )
  assert.deepEqual(changed.adds.map((add) => add.node.textContent ?? add.node.attributes.value), ['**** **', '.b { top: 0 }', '*****'])
  assert.deepEqual(changed.texts, [{ id: 202, value: '**** ** *' }, { id: 205, value: '.a { color: blue }' }])
  assert.deepEqual(changed.attributes, [{ id: 203, attributes: { value: '**********' } }, { id: 206, attributes: { value: '0.7' } }])
  assert.deepEqual(emit({ type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } }), { source: 5, id: 203, text: '*****', isChecked: false })
  // What is outside the view is the page's.
  assert.equal(emit(mutation({ adds: [{ parentId: 3, nextId: null, node: textNode(300, 'The page') }] })).adds[0].node.textContent, 'The page')
})

test('an ignored HTML view: what is typed into it is not recorded', () => {
  const { recording } = setUp({ tree: htmlPage({ ...OPEN, 'data-rrmobile-ignore': '' }) })
  recording.emit({ type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } })
  assert.deepEqual(recording.out.at(-1).data, NOTHING)
  const click = { source: 2, type: 2, id: 201, x: 10, y: 10 }
  recording.emit({ type: 3, data: { ...click } })
  assert.deepEqual(recording.out.at(-1).data, click)
  // The marker is taken away: the next typed value is recorded, and no snapshot is needed.
  recording.emit(mutation({ attributes: [{ id: 200, attributes: { 'data-rrmobile-ignore': null } }] }))
  recording.emit({ type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } })
  assert.equal(recording.out.at(-1).data.text, 'typed')
})

test('what is said of an HTML view changes: it is left out until the full snapshot the plugin asks for', () => {
  const asked = []
  const record = Object.assign(() => () => {}, { takeFullSnapshot: (isCheckout) => asked.push(isCheckout) })
  const { recording, flush } = setUp({ tree: htmlPage(), extra: { rrweb: { record } } })
  const emit = (event) => {
    recording.emit(event)
    return recording.out.at(-1).data
  }
  const add = () => mutation({ adds: [{ parentId: 201, nextId: null, node: textNode(211, 'Made up') }] })
  // The guest read the markers a moment after rrweb read the view: it opens late.
  const opened = { id: 200, attributes: { 'data-rrmobile-html': 'open' } }
  assert.deepEqual(emit(mutation({ attributes: [opened] })).attributes, [opened])
  // A replay knows nothing inside the view yet, so nothing is added there.
  assert.deepEqual(emit(add()).adds, [])
  flush()
  assert.deepEqual(asked, [false])
  recording.snapshot(htmlPage(OPEN))
  assert.deepEqual(viewIn(recording.out.at(-1)).childNodes, [htmlContent()])
  assert.equal(emit(add()).adds.length, 1)
  flush()
  assert.deepEqual(asked, [false])
  // A marker blocks it now, or the guest left: a replay must lose what it holds of the view.
  emit(mutation({ attributes: [{ id: 200, attributes: { 'data-rrmobile-html': 'closed' } }] }))
  assert.deepEqual(emit(mutation({ texts: [{ id: 202, value: 'Made up 2' }] })).texts, [])
  assert.deepEqual(emit({ type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } }), NOTHING)
  flush()
  assert.deepEqual(asked, [false, false])
  recording.snapshot(htmlPage({ 'data-rrmobile-html': 'closed' }))
  assert.deepEqual(viewIn(recording.out.at(-1)).childNodes, [])
  // And a mask that comes to an open view.
  recording.snapshot(htmlPage(OPEN))
  emit(mutation({ attributes: [{ id: 200, attributes: { 'data-rrmobile-mask': '' } }] }))
  assert.deepEqual(emit(mutation({ texts: [{ id: 202, value: 'Made up 3' }] })).texts, [])
  flush()
  assert.deepEqual(asked, [false, false, false])
})

test('Flutter takes an HTML view away, and a node leaves one: nothing of it is kept', () => {
  const { recording } = setUp({ tree: htmlPage() })
  const emit = (event) => {
    recording.emit(event)
    return recording.out.at(-1).data
  }
  // A node that was left out moves into the page, where rrweb records it anew.
  const moved = emit(mutation({ removes: [{ parentId: 201, id: 206 }], adds: [{ parentId: 3, nextId: null, node: element(206, 'meter', { value: '0.5' }) }] }))
  assert.deepEqual(moved.removes, [])
  assert.equal(moved.adds.length, 1)
  assert.deepEqual(emit(mutation({ attributes: [{ id: 206, attributes: { value: '0.7' } }] })).attributes.length, 1)
  // The view goes: a replay knows its element, and loses it.
  assert.deepEqual(emit(mutation({ removes: [{ parentId: 46, id: 200 }] })).removes, [{ parentId: 46, id: 200 }])
})

test('an event the plugin cannot read leaves with nothing of an HTML view in it, and so does all that follows until a full snapshot', () => {
  const asked = []
  const record = Object.assign(() => () => {}, { takeFullSnapshot: (isCheckout) => asked.push(isCheckout) })
  const { recording, calls, flush } = setUp({ tree: htmlPage(OPEN), extra: { rrweb: { record } } })
  const emit = (event) => {
    recording.emit(event)
    return recording.out.at(-1).data
  }
  const add = () => mutation({ adds: [{ parentId: 201, nextId: null, node: textNode(211, 'Made up') }] })
  assert.equal(emit(add()).adds.length, 1)
  // A change in a shape that rrweb does not send.
  assert.deepEqual(emit(mutation({ adds: [null] })), NOTHING)
  assert.ok(calls.some(([name]) => name === 'failed'))
  assert.deepEqual(emit(add()), NOTHING)
  assert.deepEqual(emit({ type: 3, data: { source: 5, id: 203, text: 'typed', isChecked: false } }), NOTHING)
  // Where the pointer is names no content.
  const move = { source: 1, positions: [{ x: 1, y: 2, id: 3, timeOffset: 0 }] }
  assert.deepEqual(emit({ type: 3, data: { ...move } }), move)
  flush()
  assert.deepEqual(asked, [false])
  recording.snapshot(htmlPage(OPEN))
  assert.deepEqual(viewIn(recording.out.at(-1)).childNodes, [htmlContent()])
  assert.equal(emit(add()).adds.length, 1)
  // A full snapshot it cannot read: every HTML view leaves empty, and the plugin does not ask again.
  const broken = htmlContent()
  Object.defineProperty(broken.childNodes[0], 'isStyle', { get: () => { throw new Error('made up') } })
  recording.snapshot(htmlPage(OPEN, [broken]))
  assert.deepEqual(viewIn(recording.out.at(-1)).childNodes, [])
  assert.deepEqual(emit(add()), NOTHING)
  flush()
  assert.deepEqual(asked, [false])
})
