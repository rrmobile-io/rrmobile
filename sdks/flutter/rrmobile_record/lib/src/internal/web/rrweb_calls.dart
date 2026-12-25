import 'dart:convert';

import '../../event.dart';
import '../guest/host_calls.dart';
import '../recorder/pipeline.dart';
import '../recorder/recorder.dart';
import 'web_guest.dart';
import 'web_port.dart';

/// The app's calls that are rrweb's on the web, while the Flutter view has joined it (rules 32
/// and 33).
class RrwebCalls implements HostCalls {
  RrwebCalls(
    this._guest, {
    required this._port,
    required this._view,
    required this._report,
  });

  final WebGuest _guest;
  final WebPort? Function() _port;

  /// The view that is recorded, as the script knows it.
  final String? Function() _view;
  final void Function(Object error) _report;

  /// Adds one event to rrweb's recording.
  void event(int type, Map<String, Object?> data, {required bool convert}) {
    final WebPort? port = _port();
    // A Dart plugin may observe something while its recording still begins.
    if (port == null || !_guest.joined || !port.recording) {
      return;
    }
    try {
      port.event(
        _view() ?? '',
        jsonEncode(<String, Object?>{'type': type, 'data': data}),
        convert: convert,
      );
    } catch (error) {
      // A payload that is not JSON.
      _report(error);
    }
  }

  /// Adds nothing on the web yet. A screen change is a meta event with the screen's name and
  /// then a full snapshot (specs/format/index.md), and rrweb's player starts from the last meta
  /// event before the time it is sent to: a meta event that no snapshot of the page follows
  /// leaves its replay empty. What a screen's name becomes in rrweb's stream is an open
  /// question (specs/open-questions.md).
  @override
  void setScreenName(String name) {}

  @override
  void addCustomEvent(String tag, Object? payload) => event(
    Pipeline.eventCustom,
    <String, Object?>{'tag': tag, 'payload': payload},
    convert: false,
  );

  @override
  void addAnnotation(RRAnnotation annotation) => event(
    Pipeline.eventAnnotation,
    <String, Object?>{'type': annotation.type, 'text': ?annotation.text},
    convert: true,
  );

  /// rrweb's own full snapshot when Dart started rrweb. With `attach` the recording is the
  /// page's: the guest hands over its whole subtree again, and no snapshot of the page is taken.
  @override
  void takeFullSnapshot({required bool isCheckout}) {
    if (!_guest.recording) {
      return;
    }
    if (_guest.startedRrweb) {
      _port()?.takeFullSnapshot(isCheckout);
    } else {
      Recorder.instance.guestTreeWanted();
    }
  }
}
