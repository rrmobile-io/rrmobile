import 'recorder_types.dart';

/// The recorder, as the uploader uses it. Tests put a made-up recorder behind it.
abstract interface class RecorderPort {
  /// Starts a recording with [options] and returns what stops it.
  void Function() record(RecordOptions options, RecordEmit emit);

  /// The format of the events of the recording that [record] last started: `wireframe`, or
  /// `rrweb` where rrweb makes them, on the web. It is settled before the first event
  /// (specs/feature-specs/016-flutter-on-the-web.md, rule 64).
  String get eventFormat;

  void addCustomEvent(String tag, Object? payload);

  void addAnnotation(RRAnnotation annotation);

  /// Asks for a checkout, after events were dropped (specs/api/uploader.md, Queue limit,
  /// rule 4).
  void takeFullSnapshot();
}
