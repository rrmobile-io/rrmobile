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
