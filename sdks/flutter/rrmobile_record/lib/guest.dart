/// The entries `rrmobile_upload` uses where another recorder owns the recording: the native
/// SDK on Android and iOS (feature spec 012), and rrweb on the web (feature spec 016). They are
/// not for apps, and change without notice: an app calls the uploader's `start`, or
/// `RRMobile.attach`.
library;

import 'dart:convert';

import 'src/event.dart';
import 'src/internal/guest/guest.dart';
import 'src/internal/recorder/recorder.dart';
import 'src/internal/web/web_guest.dart';
import 'src/options.dart';

export 'src/internal/settings/record_settings.dart';
export 'src/internal/settings/settings_reader.dart';

/// The Flutter recorder as the guest of the native recorder.
abstract final class RRMobileGuest {
  /// True where a native recorder owns the recording, and the uploader starts the native one.
  static bool get supported => Guest.supported;

  /// Joins the recording that the uploader starts right after this call, with the options the
  /// app gave it. False, with the reason reported to `errorHandler`, when a recording made in
  /// Dart is active.
  static bool join(RecordOptions options) => Guest.instance.join(own: options);

  static void leave() => Guest.instance.leave();

  /// Called when the Flutter screen's part of a recording begins, whoever started it. The
  /// uploader asks the native side for the recording's ID then.
  static set onRecording(void Function()? listener) =>
      Guest.instance.onRecording = listener;
}

/// The recording that the uploader sends on the web (feature spec 016).
abstract final class RRMobileWebHost {
  /// What the recording's metadata says of events in the wireframe format, and of rrweb's
  /// (rule 64).
  static const String wireframe = 'wireframe';
  static const String rrweb = 'rrweb';

  /// True in a browser.
  static bool get supported => WebGuest.supported;

  /// Starts the recording, and returns what stops it.
  ///
  /// rrweb makes it: Dart starts rrweb, the Flutter screen joins it, and [emit] receives
  /// rrweb's events (rules 22 and 35). rrweb's record build and the converter are the ones the
  /// options name, else the page's own, else the default ones (rule 39). Where a default one
  /// cannot be loaded, the recording is made in Dart, in the wireframe format, as it is off the
  /// web. A script the options name that cannot be loaded is an error, and nothing is recorded
  /// (rule 41).
  ///
  /// [format] is called with [rrweb] or [wireframe] before the first event reaches [emit].
  static void Function() record(
    RecordOptions options,
    RecordEmit emit, {
    required void Function(String format) format,
  }) {
    bool stopped = false;
    bool told = false;
    Object? dart;
    void report(Object error) {
      try {
        options.errorHandler?.call(error);
      } catch (_) {
        // An error handler that throws has nowhere left to report to.
      }
    }

    WebGuest.instance.join(
      own: options,
      emit: (String json, bool isCheckout) {
        if (stopped) {
          return;
        }
        try {
          final Object? decoded = jsonDecode(json);
          if (decoded is! Map<String, Object?>) {
            return;
          }
          final Object? type = decoded['type'];
          final Object? data = decoded['data'];
          final Object? timestamp = decoded['timestamp'];
          if (type is! int || timestamp is! num) {
            return;
          }
          if (!told) {
            told = true;
            format(rrweb);
          }
          emit(
            RREvent(
              type: type,
              data: data is Map<String, Object?>
                  ? data
                  : const <String, Object?>{},
              timestamp: timestamp.toInt(),
            ),
            isCheckout,
          );
        } catch (error) {
          // Nothing thrown here may reach rrweb, which would take it for an error of its own.
          report(error);
        }
      },
      absent: () {
        if (stopped) {
          return;
        }
        format(wireframe);
        dart = Recorder.instance.start(options, emit);
      },
    );
    return () {
      stopped = true;
      final Object? token = dart;
      if (token != null) {
        Recorder.instance.stop(token);
      } else {
        WebGuest.instance.leave();
      }
    };
  }
}
