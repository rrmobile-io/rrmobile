import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../options.dart';
import '../recorder/checked_options.dart';
import '../recorder/pipeline.dart';
import '../recorder/recorder.dart';
import '../screen/reading.dart';
import '../tree/wireframe.dart';
import 'html_views.dart';
import 'layer_handover.dart';
import 'rrweb_calls.dart';
import 'rrweb_options.dart';
import 'web_port.dart';
import 'web_port_stub.dart' if (dart.library.js_interop) 'web_port_web.dart';

/// The Flutter recorder as the guest of rrweb, on the web
/// (specs/feature-specs/016-flutter-on-the-web.md).
///
/// rrweb owns the recording there: it records the page, makes every event, keeps the clock and
/// calls `emit`. This class joins it through the package's script. While rrweb records it has
/// the screen read as a recording made in Dart would, and hands over each layer whole once and
/// then only what changed. Nothing it hands over is unmasked (rule 3).
class WebGuest {
  WebGuest._();

  static final WebGuest instance = WebGuest._();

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
  bool _refused = false;

  late final LayerHandover _handover = LayerHandover(() => port, _report);

  /// The app's calls, which are rrweb's while the Flutter view has joined it.
  late final RrwebCalls calls = RrwebCalls(
    this,
    port: () => port,
    view: () => _handover.key,
    report: _report,
  );
  late final HtmlViews _html = HtmlViews(
    recording: () => _session != null,
    read: () => Recorder.instance.readNow(_session),
  );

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
    if (own != null) {
      _own = checkedOptions(own, _report);
    }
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
        wanted: _handover.wanted,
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
        jsonEncode(rrwebOptions(own)),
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
      tree: (Node root, String toolkit) => _handover.tree(root),
      change: _handover.change,
      // rrweb records the HTML inside a Flutter screen itself (rule 15).
      // Its marks are put in `_before`.
      natives: (List<NativeView> views) {},
      plugin: (String name, Object? payload) => calls.event(
        Pipeline.eventPlugin,
        <String, Object?>{'plugin': name, 'payload': payload},
        convert: false,
      ),
      failed: leave,
      report: _report,
      before: _before,
      reading: _handover.reading,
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
    _html.begin();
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
    _handover.stopLooking();
    final Object? session = _session;
    _session = null;
    if (session != null) {
      Recorder.instance.stop(session);
    }
    final WebPort? port = this.port;
    _handover.removeView(port);
    _html.end(port);
    _handover.clear();
  }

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
    _handover.before(port, viewId, views, meta);
    _html.mark(port, views);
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
