/// Sends the recordings of `rrmobile_record` to a backend, by WebSocket and by POST, with the
/// rrweb Cloud protocol.
library;

export 'src/recorder_types.dart'
    show RREvent, RRAnnotation, RecordOptions, RRMobileError;

export 'src/allowed_redirects.dart';
export 'src/rrmobile_upload.dart';
export 'src/upload_options.dart';
