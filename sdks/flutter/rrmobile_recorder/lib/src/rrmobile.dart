import 'dart:async';

import 'event.dart';
import 'internal/recorder.dart';
import 'options.dart';

/// Stops the recording that `RRMobile.record` started. Calling it a second time does nothing.
class StopHandle {
  StopHandle._(this._stop);

  final void Function() _stop;

  void call() => _stop();

  void stop() => _stop();
}

/// The recorder's API, as `specs/api/recorder.md` defines it and `specs/platforms/flutter.md`
/// writes it in Dart.
abstract final class RRMobile {
  /// The version of this package.
  static const String version = '0.1.0';

  /// Starts a recording. Every event goes to [emit], in order. Only one recording can be active
  /// in a process: a second call reports an error to `errorHandler` and starts nothing.
  static StopHandle record({
    required RecordEmit emit,
    RecordOptions options = const RecordOptions(),
  }) {
    final Object? token = Recorder.instance.start(options, emit);
    return StopHandle._(() {
      if (token != null) {
        Recorder.instance.stop(token);
      }
    });
  }

  /// The events of a recording as a stream. Listening starts the recording, and cancelling the
  /// subscription stops it.
  static Stream<RecordedEvent> recordAsStream([
    RecordOptions options = const RecordOptions(),
  ]) {
    late final StreamController<RecordedEvent> controller;
    StopHandle? stop;
    controller = StreamController<RecordedEvent>(
      onListen: () {
        final Object? token = Recorder.instance.start(
          options,
          (RREvent event, bool isCheckout) =>
              controller.add(RecordedEvent(event, isCheckout: isCheckout)),
        );
        if (token == null) {
          controller.close();
          return;
        }
        stop = StopHandle._(() => Recorder.instance.stop(token));
      },
      onCancel: () => stop?.call(),
    );
    return controller.stream;
  }

  /// Names the screen in front. A change of name is a screen change.
  static void setScreenName(String name) =>
      Recorder.instance.setScreenName(name);

  /// Adds a custom event. [payload] holds strings, numbers, booleans, lists and maps.
  static void addCustomEvent(String tag, [Object? payload]) =>
      Recorder.instance.addCustomEvent(tag, payload);

  static void addAnnotation(RRAnnotation annotation) =>
      Recorder.instance.addAnnotation(annotation);

  /// Emits a full snapshot now. With [isCheckout] it begins a checkout.
  static void takeFullSnapshot({bool isCheckout = false}) =>
      Recorder.instance.takeFullSnapshot(isCheckout: isCheckout);
}
