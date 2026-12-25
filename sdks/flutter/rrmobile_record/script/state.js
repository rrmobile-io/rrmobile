var NAME = 'rrmobile/flutter@1'
var VERSION = '0.2.0'

// Flutter's own elements that hold what the guest records already, or what must not be
// recorded: its canvases, the input it types into, and what it writes for accessibility
// (rule 9).
var OWN = ['flt-canvas-container', 'flt-text-editing-host', 'flt-semantics-host', 'flt-announcement-host']
// An HTML view inside a Flutter screen, in Flutter's own element for it. The Dart guest says on
// that element what the markers around the view ask (rule 17): `open` once it has read them
// and none blocks the view, `closed` when one does later or the guest leaves. A view that
// nothing was said of yet is not recorded: rrweb blocks it where the page gives the selector,
// and the plugin takes it out of rrweb's events everywhere.
var HTML_VIEW = 'flt-platform-view'
var HTML_WORD = 'data-rrmobile-html'
var HTML_MASK = 'data-rrmobile-mask'
var HTML_IGNORE = 'data-rrmobile-ignore'
var BLOCK_SELECTOR = OWN.join(', ') + ', ' + HTML_VIEW + ':not([' + HTML_WORD + '])'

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
var htmlViews = new Map() // node ID of an HTML view's element -> { open, mask, ignore, stale }
var insideHtml = new Map() // node ID of a node inside one -> that element's node ID
var leftOut = new Set() // node IDs that were taken out of the stream: a replay does not know them
var rawParents = new Set() // node IDs of the style and script elements inside an HTML view
var rawTexts = new Set() // node IDs of their texts, which are code and not masked
var valueIds = new Set() // node IDs of the form controls inside an HTML view
var htmlBroken = false // an event could not be read: what is inside an HTML view is not known
var snapshotDue = false
var snapshotAsked = 0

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
