/// The recorder's types that the uploader uses. The one place the uploader's internals reach
/// the recorder; only `rrmobile_record_port.dart` calls `RRMobile` itself. The uploader reads its
/// version, and nothing else of it.
library;

export 'package:rrmobile_record/rrmobile_record.dart'
    show
        RREvent,
        RRAnnotation,
        RecordOptions,
        RecordEmit,
        RecordErrorHandler,
        RRMobileError;
