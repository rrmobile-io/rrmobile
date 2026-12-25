import 'recorder_types.dart';

// The types of the recorder's events (specs/format/events.md) that the uploader looks at.

const int fullSnapshotEvent = 2;
const int metaEvent = 4;
const int customEventType = 5;
const int pluginEvent = 6;
const int annotationEvent = 8;

RREvent customEvent(String tag, Object? payload, int timestamp) => RREvent(
  type: customEventType,
  data: <String, Object?>{'tag': tag, 'payload': payload},
  timestamp: timestamp,
);

bool isRecordingMeta(RREvent event) =>
    event.type == customEventType && event.data['tag'] == 'recording-meta';

/// `background` or `foreground` for one of the recorder's lifecycle events
/// (specs/api/uploader.md, Recording ID, rule 5).
String? lifecycleOf(RREvent event) {
  if (event.type != pluginEvent ||
      event.data['plugin'] != 'rrmobile/lifecycle@1') {
    return null;
  }
  final Object? payload = event.data['payload'];
  if (payload is! Map) return null;
  final Object? state = payload['state'];
  return state is String ? state : null;
}

/// A payload as it is now, so a later change by the app does not reach an event that is
/// still waiting (Before the recording starts, rule 2).
Object? copyOf(Object? value) {
  if (value is Map) {
    return <String, Object?>{
      for (final MapEntry<Object?, Object?> entry in value.entries)
        '${entry.key}': copyOf(entry.value),
    };
  }
  if (value is Iterable) {
    return <Object?>[for (final Object? item in value) copyOf(item)];
  }
  return value;
}
