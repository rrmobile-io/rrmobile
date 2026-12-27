import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../options.dart';
import '../drawing/affine.dart';
import '../fonts/icons.dart';
import '../privacy/privacy_rules.dart';
import '../screen/reading.dart';
import '../screen/screen_reader.dart';
import '../tree/ids.dart';
import 'keyboard.dart';
import 'meta_event.dart';
import 'pipeline.dart';
import 'plugin_observers.dart';
import 'reading_timer.dart';
import 'recorder.dart';
import 'session_guest.dart';
import 'touches.dart';

/// One recording, from `record` to `stop`.
class Session with WidgetsBindingObserver {
  Session(
    this._recorder,
    this._options,
    RecordEmit emit,
    this._report, {
    this.guest,
    int idBase = 0,
  }) : _ids = IdRegistry(base: idBase),
       _plugins = recordedPlugins(_options, _report, guest: guest != null),
       _observers = PluginObservers(_report) {
    final SessionGuest? guest = this.guest;
    if (guest != null) {
      guest.toolkit = () => _reader.scan.toolkit;
    }
    _pipeline = Pipeline(
      _options,
      emit,
      _report,
      plugins: _plugins,
      guest: guest,
    );
    _touches = Touches(_options, _pipeline, _ids);
    _keyboard = Keyboard(_pipeline);
    _timer = ReadingTimer(
      interval: _options.sampling.mutation < 0
          ? 100
          : _options.sampling.mutation,
      now: _now,
      atOnce: () => !_pipeline.started || _snapshotDue,
      read: _read,
    );
    _icons = IconFonts()..onReady = _timer.request;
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
  final SessionGuest? guest;
  final IdRegistry _ids;
  final List<RecordPlugin> _plugins;
  final PluginObservers _observers;
  late final Pipeline _pipeline;
  late final Touches _touches;
  late final Keyboard _keyboard;
  late final ReadingTimer _timer;
  late final IconFonts _icons;
  late final ScreenReader _reader;

  bool _ended = false;
  bool _background = false;
  bool _reading = false;
  int _failures = 0;
  Timer? _ticker;
  ui.Size? _size;

  /// A full snapshot is wanted at the next reading, and whether it begins a checkout.
  bool _snapshotDue = false;

  /// When the first reading was first held back for its icons.
  int? _heldSince;
  static const int _iconWait = 300;
  bool _snapshotCheckout = false;

  /// The screen name the last meta event carried.
  String? _href;

  static int _now() => Recorder.now();

  void begin() {
    final WidgetsBinding binding = WidgetsBinding.instance;
    binding.addObserver(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    final AppLifecycleState? state = binding.lifecycleState;
    _background = state != null && _isBackground(state);
    _observers.start(_plugins, _observed);
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
    _timer
      ..arm()
      ..request();
  }

  void end() {
    if (_ended) {
      return;
    }
    _ended = true;
    _timer.end();
    _ticker?.cancel();
    try {
      WidgetsBinding.instance.removeObserver(this);
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    } catch (_) {
      // Already gone.
    }
    _observers.stop();
    _icons.onReady = null;
    _pipeline.close();
  }

  /// A plugin's observer saw something.
  void _observed(String name, Object? payload) {
    final SessionGuest? guest = this.guest;
    if (guest != null) {
      // The plugin observes in Dart, and the host emits its event (rule 26).
      if (!_ended) {
        guest.plugin(name, payload);
      }
      return;
    }
    extra(Pipeline.eventPlugin, <String, Object?>{
      'plugin': name,
      'payload': payload,
    });
  }

  void _guard(void Function() body) {
    try {
      body();
    } catch (error) {
      _report(error);
    }
  }

  // Reading.

  void readNow() => _timer.readNow();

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
          _timer.readIn(_iconWait - (now - since));
          return;
        }
      }
      _timer.readAt(now);
      _touches.screenRead(reading.root, view.flutterView.viewId);
      final ui.Size size = view.size;
      final bool resized = _size != null && _size != size;
      _size = size;
      final String name = _recorder.screenName ?? _defaultName();
      final SessionGuest? guest = this.guest;
      if (guest != null) {
        // The whole subtree at the start and when the host asks for it, and what changed
        // otherwise. The size of the window, the screen's name, the keyboard and the meta
        // event are the host's (feature spec 012, rule 24).
        guest.before?.call(
          view.flutterView.viewId,
          reading.natives,
          () => _meta(view, name),
        );
        guest.sensitive?.call(_reader.scan.sensitive);
        if (!_pipeline.started || _snapshotDue) {
          _snapshotDue = false;
          _snapshotCheckout = false;
          _pipeline.snapshot(reading.root, const <String, Object?>{}, now);
        } else {
          _pipeline.update(reading.root, now);
        }
        // After the wireframes they stand in: the host reads the native views (rule 33).
        guest.natives(reading.natives);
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
      _keyboard.look(view, now);
    } catch (error) {
      // A reading that fails is tried again; after five in a row the recording stops.
      _failures++;
      _report(error);
      if (_failures >= 5) {
        _reading = false;
        final SessionGuest? guest = this.guest;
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
      _timer.readAgain();
    }
    _reading = false;
  }

  void _tick() {
    if (_ended || _background) {
      return;
    }
    _guard(() {
      final int now = _now();
      _touches.flushMoves(now, force: false);
      _pipeline.tick(now);
    });
  }

  // What the app tells the recorder.

  void screenChanged() {
    if (_pipeline.started) {
      _timer.request();
    }
  }

  void snapshotNow({required bool isCheckout}) {
    _snapshotDue = true;
    _snapshotCheckout = _snapshotCheckout || isCheckout;
    final SchedulerBinding scheduler = SchedulerBinding.instance;
    if (!_reading &&
        scheduler.schedulerPhase == SchedulerPhase.idle &&
        !scheduler.hasScheduledFrame) {
      _timer.readNow();
    } else {
      _timer.request();
    }
  }

  void extra(int type, Map<String, Object?> data) {
    if (_ended) {
      return;
    }
    _guard(() => _pipeline.extra(type, data, _now()));
  }

  String _defaultName() {
    final String? title = _reader.scan.title;
    return title != null && title.isNotEmpty ? title : 'flutter';
  }

  Map<String, Object?> _meta(RenderView view, String name) =>
      metaEvent(view, name, scan: _reader.scan, options: _options);

  // Lifecycle and touches.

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
        _touches.flushMoves(now, force: true);
      }
      if (guest != null) {
        // The lifecycle is the host's to record (feature spec 012, rule 24). What changed
        // in the background is in the next reading.
        if (!background) {
          // A native screen that was in front took the host's screen name with it. The
          // Flutter screen is back, and so is the name Dart gave it (rule 25).
          _recorder.announceScreenName();
          _timer.request();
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
        _timer.request();
      }
    });
  }

  @override
  void didChangeMetrics() {
    // The size of the view or the keyboard changed. Flutter draws a frame for it, which is
    // read; this covers a change that needs none.
    _timer.request();
  }

  void _pointer(PointerEvent event) {
    if (_ended || _background || !_pipeline.started) {
      return;
    }
    _guard(() => _touches.pointer(event, _now()));
  }
}
