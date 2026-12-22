import 'package:rrmobile_recorder/rrmobile_recorder.dart';

import 'recorder_port.dart';

/// The real recorder: `RRMobile` of `rrmobile_recorder`.
class RRMobileRecorderPort implements RecorderPort {
  const RRMobileRecorderPort();

  @override
  void Function() record(RecordOptions options, RecordEmit emit) {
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
