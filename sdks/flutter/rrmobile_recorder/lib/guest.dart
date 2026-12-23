/// The entry `rrmobile_uploader` uses where the native SDK owns the recording, on Android and
/// iOS (feature spec 012). It is not for apps, and changes without notice: an app calls the
/// uploader's `start`, or `RRMobile.attach`.
library;

import 'src/internal/guest.dart';
import 'src/options.dart';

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
