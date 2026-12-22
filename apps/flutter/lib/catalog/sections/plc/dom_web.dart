import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// On the web, a DOM element made by HtmlElementView.fromTagName is set up through JS interop,
// so the app needs no package of its own for it.

/// Sets attributes and the inner HTML of a DOM element.
void setUpElement(
  Object element, {
  Map<String, String> attributes = const <String, String>{},
  String? innerHtml,
}) {
  final node = element as JSObject;
  for (final attribute in attributes.entries) {
    node.callMethod<JSAny?>(
      'setAttribute'.toJS,
      attribute.key.toJS,
      attribute.value.toJS,
    );
  }
  if (innerHtml != null) {
    node.setProperty('innerHTML'.toJS, innerHtml.toJS);
  }
}
