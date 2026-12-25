import 'dart:js_interop';

// What the SDK uses of the page, of the browser and of its own script.

@JS('rrmobileFlutter')
external PageScript? get pageScript;

@JS('document')
external PageDocument? get pageDocument;

@JS('JSON.parse')
external JSAny? parseJson(String text);

@JS('console.warn')
external void warnInConsole(String message);

extension type PageScript._(JSObject _) implements JSObject {
  external GuestApi? get guest;
}

/// `rrmobileFlutter.guest` of `assets/rrmobile_flutter.js`.
extension type GuestApi._(JSObject _) implements JSObject {
  external bool connect(JSObject? listener);
  external bool isRecording();
  external bool hasConverter();
  external bool hasRecord();
  external void addView(String key);
  external void removeView(String key);
  external void loadScript(String url, String? integrity, JSFunction done);
  external bool tree(String key, int layer, String json, String? slot);
  external void change(String key, int layer, String json);
  external void removeLayer(String key, int layer);
  external String? place(String slot);
  external void event(String key, String json, bool convert);
  external JSFunction? start(JSObject options, JSFunction emit);
  external void takeFullSnapshot(bool isCheckout);
}

extension type PageDocument._(JSObject _) implements JSObject {
  external PageElement createElement(String tag);
  external PageElement? get head;
  external PageElement? get documentElement;
  external PageNodes querySelectorAll(String selector);
}

extension type PageNodes._(JSObject _) implements JSObject {
  external int get length;
  external PageElement? item(int index);
}

extension type PageClasses._(JSObject _) implements JSObject {
  external void add(String name);
  external bool contains(String name);
}

extension type PageElement(JSObject _) implements JSObject {
  external int get nodeType;
  external String? get localName;
  external PageClasses get classList;
  external PageElement? get shadowRoot;
  external PageElement? closest(String selector);
  external PageNodes querySelectorAll(String selector);
  external bool hasAttribute(String name);
  external String? getAttribute(String name);
  external void setAttribute(String name, String value);
  external void removeAttribute(String name);
  external PageElement? get parentElement;
  external void appendChild(JSObject child);
  external set src(String value);
  external set onload(JSFunction? value);
  external set onerror(JSFunction? value);
}

extension type PageRecord._(JSObject _) implements JSObject {
  external PageNodes get addedNodes;
}

@JS('MutationObserver')
extension type PageObserver._(JSObject _) implements JSObject {
  external factory PageObserver(JSFunction callback);
  external void observe(JSObject target, JSObject options);
}
