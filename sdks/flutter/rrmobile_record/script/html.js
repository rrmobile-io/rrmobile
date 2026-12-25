// ---- the HTML inside a Flutter screen ------------------------------------------------------

function htmlWord(attributes) {
  var set = function (name) {
    return attributes[name] !== undefined && attributes[name] !== null
  }
  return { open: attributes[HTML_WORD] === 'open', mask: set(HTML_MASK), ignore: set(HTML_IGNORE), stale: false }
}

/** The HTML view that rrweb's node is inside, or undefined. */
function htmlOf(id) {
  var wrapper = insideHtml.get(id)
  return wrapper === undefined ? undefined : htmlViews.get(wrapper) || null
}

/** Whether the node is inside an HTML view that is not recorded now, or was itself taken out. */
function hidden(id) {
  if (leftOut.has(id)) return true
  var view = htmlOf(id)
  return view !== undefined && (!view || !view.open || view.stale)
}

/** A star for every character but the white space, as rrweb masks a text. */
function maskText(text) {
  return String(text).replace(/\S/g, '*')
}

function forgetInside(id) {
  insideHtml.delete(id)
  leftOut.delete(id)
  rawParents.delete(id)
  rawTexts.delete(id)
  valueIds.delete(id)
}

/** Takes a node and what is inside it out of the stream, and remembers that a replay lacks them. */
function leaveOut(node, wrapper) {
  if (!node) return
  insideHtml.set(node.id, wrapper)
  leftOut.add(node.id)
  var children = node.childNodes
  if (children) for (var i = 0; i < children.length; i++) leaveOut(children[i], wrapper)
}

/**
 * Walks a node that rrweb recorded. It learns each HTML view and what is inside it, takes out
 * what is inside a view that is not open, and puts stars for the texts and typed values inside
 * a masked one. `wrapper` is the node ID of the view's element that the node is inside, or 0;
 * `raw` says that the node's parent is a style or a script element.
 */
function guardNode(node, wrapper, raw) {
  if (!node) return
  var inside = wrapper
  var code = false
  if (inside) {
    var view = htmlViews.get(inside)
    insideHtml.set(node.id, inside)
    leftOut.delete(node.id)
    if (node.type === TEXT) {
      if (raw || node.isStyle) rawTexts.add(node.id)
      else if (view && view.mask && typeof node.textContent === 'string') node.textContent = maskText(node.textContent)
    } else if (node.type === ELEMENT) {
      var tag = node.tagName
      code = tag === 'style' || tag === 'script'
      if (code) rawParents.add(node.id)
      if (tag === 'input' || tag === 'textarea' || tag === 'select' || tag === 'option') {
        valueIds.add(node.id)
        if (view && view.mask && node.attributes && typeof node.attributes.value === 'string') {
          node.attributes.value = stars(node.attributes.value)
        }
      }
    }
  } else {
    if (insideHtml.has(node.id)) forgetInside(node.id)
    if (node.type === ELEMENT && node.tagName === HTML_VIEW) {
      var word = htmlWord(node.attributes || {})
      htmlViews.set(node.id, word)
      inside = node.id
      if (!word.open) {
        var kept = node.childNodes
        if (kept) for (var k = 0; k < kept.length; k++) leaveOut(kept[k], inside)
        node.childNodes = []
        return
      }
    }
  }
  var children = node.childNodes
  if (children) for (var i = 0; i < children.length; i++) guardNode(children[i], inside, code)
}

/** Asks rrweb for a full snapshot, not more than once a second: what is said of an HTML view changed. */
function wantSnapshot() {
  if (snapshotDue) return
  snapshotDue = true
  var wait = Math.max(0, snapshotAsked + 1000 - Date.now())
  global.setTimeout(function () {
    snapshotDue = false
    snapshotAsked = Date.now()
    var record = recordFunction || findRecord()
    try {
      if (callback && record && typeof record.takeFullSnapshot === 'function') record.takeFullSnapshot(false)
    } catch (error) {
      fail(error)
    }
  }, wait)
}

/** An event that changes nothing in a replay, in the place of one that must not be recorded. */
function nothing(event) {
  event.data = { source: 0, texts: [], attributes: [], removes: [], adds: [] }
}

function guardMutation(data) {
  // What is said of a view first: rrweb records the state of the page at the end of the change.
  var attributes = data.attributes || []
  for (var c = 0; c < attributes.length; c++) {
    var view = htmlViews.get(attributes[c].id)
    var changed = attributes[c].attributes
    if (!view || !changed) continue
    var now = {}
    now[HTML_WORD] = HTML_WORD in changed ? changed[HTML_WORD] : view.open ? 'open' : null
    now[HTML_MASK] = HTML_MASK in changed ? changed[HTML_MASK] : view.mask ? '' : null
    now[HTML_IGNORE] = HTML_IGNORE in changed ? changed[HTML_IGNORE] : view.ignore ? '' : null
    var word = htmlWord(now)
    view.ignore = word.ignore
    if (word.open !== view.open || word.mask !== view.mask) {
      // What a replay holds of the view is no longer what may be shown of it. The view is
      // left out from here on, until rrweb's next full snapshot records it as it is now.
      view.open = word.open
      view.mask = word.mask
      view.stale = true
      wantSnapshot()
    }
  }
  if (data.removes && data.removes.length) {
    data.removes = data.removes.filter(function (remove) {
      var id = remove.id
      var known = !leftOut.has(id)
      if (htmlViews.has(id)) {
        htmlViews.delete(id)
        insideHtml.forEach(function (wrapper, inner) {
          if (wrapper === id) forgetInside(inner)
        })
      } else if (insideHtml.has(id)) {
        forgetInside(id)
      }
      return known
    })
  }
  if (data.adds && data.adds.length) {
    data.adds = data.adds.filter(function (add) {
      var parent = add.parentId
      var wrapper = htmlViews.has(parent) ? parent : insideHtml.get(parent)
      if (wrapper === undefined) {
        guardNode(add.node, 0, false)
        return true
      }
      var view = htmlViews.get(wrapper)
      if (!view || !view.open || view.stale || leftOut.has(parent)) {
        leaveOut(add.node, wrapper)
        return false
      }
      guardNode(add.node, wrapper, rawParents.has(parent))
      // The node after it was taken out: a replay would wait for it.
      if (typeof add.nextId === 'number' && leftOut.has(add.nextId)) add.nextId = null
      return true
    })
  }
  if (data.texts && data.texts.length) {
    data.texts = data.texts.filter(function (text) {
      if (hidden(text.id)) return false
      var view = htmlOf(text.id)
      if (view && view.mask && !rawTexts.has(text.id) && typeof text.value === 'string') {
        text.value = maskText(text.value)
      }
      return true
    })
  }
  if (attributes.length) {
    data.attributes = attributes.filter(function (attribute) {
      if (hidden(attribute.id)) return false
      var view = htmlOf(attribute.id)
      var changed = attribute.attributes
      if (view && view.mask && valueIds.has(attribute.id) && changed && typeof changed.value === 'string') {
        changed.value = stars(changed.value)
      }
      return true
    })
  }
}

/**
 * Keeps out of rrweb's event what is inside an HTML view that the Dart guest has not opened,
 * and applies what the markers around an open one ask (rule 17): stars for the texts and typed
 * values of a masked view, and no typed value from an ignored one. rrweb records an HTML view
 * as the HTML it is, so this is where the markers of the Flutter screen around it take effect.
 */
function guardHtml(event) {
  if (!event || !event.data) return
  var data = event.data
  if (event.type === 2) {
    // `hear` forgot the page before this: the snapshot is read from nothing.
    htmlBroken = false
    guardNode(data.node, 0, false)
    return
  }
  if (event.type !== 3) return
  var source = data.source
  if (htmlBroken) {
    // Nothing that names a node is let through until rrweb's next full snapshot.
    if (source === 0 || source === 14 || typeof data.id === 'number') nothing(event)
    return
  }
  if (source === 0) {
    guardMutation(data)
    return
  }
  if (!insideHtml.size) return
  if (source === 1 || source === 6 || source === 12) {
    // Where the pointer is: over the view, and no longer over a node inside it.
    var positions = data.positions || []
    for (var p = 0; p < positions.length; p++) {
      if (hidden(positions[p].id)) positions[p].id = insideHtml.get(positions[p].id)
    }
    return
  }
  if (source === 14) {
    var ranges = data.ranges || []
    for (var r = 0; r < ranges.length; r++) {
      if (hidden(ranges[r].start) || hidden(ranges[r].end)) {
        nothing(event)
        return
      }
    }
    return
  }
  if (typeof data.id !== 'number') return
  if (hidden(data.id)) {
    nothing(event)
    return
  }
  if (source !== INPUT) return
  var view = htmlOf(data.id)
  if (!view) return
  if (view.ignore) nothing(event)
  else if (view.mask && typeof data.text === 'string') data.text = stars(data.text)
}

/** Takes what is inside every HTML view out of a node of rrweb's, whatever is said of the view. */
function emptyHtml(node) {
  if (!node) return
  if (node.type === ELEMENT && node.tagName === HTML_VIEW) {
    node.childNodes = []
    return
  }
  var children = node.childNodes
  if (children) for (var i = 0; i < children.length; i++) emptyHtml(children[i])
}

/**
 * `guardHtml` failed on an event. Nothing it could not check is recorded: the event leaves
 * with no HTML view's content in it, and so does every later one, until a full snapshot of
 * rrweb's is read without a failure. The plugin asks for one after a change it could not read,
 * and not after a snapshot it could not read, so a failure that repeats asks only once.
 */
function closeHtml(event) {
  htmlBroken = true
  if (!event || !event.data) return
  if (event.type === 3) {
    nothing(event)
    wantSnapshot()
    return
  }
  if (event.type !== 2) return
  try {
    emptyHtml(event.data.node)
  } catch (error) {
    if (event.data.node) event.data.node.childNodes = []
  }
}
