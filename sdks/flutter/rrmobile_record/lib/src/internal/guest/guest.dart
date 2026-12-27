import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../event.dart';
import '../../options.dart';
import '../recorder/checked_options.dart';
import '../recorder/recorder.dart';
import '../screen/reading.dart';
import '../tree/wireframe.dart';
import 'host_calls.dart';
import 'host_options.dart';

/// The Flutter recorder as the guest of a native recorder (feature spec 012).
///
/// On Android and iOS the native SDK owns the recording: it makes every event, keeps the clock and
/// sends. This class joins it. While a recording is active it has the screen read as a
/// recording made in Dart would, and hands over the whole subtree once and then only what
/// changed. Nothing it hands over is unmasked (rule 14).
class Guest implements HostCalls {
  Guest._();

  static final Guest instance = Guest._();

  static const MethodChannel _control = MethodChannel(
    'io.rrmobile.recorder/control',
  );

  /// What Dart hands over, in Flutter's binary encoding (rule 22). Its messages are a list:
  /// `[0, node, toolkit]` for a whole subtree, `[1, data]` for the data of one incremental
  /// event, `[2, list]` for the native views and `[3, shown]` for sensitive content.
  static const BasicMessageChannel<Object?> _handover =
      BasicMessageChannel<Object?>(
        'io.rrmobile.recorder/handover',
        StandardMessageCodec(),
      );

  static const int _tree = 0;
  static const int _change = 1;
  static const int _natives = 2;
  static const int _sensitive = 3;

  /// True on a platform whose native recorder takes a guest: Android and iOS. Elsewhere there
  /// is no native recorder (rule 51).
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool _joined = false;
  int _generation = 0;
  int? _idBase;

  /// The native views as the host was last told. The host keeps them from one recording to the
  /// next, as it keeps the guest, so it is told again only when they changed.
  String _handedNatives = '[]';

  /// Whether the host was last told that the app shows sensitive content.
  bool _handedSensitive = false;

  /// What the host said about its recording before its answer to `join` reached Dart.
  _Early? _early;
  bool _listening = false;

  /// The options of a recording that Dart started. Null after `attach`, when the options that
  /// are data come from the host.
  RecordOptions? _own;
  AttachOptions? _attach;
  Object? _session;

  /// True from `join` until `leave`.
  bool get joined => _joined;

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

  /// Joins the native recorder's recordings, from now until [leave]. With [own] Dart starts the
  /// recording itself, right after this call, and these are its options. With [attach] native
  /// code started it, or will.
  ///
  /// Returns false, having reported why, when a recording made in Dart is active (rule 5).
  bool join({RecordOptions? own, AttachOptions? attach}) {
    if (_joined) {
      leave();
    }
    // The native SDK reports a number of these that is wrong.
    _own = own == null ? null : checkedOptions(own, (Object _) {});
    _attach = attach ?? const AttachOptions();
    if (Recorder.instance.isRecording) {
      _report(const RRMobileError('a recording is already active'));
      return false;
    }
    _joined = true;
    _early = null;
    _handedNatives = '[]';
    _handedSensitive = false;
    final int generation = ++_generation;
    if (!_listening) {
      _listening = true;
      _control.setMethodCallHandler(_called);
    }
    _control
        .invokeMethod<Object?>('join')
        .then(
          (Object? answer) {
            if (generation != _generation || answer is! Map) {
              return;
            }
            final Object? base = answer['idBase'];
            if (base is! int) {
              return;
            }
            _idBase = base;
            // What the host said after it answered is newer than its answer, also when it
            // reached Dart first.
            final _Early? early = _early;
            _early = null;
            final Object? recording = early == null
                ? answer['recording']
                : early.options;
            if (recording is Map) {
              _begin(recording);
            }
          },
          onError: (Object error) {
            if (generation != _generation) {
              return;
            }
            // The app's build left the native recorder out (feature spec 012, Errors).
            _joined = false;
            _report(RRMobileError('the native recorder is missing', error));
          },
        );
    return true;
  }

  /// Leaves the recording. The Flutter view is a placeholder from then on (rule 10).
  void leave() {
    if (!_joined) {
      return;
    }
    _joined = false;
    _generation++;
    _idBase = null;
    _early = null;
    _handedNatives = '[]';
    _handedSensitive = false;
    _end();
    _call('leave');
  }

  Future<Object?> _called(MethodCall call) async {
    switch (call.method) {
      case 'recording':
        final Object? options = call.arguments;
        if (!_joined) {
          return null;
        }
        if (_idBase == null) {
          // The host's answer to `join` is still on its way: a call of the host's can reach
          // Dart before it. The recording begins when the answer has come.
          _early = _Early(options is Map ? options : null);
        } else if (options is Map) {
          _begin(options);
        } else {
          _end();
        }
      case 'treeWanted':
        Recorder.instance.guestTreeWanted();
    }
    return null;
  }

  /// A recording of the host's started. [host] holds its options that are data (rule 30).
  void _begin(Map<Object?, Object?> host) {
    _end();
    final int? base = _idBase;
    if (base == null || !_joined) {
      return;
    }
    final RecordOptions options =
        _own ??
        optionsFromHost(host, _attach ?? const AttachOptions(), _report);
    _session = Recorder.instance.startGuest(
      options,
      idBase: base,
      tree: (Node root, String toolkit) {
        // In the host's tree the guest's root is a view inside the native view that shows
        // Flutter, at that view's own start (rule 20).
        final Map<String, Object?> node = root.toMap();
        _send(<Object?>[
          _tree,
          <String, Object?>{
            'id': node['id'],
            'type': 'view',
            'x': 0,
            'y': 0,
            for (final MapEntry<String, Object?> entry in node.entries)
              if (entry.key != 'id' && entry.key != 'type')
                entry.key: entry.value,
          },
          toolkit,
        ]);
      },
      change: (Map<String, Object?> data) => _send(<Object?>[_change, data]),
      natives: _handNatives,
      sensitive: _handSensitive,
      plugin: (String name, Object? payload) =>
          _call('plugin', <Object?>[name, payload]),
      failed: leave,
      report: _report,
    );
    try {
      onRecording?.call();
    } catch (_) {
      // The listener is the uploader's own, and must not end the recording.
    }
    if (_session != null) {
      // Before the subtree, so the recording's first full snapshot has the screen's name.
      Recorder.instance.announceScreenName();
    }
  }

  /// Tells the host which native views the Flutter screen holds, when that changed (rule 32).
  /// The host finds a view by Flutter's ID for it on Android, and by its box too on iOS.
  void _handNatives(List<NativeView> views) {
    final bool withBox = defaultTargetPlatform == TargetPlatform.iOS;
    final List<Object?> list = <Object?>[
      for (final NativeView view in views) view.toMap(withBox: withBox),
    ];
    final String key = '$list';
    if (key == _handedNatives) {
      return;
    }
    _handedNatives = key;
    _send(<Object?>[_natives, list]);
  }

  /// Tells the host whether the app shows a `SensitiveContent` that says so, when that changed.
  /// Flutter then marks its whole native view as sensitive, on Android only (rule 55).
  void _handSensitive(bool shown) {
    if (shown == _handedSensitive ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _handedSensitive = shown;
    _send(<Object?>[_sensitive, shown]);
  }

  /// Has the host record the pages of the web view inside the native view with Flutter's ID
  /// [viewId], from now on and with or without a recording, so a page that loads after the
  /// answer is recorded from its start (rule 52). True when the host found the web view.
  Future<bool> webView(int viewId, Rect box, WebViewOptions options) async {
    if (!_joined) {
      return false;
    }
    try {
      final Object? answer = await _control
          .invokeMethod<Object?>('webView', <String, Object?>{
            'view': viewId,
            if (defaultTargetPlatform == TargetPlatform.iOS)
              'box': <double>[box.left, box.top, box.width, box.height],
            'options': webViewOptionsMap(options),
          })
          .timeout(const Duration(seconds: 4));
      return answer == true;
    } catch (_) {
      // No answer, or no native recorder: there is nothing to wait for.
      return false;
    }
  }

  /// The widget around that web view is gone.
  void webViewGone(int viewId) {
    if (_joined) {
      _call('webViewGone', viewId);
    }
  }

  void _end() {
    final Object? session = _session;
    _session = null;
    if (session != null) {
      Recorder.instance.stop(session);
    }
  }

  void _send(Object? message) {
    try {
      unawaited(
        _handover.send(message).then<void>((_) {}, onError: (Object _) {}),
      );
    } catch (error) {
      // A value Flutter's encoding does not take. The host asks for the whole subtree when
      // its copy no longer fits.
      _report(error);
    }
  }

  void _call(String method, [Object? arguments]) {
    try {
      unawaited(
        _control
            .invokeMethod<Object?>(method, arguments)
            .then<void>((_) {}, onError: (Object _) {}),
      );
    } catch (error) {
      _report(error);
    }
  }

  // The calls that are the host's on this platform (rule 6).

  @override
  void setScreenName(String name) => _call('setScreenName', name);

  @override
  void addCustomEvent(String tag, Object? payload) =>
      _call('addCustomEvent', <Object?>[tag, payload]);

  @override
  void addAnnotation(RRAnnotation annotation) => _call(
    'addAnnotation',
    <String, Object?>{'type': annotation.type, 'text': annotation.text},
  );

  @override
  void takeFullSnapshot({required bool isCheckout}) =>
      _call('takeFullSnapshot', isCheckout);

  /// Forgets everything, for tests.
  @visibleForTesting
  void reset() {
    _end();
    _joined = false;
    _generation++;
    _idBase = null;
    _early = null;
    _handedNatives = '[]';
    _handedSensitive = false;
    _own = null;
    _attach = null;
    if (_listening) {
      _listening = false;
      _control.setMethodCallHandler(null);
    }
  }
}

/// The host's word about its recording: its options, or null when it has none.
class _Early {
  const _Early(this.options);

  final Map<Object?, Object?>? options;
}
