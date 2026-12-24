import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_upload/rrmobile_upload.dart';

/// Where a recording is in its life.
enum RecordingPhase { idle, recording, paused, stopped }

/// The one place the rest of the app talks to the Flutter SDK in sdks/flutter.
///
/// Each recording goes to the collector service of this repo.
///
/// On Android and iOS the app's native code owns the recording: Kotlin and Swift start the
/// native SDK's uploader and recorder when the app starts (`DemoRecording` in `android/` and
/// `ios/`), and this class only attaches the Flutter screen to it, with `RRMobile.attach`. The
/// SDK section's buttons ask that native code to start and stop, over a channel of the app's
/// own. A build made with `--dart-define=RECORDING_START=dart` starts the recording in Dart
/// there instead, with the uploader's `start`.
///
/// Elsewhere there is no native SDK: the uploader records and sends in Dart, and also hands
/// every event to [_emitted], which counts it for the SDK section.
class Recording extends ChangeNotifier {
  Recording._();

  static final Recording instance = Recording._();

  /// The app's name in a recording's metadata, and in its made-up key.
  static const String app = 'flutter';

  /// False keeps the SDK out: the app then only keeps the state it shows. The app's own tests
  /// set it, in `test/flutter_test_config.dart`, so that no test opens a connection.
  static bool live = true;

  /// The collector service's address: the one the build was given with
  /// `--dart-define=COLLECTOR_URL=…`, or else the service on this machine. An Android emulator
  /// reaches that at localhost through `adb reverse tcp:4100 tcp:4100`.
  static String collectorUrl = const String.fromEnvironment(
    'COLLECTOR_URL',
    defaultValue: 'http://localhost:4100',
  );

  /// Made up. The collector service stores which key a recording used and does not check it.
  static const String _publicApiKey = 'public_key_$app';

  /// Where the uploader sends each recording.
  static String get serverUrl {
    final base = collectorUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    return '$base/recordings/{recordingId}/events/ws';
  }

  RecordingPhase _phase = RecordingPhase.idle;
  String _screenName = '';
  String _recordingId = '';
  String? _problem;
  int _eventCount = 0;
  int _counted = 0;
  Timer? _countTimer;
  Timer? _idTimer;
  final List<String> _recent = <String>[];

  RecordingPhase get phase => _phase;

  /// The name of the screen in front, such as `catalog/TXT`.
  String get screenName => _screenName;

  /// The ID of the recording, as the collector service lists it. Empty before the first one.
  String get recordingId => _recordingId;

  /// The last problem the SDK reported, if any.
  String? get problem => _problem;

  /// How many events the recording has made.
  int get eventCount => _eventCount;

  /// A build made with `--dart-define=RECORDING_START=dart` starts the recording in Dart on
  /// Android and iOS too, with the uploader's `start`, as an app with no native code of its own
  /// does. The native SDK still makes the recording there.
  static const bool startsInDart =
      String.fromEnvironment('RECORDING_START') == 'dart';

  /// True on Android and iOS, where the native SDK makes the recording.
  bool get _nativeRecords =>
      live &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// True where the app's native code starts the recording and Dart attaches: on Android and
  /// iOS, unless the build starts it in Dart.
  bool get nativeLed => _nativeRecords && !startsInDart;

  /// False on Android and iOS, where the native SDK makes the events and none comes back to
  /// Dart: the collector service has the count there.
  bool get countsEvents => !_nativeRecords;

  /// The app's own channel to the Kotlin and Swift code that starts and stops the recording.
  static const MethodChannel _native = MethodChannel(
    'io.rrmobile.demo/recording',
  );

  /// The count as the app shows it.
  String get eventsText =>
      countsEvents ? '$eventCount events' : 'counted by the native SDK';

  /// The last calls made, newest first, for the SDK section's log.
  List<String> get recent => List<String>.unmodifiable(_recent);

  /// Called once, when the app starts.
  void startAtLaunch() {
    if (!nativeLed) {
      start();
      return;
    }
    // Native code has started the recording already. The Flutter screen joins it, with the
    // options that are Dart code; every other option is the native recording's.
    _native.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'problem') {
        _failed('${call.arguments}');
      }
      return null;
    });
    RRMobile.attach(
      options: AttachOptions(
        transformImageUrlFn: _withoutToken,
        errorHandler: _failed,
      ),
    );
    _phase = RecordingPhase.recording;
    _note('attach');
    _ask('state');
    _followId();
  }

  /// Asks the app's native code to start or stop, or how the recording is. Its answer says
  /// whether a recording is active, and the problem that kept one from starting.
  void _ask(String method, [Object? arguments]) {
    unawaited(
      _native
          .invokeMethod<Object?>(method, arguments)
          .then<void>(
            (Object? answer) {
              if (answer is! Map) {
                return;
              }
              final Object? problem = answer['problem'];
              if (problem is String) {
                _problem = problem;
                _note('error $problem');
              }
              if (answer['recording'] != true &&
                  _phase == RecordingPhase.recording) {
                _phase = RecordingPhase.idle;
              }
              notifyListeners();
            },
            onError: (Object error) {
              _failed(error);
            },
          ),
    );
  }

  /// Starts a new recording, or carries on with a paused one under the same ID.
  void start() {
    if (_phase == RecordingPhase.recording) {
      return;
    }
    final resuming = _phase == RecordingPhase.paused;
    var recordingId = _recordingId;
    if (live && kReleaseMode && !serverUrl.startsWith('https://')) {
      // A release build sends to HTTPS addresses only.
      _problem = 'Not recording: a release build needs an https COLLECTOR_URL.';
      _note('error no https collector');
      notifyListeners();
      return;
    }
    if (nativeLed) {
      _ask('start');
      _followId();
    } else if (live) {
      RRMobileUpload.start(
        UploadOptions(
          serverUrl: serverUrl,
          publicApiKey: _publicApiKey,
          meta: const <String, Object>{'app': app},
          record: RecordOptions(
            transformImageUrlFn: _withoutToken,
            // Dart cannot ask for these two on every platform; they are the `version` of
            // pubspec.yaml.
            appVersion: '1.0.0',
            appBuild: '1',
            errorHandler: _failed,
          ),
          emit: countsEvents ? _emitted : null,
        ),
      );
      // A recording that starts in the middle of the app does not know which screen this is.
      if (_screenName.isNotEmpty) {
        RRMobile.setScreenName(_screenName);
      }
      recordingId = RRMobileUpload.getRecordingId();
      _followId();
    }
    if (!resuming || recordingId != _recordingId) {
      _counted = 0;
    }
    _phase = RecordingPhase.recording;
    _eventCount = _counted;
    _recordingId = recordingId;
    _problem = null;
    _note(resuming ? 'resume' : 'start $recordingId'.trim());
    notifyListeners();
  }

  /// Stops recording for now. Resume carries on with the same recording.
  void pause() {
    if (_phase != RecordingPhase.recording) {
      return;
    }
    if (nativeLed) {
      _ask('stop', false);
    } else if (live) {
      RRMobileUpload.stop();
    }
    _move(RecordingPhase.paused, 'pause');
  }

  void resume() {
    if (_phase == RecordingPhase.paused) {
      start();
    }
  }

  /// Ends the recording. The next Start begins a new one.
  void stop() {
    if (_phase != RecordingPhase.recording && _phase != RecordingPhase.paused) {
      return;
    }
    if (nativeLed) {
      _ask('stop', true);
    } else if (live) {
      RRMobileUpload.stop(resetRecordingId: true);
    }
    _move(RecordingPhase.stopped, 'stop');
  }

  /// The demo token the app was started with, as its native code read it: the launch intent's
  /// extra on Android and the user default on iOS. Null anywhere else, and when there is none.
  /// `DemoMode` checks that it is a token.
  Future<Object?> launchDemoToken() async {
    if (!_nativeRecords) {
      return null;
    }
    try {
      return await _native.invokeMethod<Object?>('demoToken');
    } catch (_) {
      return null;
    }
  }

  /// Joins the recording to a demo of www.rrmobile.io: the token goes into the recording's
  /// metadata as `demo`, and the website finds the visitor's replay by it. The uploader keeps
  /// it until the recording has started, and on Android and iOS hands it to the native one.
  void joinDemo(String token) {
    if (live) {
      RRMobileUpload.addMeta(<String, Object>{'demo': token});
    }
    _note('demo');
    notifyListeners();
  }

  /// Sends a custom event with a tag and a payload.
  void addCustomEvent(String tag, Map<String, Object?> payload) {
    if (live) {
      RRMobileUpload.addCustomEvent(tag, payload);
    }
    _note('custom event $tag ${jsonEncode(payload)}');
    notifyListeners();
  }

  /// Puts a marker on the recording's timeline.
  void addTimelineMarker(String text) {
    if (live) {
      RRMobileUpload.addAnnotation(RRAnnotation.timelineMarker(text));
    }
    _note('timeline marker $text');
    notifyListeners();
  }

  /// Asks the recorder for a full snapshot that begins a checkout.
  void takeFullSnapshot() {
    if (live) {
      RRMobile.takeFullSnapshot(isCheckout: true);
    }
    _note('full snapshot');
    notifyListeners();
  }

  /// Tells the SDK which screen is in front. The navigation calls it on every change.
  void setScreenName(String name) {
    if (name == _screenName) {
      return;
    }
    _screenName = name;
    if (live) {
      RRMobile.setScreenName(name);
    }
    _note('screen $name');
    notifyListeners();
  }

  /// The catalog's GFX-04 loads a picture whose URL carries a made-up token, which is taken out
  /// of what is recorded.
  static String? _withoutToken(String url, ViewInfo view) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.queryParameters.containsKey('token')) {
      return url;
    }
    final kept = Map<String, List<String>>.of(uri.queryParametersAll)
      ..remove('token');
    return uri.replace(queryParameters: kept).toString();
  }

  /// On Android and iOS the native SDK makes the recording's ID and tells Dart a moment after
  /// the start. The app looks for a few seconds until it has it.
  void _followId() {
    _idTimer?.cancel();
    var tries = 0;
    _idTimer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      final id = RRMobileUpload.getRecordingId();
      if (_phase != RecordingPhase.recording || ++tries > 25) {
        timer.cancel();
      }
      if (id.isNotEmpty &&
          id != _recordingId &&
          _phase == RecordingPhase.recording) {
        _recordingId = id;
        _note('recording $id');
        notifyListeners();
        timer.cancel();
      }
    });
  }

  // Events are counted as they come, and shown at most four times a second, so that the count
  // does not build the app again on every event.
  void _emitted(RREvent event, bool isCheckout, int? sequenceId) {
    _counted++;
    if (isCheckout && event.type == 4) {
      _note('checkout');
    }
    _countTimer ??= Timer(const Duration(milliseconds: 250), () {
      _countTimer = null;
      _eventCount = _counted;
      notifyListeners();
    });
  }

  void _failed(Object error) {
    _problem = '$error';
    _note('error $error');
    // The SDK may report while Flutter builds, when nothing may be marked to build again.
    scheduleMicrotask(notifyListeners);
  }

  void _move(RecordingPhase phase, String call) {
    _phase = phase;
    _note(call);
    notifyListeners();
  }

  void _note(String call) {
    _recent.insert(0, call);
    if (_recent.length > 50) {
      _recent.removeLast();
    }
  }
}
