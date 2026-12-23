import 'package:rrmobile_recorder/guest.dart';
import 'package:rrmobile_recorder/rrmobile_recorder.dart';

import 'recorder_port.dart';

/// The real recorder: `RRMobile` of `rrmobile_recorder`. On the web the recording is rrweb's
/// where the page has what that takes (specs/feature-specs/016-flutter-on-the-web.md).
class RRMobileRecorderPort implements RecorderPort {
  String _eventFormat = RRMobileWebHost.wireframe;

  @override
  String get eventFormat => _eventFormat;

  @override
  void Function() record(RecordOptions options, RecordEmit emit) {
    _eventFormat = RRMobileWebHost.wireframe;
    if (RRMobileWebHost.supported) {
      return RRMobileWebHost.record(
        options,
        emit,
        format: (String format) => _eventFormat = format,
      );
    }
    final StopHandle handle = RRMobile.record(emit: emit, options: options);
    return handle.stop;
  }

  @override
  void addCustomEvent(String tag, Object? payload) => RRMobile.addCustomEvent(tag, payload);

  @override
  void addAnnotation(RRAnnotation annotation) => RRMobile.addAnnotation(annotation);

  @override
  void takeFullSnapshot() => RRMobile.takeFullSnapshot(isCheckout: true);
}
