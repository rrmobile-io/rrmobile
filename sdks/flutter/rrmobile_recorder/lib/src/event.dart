import 'package:flutter/foundation.dart';

/// One event of a recording, as `specs/format/events.md` defines it.
///
/// [data] holds strings, numbers, booleans, lists and maps only, so [toJson] gives a map that
/// `jsonEncode` takes.
@immutable
class RREvent {
  const RREvent({
    required this.type,
    required this.data,
    required this.timestamp,
  });

  /// The kind of event, with rrweb's numbers: 2 is a full snapshot, 3 an incremental one,
  /// 4 the meta event, 5 a custom event, 6 a plugin event and 8 an annotation.
  final int type;

  final Map<String, Object?> data;

  /// Milliseconds since 1970, UTC.
  final int timestamp;

  /// The event as one JSON object.
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'data': data,
    'timestamp': timestamp,
  };

  @override
  String toString() => 'RREvent(type: $type, timestamp: $timestamp)';
}

/// An event together with whether it begins a checkout: what a `Stream` of a recording holds.
@immutable
class RecordedEvent {
  const RecordedEvent(this.event, {required this.isCheckout});

  final RREvent event;
  final bool isCheckout;
}

/// A note the app adds to a recording: a caption shown while it plays, or a marker on the
/// timeline.
@immutable
class RRAnnotation {
  /// A caption. With no [text] it takes the caption away.
  const RRAnnotation.caption([this.text]) : type = 'caption';

  /// A marker on the timeline.
  const RRAnnotation.timelineMarker(String this.text) : type = 'timelineMarker';

  /// `caption` or `timelineMarker`, as the format names them.
  final String type;
  final String? text;
}
