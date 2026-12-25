import 'dart:js_interop';

import 'page.dart';

/// Flutter's own elements that hold what the guest records already, or what must not be
/// recorded: its canvases, the input it types into, and what it writes for accessibility
/// (specs/feature-specs/016-flutter-on-the-web.md, rule 9).
const String _own =
    'flt-canvas-container, flt-text-editing-host, flt-semantics-host, '
    'flt-announcement-host';

/// What Flutter types into. Its value is what the user typed, as it is.
const String _typed =
    'flt-text-editing-host input, flt-text-editing-host textarea';

/// The element whose shadow tree holds Flutter's canvases.
const String _pane = 'flt-glass-pane';

const String _watched = 'data-rrmobile-watched';

bool _marking = false;

/// Keeps Flutter's own elements out of what rrweb records, from the moment the engine starts
/// and for as long as the page lives, whether or not the app ever records (rules 11 and 59).
///
/// Each gets the class that rrweb blocks by default, `rr-block`. Each input and text area that
/// Flutter types into also gets `data-rr-is-password`, which rrweb reads as a password field
/// whatever the page named its classes, and so records as stars.
void markFlutterElements() {
  if (_marking) {
    return;
  }
  final PageDocument? document = pageDocument;
  if (document == null) {
    return;
  }
  _marking = true;
  try {
    _watch(document);
    _markInside(document.querySelectorAll('$_own, $_typed, $_pane'));
  } catch (_) {
    // A page without a document to watch, such as a worker.
    _marking = false;
  }
}

final JSObject _options =
    <String, Object?>{'childList': true, 'subtree': true}.jsify()! as JSObject;

/// Marks what is added under [root], the page or the shadow tree of a Flutter view.
void _watch(JSObject root) {
  PageObserver(
    ((JSArray<PageRecord> records, [JSAny? observer]) {
      final List<PageRecord> all = records.toDart;
      for (final PageRecord record in all) {
        final PageNodes added = record.addedNodes;
        for (int i = 0; i < added.length; i++) {
          final PageElement? node = added.item(i);
          if (node != null && node.nodeType == 1) {
            _mark(node);
            _markInside(node.querySelectorAll('$_own, $_typed, $_pane'));
          }
        }
      }
    }).toJS,
  ).observe(root, _options);
}

void _markInside(PageNodes found) {
  for (int i = 0; i < found.length; i++) {
    final PageElement? element = found.item(i);
    if (element != null) {
      _mark(element);
    }
  }
}

void _mark(PageElement element) {
  final String? tag = element.localName;
  switch (tag) {
    case 'flt-canvas-container' ||
        'flt-text-editing-host' ||
        'flt-semantics-host' ||
        'flt-announcement-host':
      if (!element.classList.contains('rr-block')) {
        element.classList.add('rr-block');
      }
    case 'input' || 'textarea':
      if (element.closest('flt-text-editing-host') != null &&
          !element.hasAttribute('data-rr-is-password')) {
        element.setAttribute('data-rr-is-password', 'true');
      }
    case _pane:
      // Flutter's canvases are in the pane's shadow tree, which the page's own observer
      // does not see into.
      final PageElement? shadow = element.shadowRoot;
      if (shadow != null && !element.hasAttribute(_watched)) {
        element.setAttribute(_watched, '');
        _watch(shadow);
        _markInside(shadow.querySelectorAll(_own));
      }
  }
}
