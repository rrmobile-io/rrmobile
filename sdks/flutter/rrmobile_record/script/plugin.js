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
  // name (rule 44). Every other event is returned as it is, but for what rules 17 and 59 keep
  // out of it.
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
      guardHtml(event)
    } catch (error) {
      fail(error)
      try {
        closeHtml(event)
      } catch (again) {
        fail(again)
      }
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
