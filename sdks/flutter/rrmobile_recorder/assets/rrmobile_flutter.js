// rrmobile_recorder's script for the web (specs/feature-specs/016-flutter-on-the-web.md).
//
// On the web rrweb owns a recording, and the Flutter recorder is its guest. This script is how
// the guest's events enter rrweb's stream: it holds the rrweb record plugin `rrmobile/flutter@1`
// (rules 43 to 49), calls the converter, and places a frame for each layer of a Flutter view
// (rules 50 to 58). It reads nothing of the Flutter screen itself: the Dart recorder reads it,
// masks it and hands over wireframes, so nothing unmasked reaches this script (rule 3).
//
// A page that starts rrweb itself loads this script first, and lists the plugin:
//
//   record({ emit, plugins: [rrmobileFlutter()], blockSelector: rrmobileFlutter.blockSelector })
//
// The names in code are not final. `rrmobileFlutter.guest` is the Dart recorder's entry, and
// changes without notice.
(function (global) {
  'use strict'

  // A page that lists the plugin loads this script itself, and the Dart recorder loads it where
  // the page did not. The first copy stays: a second would be a second plugin, which the guest
  // does not talk to.
  if (typeof global.rrmobileFlutter === 'function' && global.rrmobileFlutter.guest) return

  var NAME = 'rrmobile/flutter@1'
  var VERSION = '0.1.0'

  // Flutter's own elements that hold what the guest records already, or what must not be
  // recorded: its canvases, the input it types into, and what it writes for accessibility
  // (rule 9).
  var OWN = ['flt-canvas-container', 'flt-text-editing-host', 'flt-semantics-host', 'flt-announcement-host']
  var BLOCK_SELECTOR = OWN.join(', ')

  // rrweb's own node IDs count up from 1. The converted content gets IDs far above them, from a
  // new range at each hand-over of a whole layer (rule 6). The frames that exist only in the
  // recording (rule 54) have a range of their own.
  var FIRST_BASE = Math.pow(2, 42)
  var BASE_STEP = Math.pow(2, 32)
  var FIRST_FRAME = Math.pow(2, 41)
  // Two IDs inside a layer's range that the converter does not use, for the style rule of rule 56.
  var CLEAR_STYLE = Math.pow(2, 31) - 2
  var CLEAR_TEXT = Math.pow(2, 31) - 1

  var ELEMENT = 2
  var TEXT = 3
  var INPUT = 5 // rrweb's incremental source for a changed input
  var TEXT_HOST = 'flt-text-editing-host'
  var FRAME_STYLE = 'border:0;pointer-events:none;'

  var callback = null // rrweb's callback for this plugin: non-null while rrweb records
  var observed = 0 // how many documents rrweb observes with the plugin
  var listener = null // the Dart guest
  var converterModule = null
  var recordFunction = null // rrweb's `record`, when the guest started it
  var views = new Map() // key -> view
  var nextBase = FIRST_BASE
  var nextFrame = FIRST_FRAME
  var asking = false
  var refused = false // rule 62: an element of Flutter's own was recorded unblocked
  var frames = 0 // the browser's frames since `place` was last asked, as far as it counted
  var waitingFrame = false
  var unblocked = new Set()

  // What the plugin learned from rrweb's events (rules 45 and 55).
  var baseFrames = new Map() // view key -> rrweb's node ID of the view's real frame
  var frameKeys = new Map() // that node ID -> view key
  var scenes = new Set() // node IDs of Flutter's scene elements
  var parentOf = new Map() // node ID -> parent's ID, for what is inside a scene
  var slots = new Map() // node ID of a <slot> in a scene -> its name
  var clips = new Map() // slot name -> { clip, scene }: the scene's child that shows the HTML view
  var ownIds = new Map() // node ID of one of Flutter's own elements -> its tag
  var insideOwn = new Map() // node ID of a node inside one of them -> that element's node ID
  var ownFresh = new Set() // the own elements that the event being read added

  function tell(name, a, b) {
    var call = listener && listener[name]
    if (typeof call !== 'function') return
    try {
      call(a, b)
    } catch (error) {
      // The guest's own failure must not reach rrweb.
    }
  }

  function fail(error) {
    tell('failed', String((error && error.message) || error))
  }

  function put(type, data) {
    if (callback) callback({ type: type, data: data })
  }

  function mutation(data) {
    put(3, {
      source: 0,
      removes: data.removes || [],
      adds: data.adds || [],
      texts: data.texts || [],
      attributes: data.attributes || [],
      isAttachIframe: data.isAttachIframe,
    })
  }

  function converter() {
    return converterModule || global.rrmobileConverter || null
  }

  // ---- what rrweb recorded of the page ------------------------------------------------------

  function forgetPage() {
    baseFrames.clear()
    frameKeys.clear()
    scenes.clear()
    parentOf.clear()
    slots.clear()
    clips.clear()
    ownIds.clear()
    insideOwn.clear()
    ownFresh.clear()
  }

  function learn(node, parent, inScene, whole, owner) {
    if (!node) return
    var inside = inScene
    if (owner) insideOwn.set(node.id, owner)
    if (node.type === ELEMENT) {
      var tag = node.tagName
      var attributes = node.attributes || {}
      if (!owner && OWN.indexOf(tag) >= 0) {
        ownIds.set(node.id, tag)
        if (!whole) ownFresh.add(node.id)
        owner = node.id
      }
      if (attributes['data-rrmobile-view'] !== undefined) {
        var key = String(attributes['data-rrmobile-view'])
        baseFrames.set(key, node.id)
        frameKeys.set(node.id, key)
      }
      // rrweb records a blocked element with its size and nothing inside. The check is made on
      // rrweb's full snapshots (rule 62): an element that Flutter adds later gets its mark from
      // the SDK a moment after rrweb read it.
      if (whole && OWN.indexOf(tag) >= 0 && !('rr_width' in attributes)) unblocked.add(tag)
      if (inScene) {
        parentOf.set(node.id, parent)
        if (tag === 'slot' && attributes.name) slots.set(node.id, String(attributes.name))
      }
      if (tag === 'flt-scene') {
        scenes.add(node.id)
        inside = true
      }
    }
    var children = node.childNodes
    if (children) for (var i = 0; i < children.length; i++) learn(children[i], node.id, inside, whole, owner)
  }

  /**
   * The one of Flutter's own elements that rrweb recorded a new node inside, in an event after
   * the one that added the element, or 0. rrweb adds nothing inside an element it blocks, so such
   * a node shows that it does not block this one (rule 62). What comes in the same event as the
   * element does not count: where rrweb started before Flutter, the SDK's mark reaches a new
   * element a moment after rrweb read it. Nor does a changed attribute of a node read in that
   * moment, such as the size of a canvas: rrweb records that inside a blocked element too.
   */
  function openOwner(id) {
    var owner = ownIds.has(id) ? id : insideOwn.get(id)
    return owner !== undefined && !ownFresh.has(owner) ? owner : 0
  }

  /** Finds, for each slot, the child of the scene that holds it: Flutter's element for that HTML view. */
  function resolveSlots() {
    clips.clear()
    slots.forEach(function (name, id) {
      var at = id
      for (var i = 0; i < 16; i++) {
        var parent = parentOf.get(at)
        if (parent === undefined) return
        if (scenes.has(parent)) {
          clips.set(name, { clip: at, scene: parent })
          return
        }
        at = parent
      }
    })
  }

  function forgetNode(id) {
    if (frameKeys.has(id)) {
      baseFrames.delete(frameKeys.get(id))
      frameKeys.delete(id)
    }
    if (scenes.has(id)) scenes.delete(id)
    ownIds.delete(id)
    insideOwn.forEach(function (owner, inner) {
      if (owner === id || inner === id) insideOwn.delete(inner)
    })
    if (!parentOf.has(id)) return
    var gone = new Set([id])
    var more = true
    while (more) {
      more = false
      parentOf.forEach(function (parent, child) {
        if (gone.has(parent) && !gone.has(child)) {
          gone.add(child)
          more = true
        }
      })
    }
    gone.forEach(function (node) {
      parentOf.delete(node)
      slots.delete(node)
    })
  }

  /** Reads one of rrweb's own events as it passes (rule 45). It changes nothing in it. */
  // `starTyped`, which follows it for each event, does.
  function hear(event) {
    if (event.type === 2) {
      forgetPage()
      unblocked.clear()
      learn(event.data.node, 0, false, true)
      resolveSlots()
      // rrweb's snapshot holds none of the frames this plugin added, and nothing in the real ones.
      views.forEach(function (view) {
        view.layers.forEach(function (layer) {
          layer.frame = 0
          layer.anchor = 0
          layer.handed = false
        })
      })
      ask()
      return
    }
    if (event.type !== 3 || !event.data || event.data.source !== 0) return
    var data = event.data
    var removes = data.removes || []
    for (var r = 0; r < removes.length; r++) {
      var id = removes[r].id
      views.forEach(function (view) {
        view.layers.forEach(function (layer) {
          // Flutter took the HTML view's element out, or moved it: the layer's frame has lost its place.
          if (layer.anchor === id) layer.handed = false
        })
      })
      forgetNode(id)
    }
    ownFresh.clear()
    var adds = data.adds || []
    for (var a = 0; a < adds.length; a++) {
      var parent = adds[a].parentId
      var open = openOwner(parent)
      if (open) unblocked.add(ownIds.get(open))
      var owner = ownIds.has(parent) ? parent : insideOwn.get(parent)
      learn(adds[a].node, parent, scenes.has(parent) || parentOf.has(parent), false, owner)
    }
    if (removes.length || adds.length) resolveSlots()
    if (data.isAttachIframe && adds.length && frameKeys.has(adds[0].parentId)) {
      // rrweb recorded the real frame's own empty document, which empties it in a replay (rule 48).
      var view = views.get(frameKeys.get(adds[0].parentId))
      var lowest = view && view.layers.get(0)
      if (lowest) lowest.handed = false
    }
    ask()
  }

  // ---- what is typed into a Flutter field ---------------------------------------------------

  /** Whether rrweb's node is Flutter's text host, or inside it: where what the user types is. */
  function typedInto(id) {
    var owner = ownIds.has(id) ? id : insideOwn.get(id)
    return owner !== undefined && ownIds.get(owner) === TEXT_HOST
  }

  function stars(value) {
    return new Array(String(value).length + 1).join('*')
  }

  function starNode(node, inside) {
    if (!node) return
    var within = inside
    if (node.type === ELEMENT) {
      if (node.tagName === TEXT_HOST) within = true
      else if (within && node.attributes && typeof node.attributes.value === 'string') {
        node.attributes.value = stars(node.attributes.value)
      }
    } else if (within && node.type === TEXT && typeof node.textContent === 'string') {
      node.textContent = stars(node.textContent)
    }
    var children = node.childNodes
    if (children) for (var i = 0; i < children.length; i++) starNode(children[i], within)
  }

  /**
   * Puts a star for each character of whatever rrweb recorded of the text in Flutter's text
   * host, in the event itself, before `emit` (rule 59). The mark that has rrweb do so reaches a
   * new input a moment after an rrweb that started before Flutter has read it, with the text
   * the field already holds. This is the one change the plugin makes to an event of rrweb's
   * own, and it changes nothing on a page that blocks Flutter's elements: rrweb records nothing
   * inside them there.
   */
  function starTyped(event) {
    if (!event || !event.data) return
    var data = event.data
    if (event.type === 2) {
      starNode(data.node, false)
      return
    }
    if (event.type !== 3) return
    if (data.source === INPUT) {
      if (typedInto(data.id) && typeof data.text === 'string') data.text = stars(data.text)
      return
    }
    if (data.source !== 0) return
    var adds = data.adds || []
    for (var a = 0; a < adds.length; a++) starNode(adds[a].node, typedInto(adds[a].parentId))
    var attributes = data.attributes || []
    for (var c = 0; c < attributes.length; c++) {
      var changed = attributes[c].attributes
      if (changed && typeof changed.value === 'string' && typedInto(attributes[c].id)) {
        changed.value = stars(changed.value)
      }
    }
    var texts = data.texts || []
    for (var t = 0; t < texts.length; t++) {
      if (typeof texts[t].value === 'string' && typedInto(texts[t].id)) texts[t].value = stars(texts[t].value)
    }
  }

  // ---- asking the guest for what a replay is missing ---------------------------------------

  function ask() {
    if (asking) return
    asking = true
    global.setTimeout(function () {
      asking = false
      answer()
    }, 0)
  }

  function answer() {
    if (!callback) return
    if (unblocked.size > 0) {
      if (!refused) {
        refused = true
        tell('unblocked', JSON.stringify(Array.from(unblocked)))
      }
      return
    }
    refused = false
    views.forEach(function (view, key) {
      var wanted = []
      if (view.layers.size === 0) {
        // Nothing was handed over yet. The guest hands over the layers it has, if it has any.
        if (baseFrames.has(key)) tell('wanted', key, null)
        return
      }
      view.layers.forEach(function (layer, number) {
        if (layer.handed) return
        if (number === 0 ? baseFrames.has(key) : clips.has(layer.slot)) wanted.push(number)
      })
      if (wanted.length) tell('wanted', key, JSON.stringify(wanted))
    })
  }

  // ---- a layer's frame and its content --------------------------------------------------------

  function removeFrame(layer) {
    if (layer.frame && layer.scene) {
      mutation({ removes: [{ parentId: layer.scene, id: layer.frame }] })
    }
    layer.frame = 0
    layer.anchor = 0
    layer.scene = 0
  }

  function frameStyle(width, height) {
    return 'position:absolute;left:0;top:0;width:' + width + 'px;height:' + height + 'px;' + FRAME_STYLE
  }

  /** Puts the frame of a layer above 0 right after the element of the HTML view it is over (rule 54). */
  function placeFrame(layer, number, at, width, height) {
    if (layer.frame && layer.anchor !== at.clip) removeFrame(layer)
    var style = frameStyle(width, height)
    if (!layer.frame) {
      layer.frame = nextFrame++
      layer.anchor = at.clip
      layer.scene = at.scene
      layer.style = style
      mutation({
        adds: [
          {
            parentId: at.scene,
            previousId: at.clip,
            nextId: null,
            node: {
              type: ELEMENT,
              tagName: 'iframe',
              id: layer.frame,
              attributes: { 'data-rrmobile-layer': String(number), style: style },
              childNodes: [],
            },
          },
        ],
      })
    } else if (layer.style !== style) {
      layer.style = style
      mutation({ attributes: [{ id: layer.frame, attributes: { style: style } }] })
    }
  }

  function moveNode(node, layer) {
    var copy = Object.assign({}, node, { id: node.id + layer.base })
    // The document itself has no `rootId`; every node inside it names it.
    if (node.type !== 0) copy.rootId = layer.rootId
    if (node.childNodes) {
      copy.childNodes = node.childNodes.map(function (child) {
        return moveNode(child, layer)
      })
    }
    return copy
  }

  /** The converter paints its document white. A layer over HTML lets through what is under it (rule 56). */
  function clear(document, layer) {
    var html = (document.childNodes || []).filter(function (node) {
      return node.tagName === 'html'
    })[0]
    var head = ((html && html.childNodes) || []).filter(function (node) {
      return node.tagName === 'head'
    })[0]
    if (!head) return
    head.childNodes.push({
      type: ELEMENT,
      tagName: 'style',
      id: layer.base + CLEAR_STYLE,
      rootId: layer.rootId,
      attributes: {},
      childNodes: [
        {
          type: TEXT,
          id: layer.base + CLEAR_TEXT,
          rootId: layer.rootId,
          isStyle: true,
          textContent: 'html, body { background: transparent !important; }',
        },
      ],
    })
  }

  /** Puts what the converter made of one of a layer's events into rrweb's stream, with the layer's node IDs (rule 47). */
  function send(layer, number, converted) {
    function shift(id) {
      return typeof id === 'number' && id > 0 ? id + layer.base : id
    }
    for (var i = 0; i < converted.length; i++) {
      var event = converted[i]
      // The recording has rrweb's own meta event.
      if (event.type === 4) continue
      if (event.type === 2) {
        var document = moveNode(event.data.node, layer)
        if (number > 0) clear(document, layer)
        mutation({ isAttachIframe: true, adds: [{ parentId: layer.frame, nextId: null, node: document }] })
        continue
      }
      if (event.type !== 3) {
        // What the converter adds beside the screen, once for the view and not for each layer.
        if (number === 0) put(event.type, event.data)
        continue
      }
      var data = event.data
      if (data.source !== 0) {
        put(3, Object.assign({}, data, { id: shift(data.id) }))
        continue
      }
      mutation({
        removes: (data.removes || []).map(function (remove) {
          return Object.assign({}, remove, { id: shift(remove.id), parentId: shift(remove.parentId) })
        }),
        adds: (data.adds || []).map(function (add) {
          var moved = Object.assign({}, add, {
            parentId: shift(add.parentId),
            nextId: shift(add.nextId),
            node: moveNode(add.node, layer),
          })
          if ('previousId' in add) moved.previousId = shift(add.previousId)
          return moved
        }),
        texts: (data.texts || []).map(function (text) {
          return Object.assign({}, text, { id: shift(text.id) })
        }),
        attributes: (data.attributes || []).map(function (attribute) {
          return Object.assign({}, attribute, { id: shift(attribute.id) })
        }),
      })
    }
  }

  /** rrweb's player does not set a scroll position that a frame's document holds, so each follows as a scroll event (rule 47). */
  function sendScrolls(node, layer, module) {
    if (node.scrollX || node.scrollY) {
      put(3, { source: 3, id: module.rrwebIdOf(node.id) + layer.base, x: node.scrollX || 0, y: node.scrollY || 0 })
    }
    var children = node.children
    if (children) for (var i = 0; i < children.length; i++) sendScrolls(children[i], layer, module)
  }

  function handOver(layer, number, meta, node) {
    var module = converter()
    layer.base = nextBase
    nextBase += BASE_STEP
    layer.converter = new module.Converter()
    var now = Date.now()
    var converted = []
    if (meta) converted = converted.concat(layer.converter.convert({ type: 4, timestamp: now, data: meta }))
    converted = converted.concat(layer.converter.convert({ type: 2, timestamp: now, data: { node: node } }))
    for (var i = 0; i < converted.length; i++) {
      if (converted[i].type === 2) layer.rootId = converted[i].data.node.id + layer.base
    }
    send(layer, number, converted)
    sendScrolls(node, layer, module)
    layer.handed = true
  }

  // ---- the real frame of a Flutter view -------------------------------------------------------

  /** Keeps the real frame under Flutter's view, at its box (rule 46). */
  function fit(view) {
    var element = view.element
    var frame = view.frame
    if (!element || !frame) return
    var fixed = false
    try {
      fixed = global.getComputedStyle(element).position === 'fixed'
    } catch (error) {
      // The element left the page.
    }
    frame.setAttribute(
      'style',
      'position:' +
        (fixed ? 'fixed' : 'absolute') +
        ';left:' +
        element.offsetLeft +
        'px;top:' +
        element.offsetTop +
        'px;width:' +
        element.offsetWidth +
        'px;height:' +
        element.offsetHeight +
        'px;' +
        FRAME_STYLE,
    )
  }

  // Flutter's own element of the view with Flutter's ID `key`, or of its only view.
  function findView(key) {
    var document = global.document
    if (!document || typeof document.querySelector !== 'function') return null
    var found = null
    try {
      found = document.querySelector('flutter-view[flt-view-id="' + String(key).replace(/[^0-9A-Za-z_-]/g, '') + '"]')
    } catch (error) {
      // A selector the page's document does not take.
    }
    return found || document.querySelector('flutter-view')
  }

  function addView(key, element) {
    key = String(key)
    removeView(key)
    if (!element) element = findView(key)
    var view = { element: element, frame: null, layers: new Map(), observer: null }
    views.set(key, view)
    var document = element && element.ownerDocument
    if (document && element.parentNode) {
      // Empty on the live page, so it shows nothing and costs no layout. It takes no pointer and
      // no focus, and is hidden from assistive tools.
      var frame = document.createElement('iframe')
      frame.setAttribute('data-rrmobile-view', key)
      frame.setAttribute('aria-hidden', 'true')
      frame.setAttribute('tabindex', '-1')
      view.frame = frame
      fit(view)
      element.parentNode.insertBefore(frame, element)
      if (typeof global.ResizeObserver === 'function') {
        view.observer = new global.ResizeObserver(function () {
          fit(view)
        })
        view.observer.observe(element)
      }
    }
  }

  function removeView(key) {
    key = String(key)
    var view = views.get(key)
    if (!view) return
    view.layers.forEach(function (layer, number) {
      if (number > 0) removeFrame(layer)
    })
    if (view.observer) view.observer.disconnect()
    // rrweb records that the real frame left, with what a replay showed in it.
    if (view.frame && view.frame.parentNode) view.frame.parentNode.removeChild(view.frame)
    views.delete(key)
  }

  // ---- the Dart guest's entry --------------------------------------------------------------------

  var guest = {
    /** The guest's functions: started(), stopped(), wanted(key, layers), unblocked(tags), failed(message). */
    connect: function (dart) {
      listener = dart || null
      return callback !== null
    },
    isRecording: function () {
      return callback !== null
    },
    useConverter: function (module) {
      converterModule = module || null
    },
    hasConverter: function () {
      var module = converter()
      return !!(module && typeof module.Converter === 'function' && typeof module.rrwebIdOf === 'function')
    },
    hasRecord: function () {
      return typeof findRecord() === 'function'
    },
    addView: addView,
    removeView: removeView,

    /**
     * Loads a script that is not this package's: rrweb's recorder, or the converter. With
     * `integrity` the browser runs nothing whose hash is another (rule 39). `done` is called with
     * true once it ran, and with false when it was not loaded.
     */
    loadScript: function (url, integrity, done) {
      var document = global.document
      try {
        var script = document.createElement('script')
        script.src = String(url)
        if (integrity) {
          script.integrity = String(integrity)
          script.crossOrigin = 'anonymous'
        }
        script.onload = function () {
          done(true)
        }
        script.onerror = function () {
          done(false)
        }
        ;(document.head || document.documentElement).appendChild(script)
      } catch (error) {
        done(false)
      }
    },

    /**
     * A hand-over of a whole layer of the view `key`. `json` holds `{ meta, node }`: the data of a
     * meta event in the wireframe format, and the layer's root wireframe. `slot` is the name of
     * the place of the HTML view that a layer above 0 is over. False when the layer has no place
     * in the recording yet: the guest is asked for it again when it has (`wanted`).
     */
    tree: function (key, number, json, slot) {
      var view = views.get(String(key))
      if (!view) return false
      var layer = view.layers.get(number)
      if (!layer) {
        layer = { converter: null, base: 0, rootId: 0, frame: 0, anchor: 0, scene: 0, style: '', slot: null, handed: false }
        view.layers.set(number, layer)
      }
      layer.slot = number > 0 ? String(slot) : null
      layer.handed = false
      if (!callback || refused || !guest.hasConverter()) return false
      try {
        var given = JSON.parse(json)
        if (number === 0) {
          layer.frame = baseFrames.get(String(key)) || 0
          if (!layer.frame) return false
        } else {
          var at = clips.get(layer.slot)
          if (!at) {
            // Flutter's elements are not where the plugin knows them (rule 58): the guest decides.
            return false
          }
          placeFrame(layer, number, at, given.node.width || 0, given.node.height || 0)
        }
        handOver(layer, number, given.meta, given.node)
        return true
      } catch (error) {
        layer.handed = false
        fail(error)
        return false
      }
    },

    /** The data of one incremental event of a layer, in the wireframe format: a UI change, a scroll or an input. */
    change: function (key, number, json) {
      var view = views.get(String(key))
      var layer = view && view.layers.get(number)
      if (!layer || !layer.handed || !callback) return
      try {
        send(layer, number, layer.converter.convert({ type: 3, timestamp: Date.now(), data: JSON.parse(json) }))
      } catch (error) {
        // A change that does not fit what was converted before: the whole layer is handed over again.
        layer.handed = false
        fail(error)
        ask()
      }
    },

    removeLayer: function (key, number) {
      var view = views.get(String(key))
      var layer = view && view.layers.get(number)
      if (!layer) return
      if (number > 0 && callback) removeFrame(layer)
      view.layers.delete(number)
    },

    /** True when the plugin knows where the HTML view of `slot` is in the recording (rule 58). */
    hasPlace: function (slot) {
      return clips.has(String(slot))
    },

    /**
     * Where the HTML view of `slot` stands, for a layer that waits for its place (rule 58):
     *   known    the plugin knows its place in the recording
     *   coming   Flutter shows it where the plugin looks, and rrweb has yet to record that
     *   hidden   the browser draws no frame of the page, so Flutter draws nothing
     *   none     the browser draws, and Flutter does not show it
     *   unknown  Flutter shows it somewhere the plugin does not look
     */
    place: function (slot) {
      slot = String(slot)
      if (clips.has(slot)) return 'known'
      var document = global.document
      if (!document || typeof document.querySelector !== 'function') return 'none'
      try {
        var content = document.querySelector('[slot="' + slot.replace(/[^0-9A-Za-z_-]/g, '') + '"]')
        var assigned = content && content.assignedSlot
        if (assigned) return typeof assigned.closest === 'function' && assigned.closest('flt-scene') ? 'coming' : 'unknown'
      } catch (error) {
        // A selector the page's document does not take.
      }
      // Flutter draws with the browser's frames. A page that is hidden, or a frame that is out
      // of sight, gets none, whatever the page is told: so the frames are counted themselves.
      var drawn = frames
      frames = 0
      if (!waitingFrame && typeof global.requestAnimationFrame === 'function') {
        waitingFrame = true
        global.requestAnimationFrame(function () {
          waitingFrame = false
          frames++
        })
      }
      return drawn > 0 && document.visibilityState !== 'hidden' ? 'none' : 'hidden'
    },

    /**
     * An event beside the screen. With `convert`, `json` is an event in the wireframe format, such
     * as a screen change or an annotation, and the stream gains what the converter makes of it.
     * Without, it is rrweb's own event, such as a custom event or a Dart plugin's event.
     */
    event: function (key, json, convert) {
      if (!callback) return
      try {
        var event = JSON.parse(json)
        if (!convert) {
          put(event.type, event.data)
          return
        }
        var view = views.get(String(key))
        var layer = view && view.layers.get(0)
        var module = converter()
        var own = layer && layer.converter ? layer.converter : module ? new module.Converter() : null
        if (!own) return
        event.timestamp = Date.now()
        var converted = own.convert(event)
        for (var i = 0; i < converted.length; i++) {
          var type = converted[i].type
          // A screen is handed over as a layer, never as a snapshot here. And the meta event is
          // rrweb's (rule 21): rrweb's player starts from the last meta event before the time it
          // is sent to, and expects a full snapshot of the page right after it.
          if (type === 2 || type === 3 || type === 4) continue
          put(type, converted[i].data)
        }
      } catch (error) {
        fail(error)
      }
    },

    /**
     * Starts rrweb with the plugin, for a recording that Dart starts (rule 22). `options` are
     * rrweb's own; `emit` receives each event as JSON. Returns rrweb's function that stops it.
     */
    start: function (options, emit) {
      var record = findRecord()
      if (typeof record !== 'function') throw new Error('rrweb is not in the page')
      if (callback) throw new Error('rrweb already records this page')
      var own = Object.assign({}, options || {})
      own.plugins = [plugin].concat(own.plugins || [])
      own.blockSelector = own.blockSelector ? own.blockSelector + ', ' + BLOCK_SELECTOR : BLOCK_SELECTOR
      own.emit = function (event, isCheckout) {
        emit(JSON.stringify(event), isCheckout === true)
      }
      recordFunction = record
      return record(own)
    },

    /** A full snapshot of rrweb's, for a recording that Dart started. */
    takeFullSnapshot: function (isCheckout) {
      if (recordFunction && typeof recordFunction.takeFullSnapshot === 'function' && callback) {
        recordFunction.takeFullSnapshot(isCheckout === true)
      }
    },
  }

  function findRecord() {
    if (global.rrweb && typeof global.rrweb.record === 'function') return global.rrweb.record
    if (global.rrwebRecord && typeof global.rrwebRecord.record === 'function') return global.rrwebRecord.record
    if (typeof global.rrwebRecord === 'function') return global.rrwebRecord
    return null
  }

  // ---- the plugin ----------------------------------------------------------------------------

  var plugin = {
    name: NAME,
    // rrweb calls this once for the page and once more for every frame of the page's origin that
    // it observes, each time with a callback of its own that adds to the same stream, and it takes
    // its first full snapshot before the first call. So the first callback is kept, and nothing
    // that `hear` learned is forgotten here.
    observer: function (cb) {
      observed++
      if (!callback) {
        callback = cb
        refused = false
        tell('started')
      }
      var done = false
      return function () {
        if (done) return
        done = true
        observed--
        if (observed > 0) return
        callback = null
        recordFunction = null
        forgetPage()
        unblocked.clear()
        views.forEach(function (view) {
          view.layers.clear()
        })
        tell('stopped')
      }
    },
    // rrweb hands every event here before `emit`. The plugin's own event is replaced by the event
    // it carries, with the timestamp rrweb gave it, so the stream holds no event of the plugin's
    // name (rule 44). Every other event is returned as it is.
    eventProcessor: function (event) {
      if (event && event.type === 6 && event.data && event.data.plugin === NAME) {
        var carried = event.data.payload
        return Object.assign({}, carried, { timestamp: event.timestamp })
      }
      try {
        hear(event)
      } catch (error) {
        fail(error)
      }
      try {
        starTyped(event)
      } catch (error) {
        fail(error)
      }
      return event
    },
    options: {},
  }

  function rrmobileFlutter() {
    return plugin
  }
  rrmobileFlutter.pluginName = NAME
  rrmobileFlutter.version = VERSION
  rrmobileFlutter.blockSelector = BLOCK_SELECTOR
  rrmobileFlutter.guest = guest

  global.rrmobileFlutter = rrmobileFlutter
})(typeof globalThis !== 'undefined' ? globalThis : self)
