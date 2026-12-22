import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:rrmobile_recorder/rrmobile_recorder.dart';
import 'package:rrmobile_uploader/rrmobile_uploader.dart';

/// Where a recording is in its life.
enum RecordingPhase { idle, recording, paused, stopped }

/// The one place the rest of the app talks to the Flutter SDK in sdks/flutter.
///
/// The app records through the uploader, which sends each recording to the collector service
/// of this repo. The uploader also hands every event to [_emitted], which counts it for the
/// SDK section.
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

  /// The last calls made, newest first, for the SDK section's log.
  List<String> get recent => List<String>.unmodifiable(_recent);

  /// Called once, when the app starts.
  void startAtLaunch() => start();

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
    if (live) {
      RRMobileUploader.start(
        UploaderOptions(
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
          emit: _emitted,
        ),
      );
      // A recording that starts in the middle of the app does not know which screen this is.
      if (_screenName.isNotEmpty) {
        RRMobile.setScreenName(_screenName);
      }
      recordingId = RRMobileUploader.getRecordingId();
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
    if (live) {
      RRMobileUploader.stop();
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
    if (live) {
      RRMobileUploader.stop(resetRecordingId: true);
    }
    _move(RecordingPhase.stopped, 'stop');
  }

  /// Sends a custom event with a tag and a payload.
  void addCustomEvent(String tag, Map<String, Object?> payload) {
    if (live) {
      RRMobileUploader.addCustomEvent(tag, payload);
    }
    _note('custom event $tag ${jsonEncode(payload)}');
    notifyListeners();
  }

  /// Puts a marker on the recording's timeline.
  void addTimelineMarker(String text) {
    if (live) {
      RRMobileUploader.addAnnotation(RRAnnotation.timelineMarker(text));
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
    final kept = Map<String, List<String>>.of(uri.queryParametersAll)..remove('token');
    return uri.replace(queryParameters: kept).toString();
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
