import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../event.dart';
import '../options.dart';
import '../rrmobile.dart' show RRMobile;
import 'affine.dart';
import 'guest.dart';
import 'host_calls.dart';
import 'icons.dart';
import 'ids.dart';
import 'os/os_io.dart' if (dart.library.js_interop) 'os/os_web.dart';
import 'pipeline.dart';
import 'privacy.dart';
import 'screen_reader.dart';
import 'web_guest.dart';
import 'wireframe.dart';

/// A position a moving pointer had, kept until the positions are sent together.
class _Position {
  _Position(this.x, this.y, this.id, this.at, this.pointerId);

  final double x;
  final double y;
  final int id;
  final int at;
  final int pointerId;
}

/// The recorder behind `RRMobile`: one for the process, with at most one recording at a time.
/// Everything runs on the root isolate (specs/platforms/flutter.md, One isolate).
class Recorder {
  Recorder._();

  static final Recorder instance = Recorder._();

  /// The time, in milliseconds since 1970. Tests put their own clock here.
  @visibleForTesting
  static int Function() clock = _wallClock;

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  /// Puts the wall clock back.
  @visibleForTesting
  static void resetClock() => clock = _wallClock;

  _Session? _session;

  /// The name the app gave the screen. It is kept when no recording is active, and used by the
  /// next one (specs/api/recorder.md, Screens, rule 6).
  String? _screenName;

  /// True while a recording is active.
  bool get isRecording => _session != null;

  /// Starts a recording. Gives back what [stop] takes, or null when nothing was started.
  Object? start(RecordOptions options, RecordEmit emit) {
    void report(Object error) {
      final RecordErrorHandler? handler = options.errorHandler;
      if (handler == null) {
        return;
      }
      try {
        handler(error);
      } catch (_) {
        // An error handler that throws has nowhere left to report to.
      }
    }

    try {
      if (!kIsWeb && ui.RootIsolateToken.instance == null) {
        report(
          const RRMobileError(
            'record was called on an isolate that does not run the UI',
          ),
        );
        return null;
      }
      if (_session != null) {
        report(const RRMobileError('a recording is already active'));
        return null;
      }
      try {
        WidgetsBinding.instance;
      } catch (_) {
        // Called before runApp: the binding runApp would make.
        WidgetsFlutterBinding.ensureInitialized();
      }
      final _Session session = _Session(this, options, emit, report);
      _session = session;
      session.begin();
      return session;
    } catch (error) {
      report(error);
      _session = null;
      return null;
    }
  }

  /// True while the active recording is a guest's part of a native recorder's.
  bool get isGuest => _session?._guest != null;

  /// Starts the guest's part of a recording that the native recorder owns (feature spec 012):
  /// the screen is read, masked and compared as in a recording made in Dart, and what an event
  /// would hold goes to [sink]. [toolkit] goes with each whole subtree. Gives back what [stop]
  /// takes, or null when a recording made in Dart is active (rule 5).
  Object? startGuest(
    RecordOptions options, {
    required int idBase,
    required void Function(Node root, String toolkit) tree,
    required void Function(Map<String, Object?> data) change,
    required void Function(List<NativeView> views) natives,
    required void Function(String plugin, Object? payload) plugin,
    required void Function() failed,
    required void Function(Object error) report,
    void Function(
      int viewId,
      List<NativeView> views,
      Map<String, Object?> Function() meta,
    )?
    before,
    bool Function(Node old, Node now)? reading,
  }) {
    if (_session != null) {
      report(const RRMobileError('a recording is already active'));
      return null;
    }
    try {
      try {
        WidgetsBinding.instance;
      } catch (_) {
        WidgetsFlutterBinding.ensureInitialized();
      }
      final _Session session = _Session(
        this,
        options,
        (RREvent event, bool isCheckout) {},
        report,
        guest: _Guest(tree, change, natives, plugin, failed, before, reading),
        idBase: idBase,
      );
      _session = session;
      session.begin();
      return session;
    } catch (error) {
      report(error);
      _session = null;
      return null;
    }
  }

  /// The host asks for the guest's whole subtree again.
  void guestTreeWanted() {
    final _Session? session = _session;
    if (session != null && session._guest != null) {
      session.snapshotNow(isCheckout: false);
    }
  }

  /// Reads the screen now, in the frame Flutter has just drawn, whatever `sampling.mutation`
  /// says. For the guest of rrweb: what it says of an HTML view has to be in the page before
  /// rrweb reads the view (specs/feature-specs/016-flutter-on-the-web.md, rule 17).
  void readNow(Object? token) {
    final _Session? session = _session;
    if (session != null && identical(session, token)) {
      session.readNow();
    }
  }

  /// Stops the recording that [token] stands for. A second call does nothing.
  void stop(Object token) {
    final _Session? session = _session;
    if (session == null || !identical(session, token)) {
      return;
    }
    _session = null;
    session.end();
  }

  /// True when the app's calls are the native recorder's: on a platform where it owns the
  /// recording, unless a recording made in Dart is active (feature spec 012, rule 6).
  bool get _hosted => _host != null;

  /// The host that takes the app's calls: the native recorder on Android and iOS, and rrweb on
  /// the web while the Flutter view has joined it
  /// (specs/feature-specs/016-flutter-on-the-web.md, rules 32 and 33).
  HostCalls? get _host {
    if (_session != null && !isGuest) {
      return null;
    }
    if (WebGuest.instance.joined) {
      return WebGuest.instance;
    }
    return Guest.supported ? Guest.instance : null;
  }

  /// Tells the host the name Dart gave the screen. A recording of the host's that starts, and a
  /// native screen that was in front, know nothing of it (feature spec 012, rule 25).
  void announceScreenName() {
    final String? name = _screenName;
    if (name != null && _hosted) {
      _host!.setScreenName(name);
    }
  }

  void setScreenName(String name) {
    if (name == _screenName) {
      return;
    }
    _screenName = name;
    if (_hosted) {
      // A name set from Dart is a name set on the host (rule 25).
      _host!.setScreenName(name);
      return;
    }
    _session?.screenChanged();
  }

  void addCustomEvent(String tag, Object? payload) {
    if (_hosted) {
      _host!.addCustomEvent(tag, payload);
      return;
    }
    _session?.extra(Pipeline.eventCustom, <String, Object?>{
      'tag': tag,
      'payload': payload,
    });
  }

  void addAnnotation(RRAnnotation annotation) {
    final String? text = annotation.text;
    // A timeline marker with no text is ignored (specs/api/recorder.md, addAnnotation, rule 2).
    if (annotation.type == 'timelineMarker' && (text == null || text.isEmpty)) {
      return;
    }
    if (_hosted) {
      _host!.addAnnotation(annotation);
      return;
    }
    _session?.extra(Pipeline.eventAnnotation, <String, Object?>{
      'type': annotation.type,
      'text': ?text,
    });
  }

  void takeFullSnapshot({required bool isCheckout}) {
    if (_hosted) {
      _host!.takeFullSnapshot(isCheckout: isCheckout);
      return;
    }
    _session?.snapshotNow(isCheckout: isCheckout);
  }
}

/// What a guest's session hands to its host.
class _Guest implements GuestSink {
  _Guest(
    this._tree,
    this._change,
    this.natives,
    this.plugin,
    this.failed,
    this.before,
    this._reading,
  );

  final void Function(Node root, String toolkit) _tree;
  final void Function(Map<String, Object?> data) _change;

  /// The native views of a reading, after what the reading changed was handed over.
  final void Function(List<NativeView> views) natives;
  final void Function(String plugin, Object? payload) plugin;
  final void Function() failed;

  /// Flutter's ID of the view that was read, the native views of the reading and what a meta
  /// event would say of it, before anything of the reading is handed over. A host on the web
  /// needs them for the hand-over itself.
  final void Function(
    int viewId,
    List<NativeView> views,
    Map<String, Object?> Function() meta,
  )?
  before;
  final bool Function(Node old, Node now)? _reading;

  @override
  bool reading(Node old, Node now) => _reading?.call(old, now) ?? false;

  /// Set by the session: the toolkit of its last reading.
  String Function() toolkit = () => 'flutter';

  @override
  void tree(Node root) => _tree(root, toolkit());

  @override
  void change(Map<String, Object?> data) => _change(data);
}

/// One recording, from `record` to `stop`.
class _Session with WidgetsBindingObserver {
  _Session(
    this._recorder,
    this._options,
    RecordEmit emit,
    this._report, {
    _Guest? guest,
    int idBase = 0,
  }) : _guest = guest,
       _ids = IdRegistry(base: idBase) {
    final List<RecordPlugin> plugins = <RecordPlugin>[];
    for (final RecordPlugin plugin in _options.plugins) {
      if (plugin.name.startsWith('rrmobile/')) {
        // A reserved name (specs/api/plugins.md, rule 2).
        _report(RRMobileError('the plugin name "${plugin.name}" is reserved'));
      } else {
        plugins.add(plugin);
      }
    }
    _plugins = plugins;
    if (guest != null) {
      guest.toolkit = () => _reader.scan.toolkit;
      // The events are not made in Dart (feature spec 012, rule 26).
      if (plugins.any((RecordPlugin plugin) => plugin.eventProcessor != null)) {
        _report(
          const RRMobileError(
            'a plugin\'s eventProcessor is not called in a recording that the native SDK makes',
          ),
        );
      }
    }
    _pipeline = Pipeline(
      _options,
      emit,
      _report,
      plugins: plugins,
      guest: guest,
    );
    _icons = IconFonts()..onReady = _request;
    _reader = ScreenReader(
      options: _options,
      rules: PrivacyRules(_options, _report),
      ids: _ids,
      icons: _icons,
      host: guest != null,
    );
  }

  final Recorder _recorder;
  final RecordOptions _options;
  final void Function(Object error) _report;

  /// Not null in the guest's part of a native recorder's recording (feature spec 012).
  final _Guest? _guest;
  late final List<RecordPlugin> _plugins;
  late final Pipeline _pipeline;
  late final IconFonts _icons;
  late final ScreenReader _reader;
  final IdRegistry _ids;
  final List<void Function()> _pluginStops = <void Function()>[];

  bool _ended = false;
  bool _background = false;
  bool _reading = false;
  bool _armed = false;
  int _lastReadAt = 0;
  int _failures = 0;
  Timer? _later;
  Timer? _ticker;

  /// The last reading, for finding the wireframe under a pointer.
  Wireframe? _root;

  /// The IDs of the last reading's wireframes, collected when a pointer first asks.
  Set<int>? _recorded;
  int? _viewId;
  ui.Size? _size;

  /// A full snapshot is wanted at the next reading, and whether it begins a checkout.
  bool _snapshotDue = false;

  /// When the first reading was first held back for its icons.
  int? _heldSince;
  static const int _iconWait = 300;
  bool _snapshotCheckout = false;

  /// The screen name the last meta event carried.
  String? _href;
  bool? _keyboardVisible;
  double _keyboardHeight = 0;

  /// The pointers that are down, by Flutter's number for each, with the number recorded.
  final Map<int, int> _pointers = <int, int>{};
  final Map<int, int> _lastMoveAt = <int, int>{};
  final List<_Position> _positions = <_Position>[];
  int _positionsSince = 0;

  int get _interval =>
      _options.sampling.mutation < 0 ? 100 : _options.sampling.mutation;

  static int _now() => Recorder.clock();

  void begin() {
    final WidgetsBinding binding = WidgetsBinding.instance;
    binding.addObserver(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    final AppLifecycleState? state = binding.lifecycleState;
    _background = state != null && _isBackground(state);
    for (final RecordPlugin plugin in _plugins) {
      final void Function() Function(void Function(Object? payload), Object?)?
      observer = plugin.observer;
      if (observer == null) {
        continue;
      }
      try {
        _pluginStops.add(
          observer((Object? payload) {
            final _Guest? guest = _guest;
            if (guest != null) {
              // The plugin observes in Dart, and the host emits its event (rule 26).
              if (!_ended) {
                guest.plugin(plugin.name, payload);
              }
              return;
            }
            extra(Pipeline.eventPlugin, <String, Object?>{
              'plugin': plugin.name,
              'payload': payload,
            });
          }, plugin.options),
        );
      } catch (error) {
        _report(error);
      }
    }
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    _arm();
    _request();
  }

  void end() {
    if (_ended) {
      return;
    }
    _ended = true;
    _later?.cancel();
    _ticker?.cancel();
    try {
      WidgetsBinding.instance.removeObserver(this);
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    } catch (_) {
      // Already gone.
    }
    for (final void Function() stop in _pluginStops) {
      try {
        stop();
      } catch (error) {
        _report(error);
      }
    }
    _icons.onReady = null;
    _pipeline.close();
  }

  void _guard(void Function() body) {
    try {
      body();
    } catch (error) {
      _report(error);
    }
  }

  // Reading.

  /// Waits for the end of the next frame Flutter draws. Asking does not make Flutter draw one.
  void _arm() {
    if (_armed || _ended) {
      return;
    }
    _armed = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _armed = false;
      if (_ended) {
        return;
      }
      _arm();
      _afterFrame();
    });
  }

  /// A frame was handed to the engine: read it now, or when `sampling.mutation` has passed
  /// (specs/platforms/flutter.md, How the UI is observed, rules 1 and 2).
  void _afterFrame() {
    final int wait = _lastReadAt + _interval - _now();
    if (wait <= 0 || !_pipeline.started || _snapshotDue) {
      _later?.cancel();
      _later = null;
      _read();
    } else {
      _later ??= Timer(Duration(milliseconds: wait), _idle);
    }
  }

  void readNow() {
    if (_ended) {
      return;
    }
    _later?.cancel();
    _later = null;
    _read();
  }

  /// Asks for a reading although no frame was drawn: at the start, and when something the
  /// reading waits for is there.
  void _request() {
    if (_ended) {
      return;
    }
    _later?.cancel();
    _later = Timer(Duration.zero, _idle);
  }

  /// Reads between two frames, when Flutter has nothing left to build, lay out or paint. With
  /// a frame on its way the reading waits for it.
  void _idle() {
    _later = null;
    if (_ended) {
      return;
    }
    final SchedulerBinding scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.idle ||
        scheduler.hasScheduledFrame) {
      return;
    }
    final int wait = _lastReadAt + _interval - _now();
    if (wait > 0 && _pipeline.started && !_snapshotDue) {
      // Not more often than `sampling.mutation`, whoever asks.
      _later = Timer(Duration(milliseconds: wait), _idle);
      return;
    }
    _read();
  }

  void _read() {
    if (_ended || _background || _reading) {
      return;
    }
    final Iterable<RenderView> views = RendererBinding.instance.renderViews;
    if (views.isEmpty) {
      return;
    }
    // An app with more than one view records the first.
    final RenderView view = views.first;
    if (view.size.isEmpty || view.child == null) {
      return;
    }
    _reading = true;
    final int now = _now();
    try {
      final Reading reading = _reader.read(
        view,
        WidgetsBinding.instance.rootElement,
        now,
      );
      _failures = 0;
      if (!_pipeline.started && reading.waiting) {
        // The recording does not begin with icons that have no picture yet: the first reading
        // waits for the fonts of its icons, for at most 300 ms.
        final int since = _heldSince ??= now;
        if (now - since < _iconWait) {
          _reading = false;
          _later?.cancel();
          _later = Timer(
            Duration(milliseconds: _iconWait - (now - since)),
            _idle,
          );
          return;
        }
      }
      _lastReadAt = now;
      _root = reading.root;
      _recorded = null;
      _viewId = view.flutterView.viewId;
      final ui.Size size = view.size;
      final bool resized = _size != null && _size != size;
      _size = size;
      final String name = _recorder._screenName ?? _defaultName();
      if (_guest != null) {
        // The whole subtree at the start and when the host asks for it, and what changed
        // otherwise. The size of the window, the screen's name, the keyboard and the meta
        // event are the host's (feature spec 012, rule 24).
        _guest.before?.call(
          view.flutterView.viewId,
          reading.natives,
          () => _meta(view, name),
        );
        if (!_pipeline.started || _snapshotDue) {
          _snapshotDue = false;
          _snapshotCheckout = false;
          _pipeline.snapshot(reading.root, const <String, Object?>{}, now);
        } else {
          _pipeline.update(reading.root, now);
        }
        // After the wireframes they stand in: the host reads the native views (rule 33).
        _guest.natives(reading.natives);
        _reading = false;
        return;
      }
      if (!_pipeline.started) {
        _snapshotDue = false;
        _snapshotCheckout = false;
        _href = name;
        _pipeline.snapshot(reading.root, _meta(view, name), now);
      } else {
        if (resized) {
          // The view changed size: a viewport resize, and then a checkout.
          _pipeline.interaction(<String, Object?>{
            'source': Pipeline.sourceResize,
            'width': tidy(size.width),
            'height': tidy(size.height),
          }, now);
        }
        final bool renamed = name != _href;
        if (resized || renamed || _snapshotDue) {
          final bool checkout = resized || renamed || _snapshotCheckout;
          _snapshotDue = false;
          _snapshotCheckout = false;
          _href = name;
          _pipeline.snapshot(
            reading.root,
            _meta(view, name),
            now,
            isCheckout: checkout,
          );
        } else {
          _pipeline.update(reading.root, now);
        }
      }
      _keyboard(view, now);
    } catch (error) {
      // A reading that fails is tried again; after five in a row the recording stops.
      _failures++;
      _report(error);
      if (_failures >= 5) {
        _reading = false;
        final _Guest? guest = _guest;
        if (guest != null) {
          // The guest leaves, and the host's recording goes on (feature spec 012, Errors).
          _report(
            const RRMobileError(
              'the Flutter screen is no longer recorded: five readings failed in a row',
            ),
          );
          guest.failed();
          return;
        }
        _report(
          const RRMobileError(
            'the recording stopped after five readings failed in a row',
          ),
        );
        _recorder.stop(this);
        return;
      }
      _later ??= Timer(Duration(milliseconds: _interval), _idle);
    }
    _reading = false;
  }

  void _tick() {
    if (_ended || _background) {
      return;
    }
    _guard(() {
      final int now = _now();
      _flushMoves(now, force: false);
      _pipeline.tick(now);
    });
  }

  // What the app tells the recorder.

  void screenChanged() {
    if (_pipeline.started) {
      _request();
    }
  }

  void snapshotNow({required bool isCheckout}) {
    _snapshotDue = true;
    _snapshotCheckout = _snapshotCheckout || isCheckout;
    final SchedulerBinding scheduler = SchedulerBinding.instance;
    if (!_reading &&
        scheduler.schedulerPhase == SchedulerPhase.idle &&
        !scheduler.hasScheduledFrame) {
      _later?.cancel();
      _later = null;
      _read();
    } else {
      _request();
    }
  }

  void extra(int type, Map<String, Object?> data) {
    if (_ended) {
      return;
    }
    _guard(() => _pipeline.extra(type, data, _now()));
  }

  // The meta event.

  String _defaultName() {
    final String? title = _reader.scan.title;
    return title != null && title.isNotEmpty ? title : 'flutter';
  }

  static String _os() {
    if (kIsWeb) {
      return 'web';
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.macOS:
        return 'macos';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return 'fuchsia';
    }
  }

  Map<String, Object?> _meta(RenderView view, String name) {
    final String os = _os();
    final String? version = kIsWeb ? null : osVersion();
    // The font the platform draws `sans-serif` with (specs/platforms/flutter.md, Fonts).
    final String? font = switch (os) {
      'android' => 'Roboto',
      'ios' || 'macos' => 'SF Pro',
      'windows' => 'Segoe UI',
      _ => null,
    };
    final List<ui.Locale> locales = view.flutterView.platformDispatcher.locales;
    return <String, Object?>{
      'href': name,
      'width': tidy(view.size.width),
      'height': tidy(view.size.height),
      'rrmobile': <String, Object?>{
        'version': 1,
        'platform': 'flutter',
        'toolkit': _reader.scan.toolkit,
        'sdk': RRMobile.version,
        'appVersion': ?_options.appVersion,
        'appBuild': ?_options.appBuild,
        'os': os,
        'osVersion': ?version,
        'density': tidy2(view.flutterView.devicePixelRatio),
        'layoutDirection': _reader.scan.direction == ui.TextDirection.rtl
            ? 'rtl'
            : 'ltr',
        if (locales.isNotEmpty) 'locale': locales.first.toLanguageTag(),
        if (font != null) 'fonts': <String, Object?>{'sans-serif': font},
      },
    };
  }

  // Lifecycle and keyboard.

  static bool _isBackground(AppLifecycleState state) =>
      state == AppLifecycleState.hidden ||
      state == AppLifecycleState.paused ||
      state == AppLifecycleState.detached;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_ended) {
      return;
    }
    final bool background = _isBackground(state);
    if (background == _background) {
      return;
    }
    _background = background;
    if (!_pipeline.started) {
      // Nothing is recorded yet, so there is nothing to say this about.
      return;
    }
    _guard(() {
      final int now = _now();
      if (background) {
        _flushMoves(now, force: true);
      }
      if (_guest != null) {
        // The lifecycle is the host's to record (feature spec 012, rule 24). What changed
        // in the background is in the next reading.
        if (!background) {
          // A native screen that was in front took the host's screen name with it. The
          // Flutter screen is back, and so is the name Dart gave it (rule 25).
          _recorder.announceScreenName();
          _request();
        }
        return;
      }
      _pipeline.extra(Pipeline.eventPlugin, <String, Object?>{
        'plugin': 'rrmobile/lifecycle@1',
        'payload': <String, Object?>{
          'state': background ? 'background' : 'foreground',
        },
      }, now);
      if (!background) {
        // What changed in the background is in the checkout that follows the return.
        _snapshotDue = true;
        _snapshotCheckout = true;
        _request();
      }
    });
  }

  @override
  void didChangeMetrics() {
    // The size of the view or the keyboard changed. Flutter draws a frame for it, which is
    // read; this covers a change that needs none.
    _request();
  }

  void _keyboard(RenderView view, int now) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    final ui.FlutterView flutterView = view.flutterView;
    final double height = round1(
      flutterView.viewInsets.bottom / flutterView.devicePixelRatio,
    );
    final bool visible = height > 0;
    if (_keyboardVisible == null && !visible) {
      _keyboardVisible = false;
      return;
    }
    if (visible == _keyboardVisible && height == _keyboardHeight) {
      return;
    }
    _keyboardVisible = visible;
    _keyboardHeight = height;
    _pipeline.extra(Pipeline.eventPlugin, <String, Object?>{
      'plugin': 'rrmobile/keyboard@1',
      'payload': <String, Object?>{'visible': visible, 'height': tidy(height)},
    }, now);
  }

  // Touches.

  static int _pointerType(PointerDeviceKind kind) {
    switch (kind) {
      case PointerDeviceKind.touch:
      case PointerDeviceKind.unknown:
        return 2;
      case PointerDeviceKind.stylus:
      case PointerDeviceKind.invertedStylus:
        return 1;
      case PointerDeviceKind.mouse:
      case PointerDeviceKind.trackpad:
        return 0;
    }
  }

  /// The wireframe under a pointer, in the last reading (specs/platforms/flutter.md, Touches):
  /// the frontmost recorded one that Flutter's own hit test finds there, so that what lets
  /// touches through is not it. When that finds none, the frontmost wireframe whose box holds
  /// the point, and then the root.
  int _locate(double x, double y) {
    final Wireframe? root = _root;
    if (root == null) {
      return _ids.rootId;
    }
    final ui.Offset point = ui.Offset(x, y);
    final int? viewId = _viewId;
    if (viewId != null) {
      try {
        final Set<int> recorded = _recorded ??= _collect(root, <int>{});
        final HitTestResult result = HitTestResult();
        RendererBinding.instance.hitTestInView(result, point, viewId);
        for (final HitTestEntry<HitTestTarget> entry in result.path) {
          final int? id = _ids.peek(entry.target);
          if (id != null && id != _ids.rootId && recorded.contains(id)) {
            return id;
          }
        }
      } catch (_) {
        // The boxes of the last reading answer instead.
      }
    }
    return _under(root, point) ?? _ids.rootId;
  }

  static Set<int> _collect(Wireframe wireframe, Set<int> into) {
    into.add(wireframe.id);
    final List<Wireframe>? children = wireframe.children;
    if (children != null) {
      for (final Wireframe child in children) {
        _collect(child, into);
      }
    }
    final List<InlineBox>? inline = wireframe.inline;
    if (inline != null) {
      for (final InlineBox box in inline) {
        for (final Wireframe child in box.children) {
          _collect(child, into);
        }
      }
    }
    return into;
  }

  static int? _under(Wireframe wireframe, ui.Offset point) {
    final ui.Rect? bounds = wireframe.bounds;
    final bool inside = bounds != null && bounds.contains(point);
    if (!inside && (wireframe.clips || bounds == null)) {
      return null;
    }
    final List<Wireframe>? children = wireframe.children;
    if (children != null) {
      for (int i = children.length - 1; i >= 0; i--) {
        final int? found = _under(children[i], point);
        if (found != null) {
          return found;
        }
      }
    }
    return inside && wireframe.type != WireframeType.root ? wireframe.id : null;
  }

  void _pointer(PointerEvent event) {
    if (_ended || _background || !_pipeline.started) {
      return;
    }
    _guard(() {
      final int now = _now();
      final double x = round1(event.position.dx);
      final double y = round1(event.position.dy);
      if (event is PointerDownEvent) {
        // The lowest number no pointer on the screen has, so the first finger is 0.
        int number = 0;
        while (_pointers.containsValue(number)) {
          number++;
        }
        _pointers[event.pointer] = number;
        _touch(TouchInteraction.touchStart, event, x, y, number, now);
      } else if (event is PointerMoveEvent) {
        final int? number = _pointers[event.pointer];
        final int? every = _options.sampling.touchMove;
        if (number == null || every == null) {
          return;
        }
        final int? last = _lastMoveAt[event.pointer];
        if (last != null && now - last < every) {
          return;
        }
        _lastMoveAt[event.pointer] = now;
        if (_positions.isEmpty) {
          _positionsSince = now;
        }
        _positions.add(_Position(x, y, _locate(x, y), now, number));
      } else if (event is PointerUpEvent || event is PointerCancelEvent) {
        final int? number = _pointers.remove(event.pointer);
        _lastMoveAt.remove(event.pointer);
        if (number == null) {
          return;
        }
        // Where the pointer went comes before where it ended.
        _flushMoves(now, force: true);
        _touch(
          event is PointerUpEvent
              ? TouchInteraction.touchEnd
              : TouchInteraction.touchCancel,
          event,
          x,
          y,
          number,
          now,
        );
      }
    });
  }

  void _touch(
    TouchInteraction type,
    PointerEvent event,
    double x,
    double y,
    int number,
    int now,
  ) {
    _pipeline.interaction(<String, Object?>{
      'source': Pipeline.sourceInteraction,
      'type': type.number,
      'id': _locate(x, y),
      'x': tidy(x),
      'y': tidy(y),
      'pointerType': _pointerType(event.kind),
      'pointerId': number,
    }, now);
  }

  /// Sends the positions collected so far, when `sampling.touchMoveCallback` has passed or
  /// [force] is set.
  void _flushMoves(int now, {required bool force}) {
    if (_positions.isEmpty) {
      return;
    }
    if (!force && now - _positionsSince < _options.sampling.touchMoveCallback) {
      return;
    }
    final List<Object?> positions = <Object?>[
      for (final _Position position in _positions)
        <String, Object?>{
          'x': tidy(position.x),
          'y': tidy(position.y),
          'id': position.id,
          'timeOffset': position.at - now > 0 ? 0 : position.at - now,
          if (position.pointerId != 0) 'pointerId': position.pointerId,
        },
    ];
    _positions.clear();
    _pipeline.interaction(<String, Object?>{
      'source': Pipeline.sourceTouchMove,
      'positions': positions,
    }, now);
  }
}
