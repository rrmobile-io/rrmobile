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
 * the field already holds. With `guardHtml` it is all the plugin changes in an event of rrweb's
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
