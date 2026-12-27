import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../event.dart';
import '../../options.dart';
import '../guest/guest.dart';
import '../guest/host_calls.dart';
import '../screen/reading.dart';
import '../tree/wireframe.dart';
import '../web/web_guest.dart';
import 'checked_options.dart';
import 'pipeline.dart';
import 'session.dart';
import 'session_guest.dart';

/// The recorder behind `RRMobile`: one for the process, with at most one recording at a time.
/// Everything runs on the root isolate (specs/platforms/flutter.md, One isolate).
class Recorder {
  Recorder._();

  static final Recorder instance = Recorder._();

  /// The time, in milliseconds since 1970. Tests put their own clock here.
  @visibleForTesting
  static int Function() clock = _wallClock;

  /// What [clock] says now.
  static int now() => clock();

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  /// Puts the wall clock back.
  @visibleForTesting
  static void resetClock() => clock = _wallClock;

  Session? _session;

  /// The name the app gave the screen. It is kept when no recording is active, and used by the
  /// next one (specs/api/recorder.md, Screens, rule 6).
  String? get screenName => _screenName;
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
      final Session session = Session(
        this,
        checkedOptions(options, report),
        emit,
        report,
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

  /// True while the active recording is a guest's part of a native recorder's.
  bool get isGuest => _session?.guest != null;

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
    void Function(bool shown)? sensitive,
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
      final Session session = Session(
        this,
        options,
        (RREvent event, bool isCheckout) {},
        report,
        guest: SessionGuest(
          tree,
          change,
          natives,
          plugin,
          failed,
          before,
          reading,
          sensitive: sensitive,
        ),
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
    final Session? session = _session;
    if (session != null && session.guest != null) {
      session.snapshotNow(isCheckout: false);
    }
  }

  /// Reads the screen now, in the frame Flutter has just drawn, whatever `sampling.mutation`
  /// says. For the guest of rrweb: what it says of an HTML view has to be in the page before
  /// rrweb reads the view (specs/feature-specs/016-flutter-on-the-web.md, rule 17).
  void readNow(Object? token) {
    final Session? session = _session;
    if (session != null && identical(session, token)) {
      session.readNow();
    }
  }

  /// Stops the recording that [token] stands for. A second call does nothing.
  void stop(Object token) {
    final Session? session = _session;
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
      return WebGuest.instance.calls;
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
