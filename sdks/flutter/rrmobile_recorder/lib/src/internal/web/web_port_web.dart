import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import '../../options.dart';
import 'web_port.dart';

/// The package's script in this page.
WebPort? createWebPort() => _BrowserPort();

// ---- the page ----------------------------------------------------------------------------------

@JS('rrmobileFlutter')
external _Script? get _script;

@JS('document')
external _Document? get _document;

@JS('JSON.parse')
external JSAny? _parse(String text);

@JS('console.warn')
external void _warn(String message);

extension type _Script._(JSObject _) implements JSObject {
  external _GuestApi? get guest;
}

/// `rrmobileFlutter.guest` of `assets/rrmobile_flutter.js`.
extension type _GuestApi._(JSObject _) implements JSObject {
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

extension type _Document._(JSObject _) implements JSObject {
  external _Element createElement(String tag);
  external _Element? get head;
  external _Element? get documentElement;
  external _NodeList querySelectorAll(String selector);
}

extension type _NodeList._(JSObject _) implements JSObject {
  external int get length;
  external _Element? item(int index);
}

extension type _ClassList._(JSObject _) implements JSObject {
  external void add(String name);
  external bool contains(String name);
}

extension type _Element._(JSObject _) implements JSObject {
  external int get nodeType;
  external String? get localName;
  external _ClassList get classList;
  external _Element? get shadowRoot;
  external _Element? closest(String selector);
  external _NodeList querySelectorAll(String selector);
  external bool hasAttribute(String name);
  external String? getAttribute(String name);
  external void setAttribute(String name, String value);
  external void removeAttribute(String name);
  external _Element? get parentElement;
  external void appendChild(JSObject child);
  external set src(String value);
  external set onload(JSFunction? value);
  external set onerror(JSFunction? value);
}

extension type _Record._(JSObject _) implements JSObject {
  external _NodeList get addedNodes;
}

@JS('MutationObserver')
extension type _MutationObserver._(JSObject _) implements JSObject {
  external factory _MutationObserver(JSFunction callback);
  external void observe(JSObject target, JSObject options);
}

// ---- Flutter's own elements ----------------------------------------------------------------------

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
  final _Document? document = _document;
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
  _MutationObserver(
    ((JSArray<_Record> records, [JSAny? observer]) {
      final List<_Record> all = records.toDart;
      for (final _Record record in all) {
        final _NodeList added = record.addedNodes;
        for (int i = 0; i < added.length; i++) {
          final _Element? node = added.item(i);
          if (node != null && node.nodeType == 1) {
            _mark(node);
            _markInside(node.querySelectorAll('$_own, $_typed, $_pane'));
          }
        }
      }
    }).toJS,
  ).observe(root, _options);
}

void _markInside(_NodeList found) {
  for (int i = 0; i < found.length; i++) {
    final _Element? element = found.item(i);
    if (element != null) {
      _mark(element);
    }
  }
}

void _mark(_Element element) {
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
      final _Element? shadow = element.shadowRoot;
      if (shadow != null && !element.hasAttribute(_watched)) {
        element.setAttribute(_watched, '');
        _watch(shadow);
        _markInside(shadow.querySelectorAll(_own));
      }
  }
}

// ---- the script ---------------------------------------------------------------------------------

class _BrowserPort implements WebPort {
  _GuestApi? get _guest => _script?.guest;

  _GuestApi get _api {
    final _GuestApi? guest = _guest;
    if (guest == null) {
      throw StateError('the script rrmobile_flutter.js is not in the page');
    }
    return guest;
  }

  Future<bool> _add(String url, String? integrity) {
    final Completer<bool> done = Completer<bool>();
    try {
      final _Document document = _document!;
      final _Element script = document.createElement('script');
      if (integrity != null) {
        script.setAttribute('integrity', integrity);
        script.setAttribute('crossorigin', 'anonymous');
      }
      script.onload = (([JSAny? event]) {
        if (!done.isCompleted) {
          done.complete(true);
        }
      }).toJS;
      script.onerror = (([JSAny? event]) {
        if (!done.isCompleted) {
          done.complete(false);
        }
      }).toJS;
      script.src = url;
      (document.head ?? document.documentElement!).appendChild(script);
    } catch (_) {
      // The page's content security policy forbids it.
      if (!done.isCompleted) {
        done.complete(false);
      }
    }
    return done.future;
  }

  /// One of the two scripts that are not the SDK's, found in the order of rule 39.
  Future<WebLoad> _other(
    String name,
    WebScript? named,
    bool Function() present, {
    required bool anyNamed,
  }) async {
    if (named != null) {
      if (named.url.isEmpty || named.integrity.isEmpty) {
        return WebLoad.failed(
          '$name is named in the options without an address or without its '
          'integrity hash',
        );
      }
      if (!await _add(named.url, named.integrity)) {
        return WebLoad.failed(
          '$name could not be loaded from the address in the options',
        );
      }
      return present()
          ? const WebLoad.ok()
          : WebLoad.failed(
              'the script at the address in the options is not $name, or is a '
              'version this package cannot work with',
            );
    }
    if (present()) {
      return const WebLoad.ok();
    }
    // This version of the package ships no copy of it yet.
    final String problem =
        '$name is not in the page: add its script to the page, or name it in '
        'the options';
    return anyNamed ? WebLoad.failed(problem) : WebLoad.absent(problem);
  }

  @override
  Future<WebLoad> load(WebScripts scripts, {required bool record}) async {
    if (_document == null) {
      return const WebLoad.failed('this is not a page');
    }
    if (_guest == null) {
      // The page did not load the SDK's script itself: the copy in the app's assets.
      final String url = ui_web.assetManager.getAssetUrl(
        'packages/rrmobile_recorder/assets/rrmobile_flutter.js',
      );
      if (!await _add(url, null) || _guest == null) {
        return const WebLoad.failed(
          'the script rrmobile_flutter.js could not be loaded from the app\'s '
          'assets',
        );
      }
    }
    final _GuestApi guest = _api;
    final bool anyNamed =
        (record && scripts.rrweb != null) || scripts.converter != null;
    if (record) {
      final WebLoad rrweb = await _other(
        'rrweb\'s recorder',
        scripts.rrweb,
        () => guest.hasRecord(),
        anyNamed: anyNamed,
      );
      if (rrweb.problem != null) {
        return rrweb;
      }
    }
    return _other(
      'the converter',
      scripts.converter,
      () => guest.hasConverter(),
      anyNamed: anyNamed,
    );
  }

  @override
  bool connect(WebPortListener listener) {
    final JSObject dart = JSObject();
    dart['started'] = (([JSAny? a, JSAny? b]) => listener.started()).toJS;
    dart['stopped'] = (([JSAny? a, JSAny? b]) => listener.stopped()).toJS;
    dart['wanted'] = (([JSAny? key, JSAny? layers]) {
      if (key.isA<JSString>()) {
        listener.wanted(
          (key! as JSString).toDart,
          layers.isA<JSString>()
              ? _numbers((layers! as JSString).toDart)
              : null,
        );
      }
    }).toJS;
    dart['unblocked'] = (([JSAny? tags, JSAny? b]) {
      listener.unblocked(<String>[
        if (tags.isA<JSString>())
          for (final Object? tag in _list((tags! as JSString).toDart))
            if (tag is String) tag,
      ]);
    }).toJS;
    dart['failed'] = (([JSAny? message, JSAny? b]) {
      listener.failed(
        message.isA<JSString>() ? (message! as JSString).toDart : 'failed',
      );
    }).toJS;
    return _api.connect(dart);
  }

  static List<Object?> _list(String json) {
    try {
      final Object? decoded = jsonDecode(json);
      return decoded is List ? decoded : const <Object?>[];
    } catch (_) {
      return const <Object?>[];
    }
  }

  static List<int> _numbers(String json) => <int>[
    for (final Object? number in _list(json))
      if (number is num) number.toInt(),
  ];

  @override
  void disconnect() {
    _guest?.connect(null);
  }

  @override
  bool get recording => _guest?.isRecording() ?? false;

  @override
  void addView(String key) => _guest?.addView(key);

  @override
  void removeView(String key) => _guest?.removeView(key);

  @override
  bool tree(String key, int layer, String json, String? slot) =>
      _guest?.tree(key, layer, json, slot) ?? false;

  @override
  void change(String key, int layer, String json) =>
      _guest?.change(key, layer, json);

  @override
  void removeLayer(String key, int layer) => _guest?.removeLayer(key, layer);

  @override
  WebPlace place(String slot) => switch (_guest?.place(slot)) {
    'known' => WebPlace.known,
    'coming' => WebPlace.coming,
    'hidden' => WebPlace.hidden,
    'unknown' => WebPlace.unknown,
    _ => WebPlace.none,
  };

  @override
  void event(String key, String json, {required bool convert}) =>
      _guest?.event(key, json, convert);

  @override
  void Function() start(
    String options,
    void Function(String json, bool isCheckout) emit,
    void Function(String message)? error,
  ) {
    final JSObject given = (_parse(options) ?? JSObject()) as JSObject;
    if (error != null) {
      // rrweb throws what it is not told was handled. The recorder never throws into the app.
      given['errorHandler'] = (([JSAny? thrown]) {
        error(thrown == null ? 'rrweb failed' : thrown.toString());
        return true.toJS;
      }).toJS;
    }
    final JSFunction? stop = _api.start(
      given,
      (([JSAny? json, JSAny? isCheckout]) {
        if (json.isA<JSString>()) {
          emit(
            (json! as JSString).toDart,
            isCheckout.isA<JSBoolean>() && (isCheckout! as JSBoolean).toDart,
          );
        }
      }).toJS,
    );
    return () {
      stop?.callAsFunction();
    };
  }

  @override
  void takeFullSnapshot(bool isCheckout) =>
      _guest?.takeFullSnapshot(isCheckout);

  @override
  void markHtml(
    int viewId, {
    required bool open,
    required bool mask,
    required bool ignore,
  }) {
    final _Element? wrapper;
    try {
      // Flutter keeps the view's element in one of its own, `flt-platform-view`, from the
      // moment it makes the view, and puts that into the page with the first frame that shows
      // it.
      final Object view = ui_web.platformViewRegistry.getViewById(viewId);
      wrapper = _Element._(view as JSObject).parentElement;
    } catch (_) {
      // Flutter has let go of the view.
      return;
    }
    if (wrapper == null || wrapper.localName != 'flt-platform-view') {
      return;
    }
    // `closed` and not nothing: rrweb records no change of an element it blocks, and the
    // plugin has to hear that the view is no longer open.
    _say(wrapper, 'data-rrmobile-html', open ? 'open' : 'closed');
    _say(wrapper, 'data-rrmobile-mask', open && mask ? '' : null);
    _say(wrapper, 'data-rrmobile-ignore', open && ignore ? '' : null);
  }

  /// Sets or takes away one attribute, and changes nothing that is as asked already: rrweb
  /// records every change.
  static void _say(_Element element, String name, String? value) {
    if (element.getAttribute(name) == value) {
      return;
    }
    if (value == null) {
      element.removeAttribute(name);
    } else {
      element.setAttribute(name, value);
    }
  }

  @override
  void warn(String message) => _warn(message);
}
