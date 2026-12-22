import 'recorder_types.dart';

/// The recorder, as the uploader uses it. Tests put a made-up recorder behind it.
abstract interface class RecorderPort {
  /// Starts a recording with [options] and returns what stops it.
  void Function() record(RecordOptions options, RecordEmit emit);

  void addCustomEvent(String tag, Object? payload);

  void addAnnotation(RRAnnotation annotation);

  /// Asks for a checkout, after events were dropped (specs/api/uploader.md, Queue limit,
  /// rule 4).
  void takeFullSnapshot();
}
