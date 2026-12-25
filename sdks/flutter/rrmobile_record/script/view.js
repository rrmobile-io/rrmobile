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
