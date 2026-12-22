/// Sends the recordings of `rrmobile_recorder` to a backend, by WebSocket and by POST, with the
/// rrweb Cloud protocol.
library;

export 'src/recorder_types.dart' show RREvent, RRAnnotation, RecordOptions, RRMobileError;

export 'src/allowed_redirects.dart';
export 'src/rrmobile_uploader.dart';
export 'src/uploader_options.dart';
