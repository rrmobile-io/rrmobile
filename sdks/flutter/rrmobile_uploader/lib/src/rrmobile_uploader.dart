import 'package:flutter/foundation.dart';

import 'environment.dart';
import 'network.dart';
import 'recorder_types.dart';
import 'rrmobile_recorder_port.dart';
import 'uploader.dart';
import 'uploader_options.dart';

/// The uploader: it starts the recorder, gives the recording an ID and sends its events to a
/// backend with the rrweb Cloud protocol. The contract is in specs/api/uploader.md, and how it
/// looks in Dart in specs/platforms/flutter.md, Uploader.
///
/// An app that uses the uploader does not call `RRMobile.record` itself. Every call belongs on
/// the root isolate, and none throws: what goes wrong is reported to the record option
/// `errorHandler`, and a failed request is written with `debugPrint`.
abstract final class RRMobileUploader {
  /// The version of this package, sent as `recordVersion`.
  static const String version = uploaderVersion;

  static Uploader? _instance;

  // Made when first used, so an app that never starts the uploader pays for nothing.
  static Uploader get _uploader => _instance ??= Uploader(
    recorder: const RRMobileRecorderPort(),
    network: createNetwork,
    environment: FlutterEnvironment(),
    log: _log,
  );

  /// Starts the recorder and starts sending its events. When the uploader is already started,
  /// it is stopped first as `stop()` does.
  static void start(UploaderOptions options) => _guard(() => _uploader.start(options), options);

  /// Stops the recorder and closes the recording. With [resetRecordingId] the next [start]
  /// begins a new recording; without it the next [start] carries on with the same one.
  static void stop({bool resetRecordingId = false}) =>
      _guard(() => _uploader.stop(resetRecordingId: resetRecordingId));

  /// The recording ID. When there is none yet, this makes the one the next [start] uses.
  static String getRecordingId() => _uploader.getRecordingId();

  /// Adds a custom event. Before the recording has started, the event is kept with the time of
  /// this call and sent once it has.
  static void addCustomEvent(String tag, [Object? payload]) =>
      _guard(() => _uploader.addCustomEvent(tag, payload));

  /// Adds a caption or a timeline marker. Kept like a custom event before the recording has
  /// started.
  static void addAnnotation(RRAnnotation annotation) =>
      _guard(() => _uploader.addAnnotation(annotation));

  /// Adds to the recording's metadata. Values are strings, numbers and booleans.
  static void addMeta(Map<String, Object> payload) =>
      _guard(() => _uploader.addCustomEvent('recording-meta', payload));

  /// Adds metadata for the current screen. Values are strings, numbers and booleans.
  static void addPageviewMeta(Map<String, Object> payload) =>
      _guard(() => _uploader.addCustomEvent('pageview-meta', payload));

  /// The uploader never throws into the app (specs/api/uploader.md, Errors, rule 1).
  static void _guard(void Function() call, [UploaderOptions? options]) {
    try {
      call();
    } catch (error) {
      try {
        final RecordErrorHandler? handler = options?.record.errorHandler;
        if (handler != null) {
          handler(error);
        } else {
          _log('uploader', error);
        }
      } catch (_) {
        // An error handler that throws must not reach the app.
      }
    }
  }

  /// Specs/platforms/flutter.md, Uploader, rule 8.
  static void _log(String message, Object? error) =>
      debugPrint(error == null ? 'rrmobile: $message' : 'rrmobile: $message: $error');
}
