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
  htmlViews.clear()
  insideHtml.clear()
  leftOut.clear()
  rawParents.clear()
  rawTexts.clear()
  valueIds.clear()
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
// `guardHtml` and `starTyped`, which follow it for each event, do.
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
