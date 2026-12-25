import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui_web' as ui_web;

import '../../options.dart';
import 'page.dart';
import 'web_port.dart';

/// The package's script in this page.
WebPort? createWebPort() => _BrowserPort();

class _BrowserPort implements WebPort {
  GuestApi? get _guest => pageScript?.guest;

  GuestApi get _api {
    final GuestApi? guest = _guest;
    if (guest == null) {
      throw StateError('the script rrmobile_flutter.js is not in the page');
    }
    return guest;
  }

  Future<bool> _add(String url, String? integrity) {
    final Completer<bool> done = Completer<bool>();
    try {
      final PageDocument document = pageDocument!;
      final PageElement script = document.createElement('script');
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

  @override
  Future<WebLoad> load(WebScripts scripts, {required bool record}) async {
    if (pageDocument == null) {
      return const WebLoad.failed('this is not a page');
    }
    if (_guest == null) {
      // The page did not load the SDK's script itself: the copy in the app's assets.
      final String url = ui_web.assetManager.getAssetUrl(
        'packages/rrmobile_record/assets/rrmobile_flutter.js',
      );
      if (!await _add(url, null) || _guest == null) {
        return const WebLoad.failed(
          'the script rrmobile_flutter.js could not be loaded from the app\'s '
          'assets',
        );
      }
    }
    final GuestApi guest = _api;
    return loadScripts(<ScriptSource>[
      if (record)
        ScriptSource(
          name: 'rrweb\'s recorder',
          named: scripts.rrweb,
          fallback: DefaultScripts.rrweb,
          present: () => guest.hasRecord(),
        ),
      ScriptSource(
        name: 'the converter',
        named: scripts.converter,
        fallback: DefaultScripts.converter,
        present: () => guest.hasConverter(),
      ),
    ], _add);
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
    final JSObject given = (parseJson(options) ?? JSObject()) as JSObject;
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
    final PageElement? wrapper;
    try {
      // Flutter keeps the view's element in one of its own, `flt-platform-view`, from the
      // moment it makes the view, and puts that into the page with the first frame that shows
      // it.
      final Object view = ui_web.platformViewRegistry.getViewById(viewId);
      wrapper = PageElement(view as JSObject).parentElement;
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
  static void _say(PageElement element, String name, String? value) {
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
  void warn(String message) => warnInConsole(message);
}
