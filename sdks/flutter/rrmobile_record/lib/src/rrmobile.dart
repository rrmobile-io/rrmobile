import 'dart:async';

import 'event.dart';
import 'internal/guest/guest.dart';
import 'internal/recorder/recorder.dart';
import 'internal/web/web_guest.dart';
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
  static const String version = '0.2.0';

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

  /// Joins the recording that the app's native code started, in Kotlin or Swift, so the
  /// Flutter screen is in it. It may be called before that recording starts. The handle leaves
  /// the recording, and the Flutter screen is then a placeholder in it.
  ///
  /// On the web it joins the recording that the page started with rrweb in JavaScript, with
  /// rrmobile's plugin in its `plugins`. The handle leaves it, and rrweb goes on.
  ///
  /// An app that starts the recording from Dart, with the uploader's `start`, has joined
  /// already. On macOS, Windows and Linux there is no recording to join: this does nothing
  /// there, and so does its handle.
  static StopHandle attach({AttachOptions options = const AttachOptions()}) {
    if (WebGuest.supported) {
      if (!WebGuest.instance.join(attach: options)) {
        return StopHandle._(() {});
      }
      bool left = false;
      return StopHandle._(() {
        if (!left) {
          left = true;
          WebGuest.instance.leave();
        }
      });
    }
    if (!Guest.supported || !Guest.instance.join(attach: options)) {
      return StopHandle._(() {});
    }
    bool left = false;
    return StopHandle._(() {
      if (!left) {
        left = true;
        Guest.instance.leave();
      }
    });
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
