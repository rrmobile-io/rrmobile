import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../event.dart';
import '../options.dart';
import 'differ.dart';
import 'host_calls.dart';
import 'layers.dart';
import 'pipeline.dart';
import 'recorder.dart';
import 'screen_reader.dart' show NativeView;
import 'web/web_port.dart';
import 'widget_scan.dart' show markerChanges;
import 'web/web_port_stub.dart'
    if (dart.library.js_interop) 'web/web_port_web.dart';
import 'wireframe.dart';

/// The Flutter recorder as the guest of rrweb, on the web
/// (specs/feature-specs/016-flutter-on-the-web.md).
///
/// rrweb owns the recording there: it records the page, makes every event, keeps the clock and
/// calls `emit`. This class joins it through the package's script. While rrweb records it has
/// the screen read as a recording made in Dart would, and hands over each layer whole once and
/// then only what changed. Nothing it hands over is unmasked (rule 3).
class WebGuest implements HostCalls {
  WebGuest._();

  static final WebGuest instance = WebGuest._();

  /// How often a layer above an HTML view that waits for its place in the recording is looked
  /// at again (rule 58). rrweb records a new element within the same task or the next.
  static const Duration placeWait = Duration(seconds: 1);

  /// How many looks in a row may find that Flutter does not show the HTML view at all, on a
  /// page that is not hidden, before the screen goes into one frame.
  static const int placeLooks = 5;

  /// How long `attach` waits for a recording with the plugin before it warns (rule 23).
  static const Duration attachWait = Duration(seconds: 5);

  /// The package's script in this page. Tests put a made-up one here.
  @visibleForTesting
  WebPort? port;
  bool _portMade = false;

  WebPort? get _port {
    if (port == null && !_portMade) {
      _portMade = true;
      port = createWebPort();
    }
    return port;
  }

  /// True in a browser, where rrweb is the recorder.
  static bool get supported => instance._port != null;

  bool _joined = false;
  int _generation = 0;

  /// The options of a recording that Dart started. Null after `attach`.
  RecordOptions? _own;
  AttachOptions? _attach;
  void Function(String json, bool isCheckout)? _emit;

  /// Stops rrweb, when Dart started it.
  void Function()? _stopRrweb;
  bool _connected = false;
  Object? _session;
  Timer? _warning;
  Timer? _placing;
  bool _refused = false;

  // What the guest holds of the screen, to answer from without a new reading (rule 8).
  String? _key;
  Map<int, int> _html = const <int, int>{};
  Map<String, Object?> Function()? _meta;
  Layers? _layers;

  /// The layers above 0 that have no place in the recording yet.
  final Set<int> _waiting = <int>{};
  int _unseen = 0;

  /// True once the screen went into one frame because a layer found no place (rule 58).
  bool _flat = false;

  /// The HTML views that rrweb was told to record, by Flutter's ID (rule 17).
  final Set<int> _open = <int>{};

  /// The HTML views in the frame Flutter drew before the last.
  Set<int> _shown = const <int>{};
  bool _armed = false;

  /// [markerChanges] at the last reading.
  int _markers = 0;

  /// The IDs of the HTML views in what Flutter last drew. A test gives its own.
  @visibleForTesting
  static Set<int> Function() shownHtml = _shownHtml;

  static Set<int> _shownHtml() {
    final Set<int> ids = <int>{};
    void visit(Layer? layer) {
      if (layer is PlatformViewLayer) {
        ids.add(layer.viewId);
      } else if (layer is ContainerLayer) {
        for (
          Layer? child = layer.firstChild;
          child != null;
          child = child.nextSibling
        ) {
          visit(child);
        }
      }
    }

    for (final RenderView view in RendererBinding.instance.renderViews) {
      // The layers Flutter handed to the engine with the frame.
      // ignore: invalid_use_of_protected_member
      visit(view.layer);
    }
    return ids;
  }

  /// True from `join` until `leave`.
  bool get joined => _joined;

  /// True while the Flutter view's part of a recording runs.
  bool get recording => _session != null;

  /// True when Dart started rrweb, so its events are the Dart uploader's to send (rule 34).
  bool get startedRrweb => _stopRrweb != null;

  /// Called when the Flutter screen's part of a recording begins.
  void Function()? onRecording;

  void _report(Object error) {
    final RecordErrorHandler? handler =
        _own?.errorHandler ?? _attach?.errorHandler;
    if (handler == null) {
      return;
    }
    try {
      handler(error);
    } catch (_) {
      // An error handler that throws has nowhere left to report to.
    }
  }

  /// Joins rrweb's recordings of this page, from now until [leave]. With [own] and [emit] Dart
  /// starts rrweb itself, with these options, and [emit] receives rrweb's events (rule 22).
  /// With [attach] the page started rrweb, or will (rule 23).
  ///
  /// [absent] is called when Dart was to start rrweb and a default script could not be loaded
  /// (rule 39): the caller makes the recording in Dart. That is one warning in the browser's
  /// log, and no error.
  ///
  /// Returns false, having reported why, when a recording made in Dart is active (rule 27).
  bool join({
    RecordOptions? own,
    AttachOptions? attach,
    void Function(String json, bool isCheckout)? emit,
    void Function()? absent,
  }) {
    if (_joined) {
      leave();
    }
    final WebPort? port = _port;
    _own = own;
    _attach = attach ?? const AttachOptions();
    _emit = emit;
    if (port == null) {
      return false;
    }
    if (Recorder.instance.isRecording) {
      _report(const RRMobileError('a recording is already active'));
      return false;
    }
    _joined = true;
    _refused = false;
    final int generation = ++_generation;
    final WebScripts scripts = own?.webScripts ?? _attach!.webScripts;
    port
        .load(scripts, record: own != null)
        .then(
          (WebLoad loaded) {
            if (generation != _generation) {
              return;
            }
            final String? problem = loaded.problem;
            if (problem != null) {
              // A script that could not be loaded, or a version the SDK cannot work with: the
              // Flutter view does not join (rule 41).
              _joined = false;
              if (loaded.absent && own != null && absent != null) {
                port.warn('rrmobile: $problem. The recording is made in Dart.');
                absent();
              } else {
                _report(RRMobileError(problem));
              }
              return;
            }
            _connect(port, starts: own != null);
          },
          onError: (Object error) {
            if (generation != _generation) {
              return;
            }
            _joined = false;
            _report(RRMobileError('the scripts could not be loaded', error));
          },
        );
    return true;
  }

  void _connect(WebPort port, {required bool starts}) {
    final bool recording = port.connect(
      WebPortListener(
        started: _begin,
        stopped: _stopped,
        wanted: _wanted,
        unblocked: _unblocked,
        failed: (String message) => _report(RRMobileError(message)),
      ),
    );
    _connected = true;
    if (!starts) {
      if (recording) {
        _begin();
      } else {
        _warning = Timer(attachWait, () {
          _warning = null;
          port.warn(
            'rrmobile: RRMobile.attach() found no rrweb recording that lists '
            'the plugin rrmobile/flutter@1. The Flutter screen is not recorded '
            'until one starts.',
          );
        });
      }
      return;
    }
    if (recording) {
      // The page records already: a second rrweb would record it twice (rule 37).
      _fail(port, const RRMobileError('rrweb already records this page'));
      return;
    }
    try {
      final RecordOptions own = _own!;
      final void Function(String json, bool isCheckout) emit = _emit!;
      // rrweb calls the plugin from inside this call, which begins the guest's part.
      _stopRrweb = port.start(
        jsonEncode(_rrwebOptions(own)),
        emit,
        own.errorHandler == null
            ? null
            : (String message) => _report(RRMobileError(message)),
      );
    } catch (error) {
      _fail(port, RRMobileError('rrweb did not start', error));
    }
  }

  void _fail(WebPort port, Object error) {
    _end();
    _joined = false;
    _generation++;
    if (_connected) {
      _connected = false;
      port.disconnect();
    }
    _report(error);
  }

  /// The options that mean the same for the page, for a recording Dart starts (rule 29). A
  /// selector, a keyword and a pattern of rrmobile's are not among them: rrweb's selectors are
  /// CSS and name HTML elements.
  static Map<String, Object?> _rrwebOptions(
    RecordOptions options,
  ) => <String, Object?>{
    'checkoutEveryNth': ?options.checkoutEveryNth,
    'checkoutEveryNms': ?options.checkoutEveryNms,
    'maskAllInputs': options.maskAllInputs,
    if (options.maskInputOptions.isNotEmpty)
      'maskInputOptions': <String, Object?>{
        for (final MapEntry<InputKind, bool> entry
            in options.maskInputOptions.entries)
          entry.key.key: entry.value,
      },
    'sampling': <String, Object?>{
      'scroll': options.sampling.scroll,
      'input': options.sampling.input == InputSampling.last ? 'last' : 'all',
    },
  };

  /// Leaves the recording. rrweb goes on when the page started it, and the Flutter view shows
  /// nothing in the recording from then on. rrweb stops when Dart started it (rule 26).
  void leave() {
    if (!_joined) {
      return;
    }
    _joined = false;
    _generation++;
    _warning?.cancel();
    _warning = null;
    _end();
    final void Function()? stop = _stopRrweb;
    _stopRrweb = null;
    final WebPort? port = this.port;
    if (stop != null) {
      try {
        stop();
      } catch (error) {
        _report(error);
      }
    }
    if (port != null && _connected) {
      _connected = false;
      port.disconnect();
    }
  }

  /// rrweb began to record with the plugin.
  void _begin() {
    _warning?.cancel();
    _warning = null;
    _end();
    if (!_joined || _refused) {
      return;
    }
    final AttachOptions attach = _attach ?? const AttachOptions();
    // With `attach` the page's options are rrweb's, which the plugin cannot read. The guest
    // reads with the options that are Dart functions, and the standard ones otherwise.
    final RecordOptions options =
        _own ??
        RecordOptions(
          plugins: attach.plugins,
          errorHandler: attach.errorHandler,
          maskInputFn: attach.maskInputFn,
          maskTextFn: attach.maskTextFn,
          transformImageUrlFn: attach.transformImageUrlFn,
        );
    _session = Recorder.instance.startGuest(
      options,
      idBase: 0,
      tree: (Node root, String toolkit) => _tree(root),
      change: _change,
      // rrweb records the HTML inside a Flutter screen itself (rule 15).
      // Its marks are put in `_before`.
      natives: (List<NativeView> views) {},
      plugin: (String name, Object? payload) => _event(
        Pipeline.eventPlugin,
        <String, Object?>{'plugin': name, 'payload': payload},
        convert: false,
      ),
      failed: leave,
      report: _report,
      before: _before,
      reading: _reading,
    );
    if (_session == null) {
      return;
    }
    try {
      onRecording?.call();
    } catch (_) {
      // The listener is the uploader's own, and must not end the recording.
    }
    Recorder.instance.announceScreenName();
    _shown = const <int>{};
    _arm();
  }

  // The HTML inside a Flutter screen.

  /// Waits for the end of the next frame Flutter draws, while the screen is read.
  void _arm() {
    if (_armed || _session == null) {
      return;
    }
    _armed = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _armed = false;
      if (_session == null) {
        return;
      }
      _arm();
      _frame();
    });
  }

  /// A frame was drawn. When it shows an HTML view that the frame before did not, the screen
  /// is read now, whatever `sampling.mutation` says: Flutter puts the view's element into the
  /// page with this frame and rrweb reads it right after, so what the markers say of it has to
  /// be on it by then (rule 17). So it is when the app turned a marker on or off while an HTML
  /// view is shown: rrweb records what changes in that view without waiting for a reading.
  void _frame() {
    final Set<int> shown = shownHtml();
    final bool fresh = shown.any((int id) => !_shown.contains(id));
    _shown = shown;
    if (shown.isEmpty) {
      // No view that a marker could close. One that is shown later is read in its first frame.
      _markers = markerChanges;
      return;
    }
    if (fresh || _markers != markerChanges) {
      Recorder.instance.readNow(_session);
    }
  }

  /// Says of each HTML view the reading found what the markers around it ask of rrweb, and
  /// takes the word back from a view that Flutter drew and the reading did not find: it is
  /// inside a blocked widget, which the reading does not look into. A view on a screen that
  /// Flutter does not draw now keeps what was said of it.
  void _mark(WebPort port, List<NativeView> views) {
    _markers = markerChanges;
    final Set<int> found = <int>{};
    for (final NativeView view in views) {
      found.add(view.viewId);
      _open.add(view.viewId);
      port.markHtml(
        view.viewId,
        open: true,
        mask: view.mask ?? false,
        ignore: view.ignore,
      );
    }
    // This reading has seen every view Flutter draws now.
    final Set<int> shown = shownHtml();
    _shown = shown;
    for (final int id in _open.toList()) {
      if (!found.contains(id) && shown.contains(id)) {
        _close(port, id);
      }
    }
  }

  void _close(WebPort port, int id) {
    _open.remove(id);
    port.markHtml(id, open: false, mask: false, ignore: false);
  }

  /// rrweb stopped. The guest stays joined, for the recording the page starts next.
  void _stopped() {
    _end();
    // The page's next recording may give the selector.
    _refused = false;
    if (_stopRrweb != null) {
      // Dart started it, and something else stopped it: there is nothing left to join.
      _stopRrweb = null;
      _joined = false;
      _generation++;
    }
  }

  void _end() {
    _placing?.cancel();
    _placing = null;
    final Object? session = _session;
    _session = null;
    if (session != null) {
      Recorder.instance.stop(session);
    }
    final String? key = _key;
    final WebPort? port = this.port;
    if (key != null && port != null) {
      // The view's frame leaves the page, and with it what a replay showed there.
      port.removeView(key);
    }
    if (port != null) {
      // Nobody reads the markers from here on: rrweb records no HTML view until somebody does.
      for (final int id in _open.toList()) {
        _close(port, id);
      }
    }
    _open.clear();
    _shown = const <int>{};
    _key = null;
    _layers = null;
    _meta = null;
    _html = const <int, int>{};
    _waiting.clear();
    _unseen = 0;
    _flat = false;
  }

  // What the recorder hands over.

  /// Before anything of a reading is handed over: which view was read, which of its wireframes
  /// stand for HTML, and what a meta event would say.
  void _before(
    int viewId,
    List<NativeView> views,
    Map<String, Object?> Function() meta,
  ) {
    final WebPort? port = this.port;
    if (port == null) {
      return;
    }
    final String key = '$viewId';
    if (key != _key) {
      final String? old = _key;
      if (old != null) {
        port.removeView(old);
      }
      _key = key;
      _layers = null;
      _waiting.clear();
      port.addView(key);
    }
    _meta = meta;
    _html = <int, int>{
      for (final NativeView view in views) view.id: view.viewId,
    };
    _mark(port, views);
  }

  Layers _split(Node root) =>
      _flat ? Layers.single(root) : Layers.split(root, _html);

  /// The whole screen: at the start, and when the host or the app asks for it again.
  void _tree(Node root) {
    final WebPort? port = this.port;
    final String? key = _key;
    if (port == null || key == null) {
      return;
    }
    final Layers? before = _layers;
    final Layers now = _split(root);
    _layers = now;
    if (before != null) {
      for (final int layer in before.trees.keys) {
        if (!now.trees.containsKey(layer)) {
          _remove(port, key, layer);
        }
      }
    }
    for (final int layer in now.trees.keys) {
      _hand(port, key, now, layer);
    }
  }

  /// A reading after the first, before the pipeline hands over what changed. A screen in one
  /// layer is the pipeline's to hand over (rule 50). A screen with HTML in it is compared layer
  /// by layer here (rule 57).
  bool _reading(Node old, Node now) {
    final WebPort? port = this.port;
    final String? key = _key;
    if (port == null || key == null) {
      return false;
    }
    final Layers before = _layers ?? Layers.single(old);
    final Layers after = _split(now);
    _layers = after;
    if (before.isSingle && after.isSingle) {
      return false;
    }
    for (final int layer in before.trees.keys) {
      if (!after.trees.containsKey(layer)) {
        _remove(port, key, layer);
      }
    }
    for (final int layer in after.trees.keys) {
      final Node? was = before.trees[layer];
      if (was == null ||
          _waiting.contains(layer) ||
          before.over[layer] != after.over[layer]) {
        // A new layer, one that has no place yet, or one that is over another HTML view now.
        _hand(port, key, after, layer);
        continue;
      }
      final Changes changes = Differ.diff(was, after.trees[layer]!);
      if (changes.hasMutation) {
        port.change(key, layer, jsonEncode(changes.mutation()));
      }
    }
    return true;
  }

  void _remove(WebPort port, String key, int layer) {
    _waiting.remove(layer);
    port.removeLayer(key, layer);
  }

  /// Hands over one layer whole.
  void _hand(WebPort port, String key, Layers layers, int layer) {
    final Node? tree = layers.trees[layer];
    final Map<String, Object?> Function()? meta = _meta;
    if (tree == null || meta == null) {
      return;
    }
    final int? html = layers.over[layer];
    bool placed = false;
    try {
      placed = port.tree(
        key,
        layer,
        jsonEncode(<String, Object?>{'meta': meta(), 'node': tree.toMap()}),
        // The name Flutter gives the place of an HTML view in the page (rule 55).
        html == null ? null : 'flt-pv-slot-$html',
      );
    } catch (error) {
      _report(error);
    }
    if (layer == 0) {
      return;
    }
    if (placed) {
      _waiting.remove(layer);
      if (_waiting.isEmpty) {
        _placing?.cancel();
        _placing = null;
      }
    } else {
      // rrweb records the HTML view's element a moment after Flutter put it in the page, and
      // the script asks for the layer then. A place that does not come is rule 58's.
      _waiting.add(layer);
      _placing ??= Timer(placeWait, _look);
    }
  }

  /// Looks at the layers that still wait for their place. A hidden page is waited for: Flutter
  /// draws nothing there, so the HTML view's element comes when the page is shown.
  void _look() {
    _placing = null;
    final WebPort? port = this.port;
    final String? key = _key;
    final Layers? layers = _layers;
    if (_waiting.isEmpty || port == null || key == null || layers == null) {
      return;
    }
    bool lost = false;
    bool unseen = false;
    for (final int layer in _waiting.toList()) {
      final int? html = layers.over[layer];
      if (html == null) {
        _waiting.remove(layer);
        continue;
      }
      switch (port.place('flt-pv-slot-$html')) {
        case WebPlace.known:
          _hand(port, key, layers, layer);
        case WebPlace.coming || WebPlace.hidden:
          break;
        case WebPlace.none:
          unseen = true;
        case WebPlace.unknown:
          lost = true;
      }
    }
    _unseen = unseen ? _unseen + 1 : 0;
    if (lost || _unseen >= placeLooks) {
      _flatten(port, key, layers);
    } else if (_waiting.isNotEmpty) {
      _placing ??= Timer(placeWait, _look);
    }
  }

  /// Flutter's elements are not where the plugin knows them: the whole screen is layer 0, in
  /// one frame, and the HTML is shown over everything Flutter drew (rule 58).
  void _flatten(WebPort port, String key, Layers layers) {
    _placing?.cancel();
    _placing = null;
    _unseen = 0;
    _flat = true;
    for (final int layer in layers.trees.keys) {
      if (layer > 0) {
        port.removeLayer(key, layer);
      }
    }
    _waiting.clear();
    _layers = null;
    _report(
      const RRMobileError(
        'the HTML inside the Flutter screen was not found in the page: what '
        'Flutter draws over it is shown under it in the recording',
      ),
    );
    // The next reading hands over the whole screen as one layer.
    Recorder.instance.guestTreeWanted();
  }

  /// The data of one incremental event that the pipeline made of a reading.
  void _change(Map<String, Object?> data) {
    final WebPort? port = this.port;
    final String? key = _key;
    final Layers? layers = _layers;
    if (port == null || key == null || layers == null) {
      return;
    }
    final Object? source = data['source'];
    final Object? id = data['id'];
    switch (source) {
      case Pipeline.sourceMutation:
        // Only a screen in one layer comes here (see [_reading]).
        port.change(key, 0, jsonEncode(data));
      case Pipeline.sourceScroll:
        if (id is int) {
          // A wireframe that only holds something of a layer scrolls there too (rule 53).
          final String json = jsonEncode(data);
          for (final int layer in layers.holding(id)) {
            port.change(key, layer, json);
          }
        }
      case Pipeline.sourceInput:
        if (id is int) {
          port.change(key, layers.layerOf(id), jsonEncode(data));
        }
      case Pipeline.sourceInteraction:
        // Which field has the focus is the guest's to say. The mouse and the touches are
        // rrweb's (rules 19 and 20).
        final Object? type = data['type'];
        if (id is int &&
            (type == TouchInteraction.focus.number ||
                type == TouchInteraction.blur.number)) {
          port.change(key, layers.layerOf(id), jsonEncode(data));
        }
    }
  }

  // What the script asks for.

  /// A replay is missing layers: after a full snapshot of rrweb's, or when an element came into
  /// the page. Answered from what the guest holds, without a new reading (rule 8).
  void _wanted(String key, List<int>? wanted) {
    final WebPort? port = this.port;
    final Layers? layers = _layers;
    if (port == null || layers == null || key != _key) {
      return;
    }
    for (final int layer in wanted ?? layers.trees.keys.toList()) {
      if (layers.trees.containsKey(layer)) {
        _hand(port, key, layers, layer);
      }
    }
  }

  /// rrweb recorded an element of Flutter's own without blocking it: the guest leaves, and
  /// says which option the page's `record` call needs (rule 62).
  void _unblocked(List<String> tags) {
    if (_refused) {
      return;
    }
    _refused = true;
    final WebPort? port = this.port;
    port?.warn(
      'rrmobile: rrweb records Flutter\'s own elements (${tags.join(', ')}) '
      'without blocking them, so the Flutter screen is left out. Give rrweb '
      'the selector in its record call: '
      'blockSelector: rrmobileFlutter.blockSelector',
    );
    _report(
      RRMobileError(
        'rrweb records Flutter\'s own elements without blocking them: '
        '${tags.join(', ')}',
      ),
    );
    _end();
  }

  // The calls that are rrweb's on the web (rules 32 and 33).

  void _event(int type, Map<String, Object?> data, {required bool convert}) {
    final WebPort? port = this.port;
    // A Dart plugin may observe something while its recording still begins.
    if (port == null || !_joined || !port.recording) {
      return;
    }
    try {
      port.event(
        _key ?? '',
        jsonEncode(<String, Object?>{'type': type, 'data': data}),
        convert: convert,
      );
    } catch (error) {
      // A payload that is not JSON.
      _report(error);
    }
  }

  /// Adds nothing on the web yet. A screen change is a meta event with the screen's name and
  /// then a full snapshot (specs/format/index.md), and rrweb's player starts from the last meta
  /// event before the time it is sent to: a meta event that no snapshot of the page follows
  /// leaves its replay empty. What a screen's name becomes in rrweb's stream is an open
  /// question (specs/open-questions.md).
  @override
  void setScreenName(String name) {}

  @override
  void addCustomEvent(String tag, Object? payload) => _event(
    Pipeline.eventCustom,
    <String, Object?>{'tag': tag, 'payload': payload},
    convert: false,
  );

  @override
  void addAnnotation(RRAnnotation annotation) => _event(
    Pipeline.eventAnnotation,
    <String, Object?>{'type': annotation.type, 'text': ?annotation.text},
    convert: true,
  );

  /// rrweb's own full snapshot when Dart started rrweb. With `attach` the recording is the
  /// page's: the guest hands over its whole subtree again, and no snapshot of the page is taken.
  @override
  void takeFullSnapshot({required bool isCheckout}) {
    if (_session == null) {
      return;
    }
    if (_stopRrweb != null) {
      port?.takeFullSnapshot(isCheckout);
    } else {
      Recorder.instance.guestTreeWanted();
    }
  }

  /// Forgets everything, for tests.
  @visibleForTesting
  void reset() {
    leave();
    _end();
    _joined = false;
    _generation++;
    _own = null;
    _attach = null;
    _emit = null;
    _stopRrweb = null;
    _connected = false;
    _refused = false;
    port = null;
    _portMade = false;
    onRecording = null;
  }
}
