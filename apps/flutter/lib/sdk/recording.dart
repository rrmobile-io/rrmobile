import 'package:flutter/foundation.dart';

/// Where a recording is in its life.
enum RecordingPhase { idle, recording, paused, stopped }

/// The one place the rest of the app talks to the Flutter SDK in sdks/flutter.
///
/// The SDK does not exist yet, so this records nothing: it only keeps the state the app shows,
/// so the screens that start, pause and stop a recording can be built and checked now.
class Recording extends ChangeNotifier {
  Recording._();

  static final Recording instance = Recording._();

  /// The app's name in a recording's metadata.
  static const String app = 'flutter';

  RecordingPhase _phase = RecordingPhase.idle;
  String _screenName = '';
  int _eventCount = 0;
  final List<String> _recent = <String>[];

  RecordingPhase get phase => _phase;

  /// The name of the screen in front, such as `catalog/TXT`.
  String get screenName => _screenName;

  /// How many events the recording has made. Always 0 until the SDK exists.
  int get eventCount => _eventCount;

  /// The last calls made, newest first, for the SDK section's log.
  List<String> get recent => List<String>.unmodifiable(_recent);

  void start() => _move(RecordingPhase.recording, 'start');

  void pause() => _move(RecordingPhase.paused, 'pause');

  void resume() => _move(RecordingPhase.recording, 'resume');

  void stop() => _move(RecordingPhase.stopped, 'stop');

  /// Sends a custom event with a tag and a payload.
  void addCustomEvent(String tag, Map<String, Object?> payload) {
    _note('addCustomEvent($tag)');
    notifyListeners();
  }

  /// Tells the SDK which screen is in front.
  void setScreenName(String name) {
    if (name == _screenName) {
      return;
    }
    _screenName = name;
    _note('setScreenName($name)');
    notifyListeners();
  }

  void _move(RecordingPhase phase, String call) {
    _phase = phase;
    if (phase == RecordingPhase.recording && call == 'start') {
      _eventCount = 0;
    }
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
