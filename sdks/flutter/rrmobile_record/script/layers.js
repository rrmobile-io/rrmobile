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
