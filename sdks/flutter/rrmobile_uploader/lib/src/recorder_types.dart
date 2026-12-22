/// The recorder's types that the uploader uses. The one place the uploader's internals reach
/// the recorder; only `rrmobile_recorder_port.dart` calls `RRMobile` itself.
library;

export 'package:rrmobile_recorder/rrmobile_recorder.dart'
    show RREvent, RRAnnotation, RecordOptions, RecordEmit, RecordErrorHandler, RRMobileError;
