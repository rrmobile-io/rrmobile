import 'dart:async';
import 'dart:convert';

import 'package:rrmobile_upload/src/recorder_types.dart';
import 'package:rrmobile_upload/src/allowed_redirects.dart';
import 'package:rrmobile_upload/src/environment.dart';
import 'package:rrmobile_upload/src/network.dart';
import 'package:rrmobile_upload/src/recorder_port.dart';

/// A made-up recorder. Its custom events reach the uploader's emit at once.
class FakeRecorder implements RecorderPort {
  RecordEmit? emit;
  RecordOptions? options;
  int starts = 0;
  int snapshotsAsked = 0;
  final List<String> added = <String>[];
  int clock = 0;

  @override
  String eventFormat = 'wireframe';

  @override
  void Function() record(RecordOptions options, RecordEmit emit) {
    starts++;
    this.options = options;
    this.emit = emit;
    return () {
      if (identical(this.emit, emit)) this.emit = null;
    };
  }

  @override
  void addCustomEvent(String tag, Object? payload) {
    added.add(tag);
    emit?.call(
      RREvent(
        type: 5,
        data: <String, Object?>{'tag': tag, 'payload': payload},
        timestamp: clock,
      ),
      false,
    );
  }

  @override
  void addAnnotation(RRAnnotation annotation) => added.add('annotation');

  @override
  void takeFullSnapshot() => snapshotsAsked++;

  void send(RREvent event, [bool isCheckout = false]) =>
      emit!(event, isCheckout);
}

/// One request to the made-up network.
class FakePost implements PendingPost {
  FakePost(
    this.address,
    this.body,
    this.publicApiKey,
    this.redirects, {
    required this.compressed,
  });

  final Uri address;
  final String body;
  final bool compressed;
  final String publicApiKey;
  final AllowedRedirects redirects;
  final Completer<int> _status = Completer<int>();
  bool cancelled = false;

  @override
  Future<int> get status => _status.future;

  @override
  void cancel() => cancelled = true;

  void answer(int status) {
    if (!_status.isCompleted) _status.complete(status);
  }

  void fail(Object error) {
    if (!_status.isCompleted) _status.completeError(error);
  }

  bool get answered => _status.isCompleted;

  List<Map<String, Object?>> get lines => <Map<String, Object?>>[
    for (final String line in body.split('\n'))
      (jsonDecode(line) as Map<String, Object?>),
  ];
}

/// One WebSocket of the made-up network. The test opens it, sends to it and drops it.
class FakeSocket implements SocketHandle {
  FakeSocket(this.address, this.redirects, this.listener);

  final Uri address;
  final AllowedRedirects redirects;
  final SocketListener listener;
  final List<String> messages = <String>[];
  bool isOpen = false;
  bool closed = false;

  /// The backend accepted the socket.
  void open() {
    isOpen = true;
    listener.onOpen(this);
  }

  /// The backend sends [text].
  void backendSends(String text) => listener.onMessage(this, text);

  /// The socket failed or the backend closed it.
  void drop() {
    isOpen = false;
    listener.onLost(this);
  }

  @override
  bool send(String message) {
    if (!isOpen || closed) return false;
    messages.add(message);
    return true;
  }

  @override
  void close() {
    closed = true;
    isOpen = false;
  }

  List<Map<String, Object?>> get lines => <Map<String, Object?>>[
    for (final String message in messages)
      (jsonDecode(message) as Map<String, Object?>),
  ];
}

/// A made-up network. Every request is answered with [autoStatus] in a microtask, unless it
/// is null: then the test answers it.
class FakeNetwork implements Network {
  final List<FakePost> posts = <FakePost>[];
  final List<FakeSocket> sockets = <FakeSocket>[];
  int? autoStatus = 200;

  /// The answer to a compressed request, when it is another one.
  int? compressedStatus;

  @override
  bool canCompress = true;

  /// Every socket opens as soon as it is asked for, in a microtask.
  bool autoOpen = false;

  @override
  PendingPost post(
    Uri address, {
    required String body,
    required bool compressed,
    required String publicApiKey,
    required AllowedRedirects redirects,
  }) {
    final FakePost post = FakePost(
      address,
      body,
      publicApiKey,
      redirects,
      compressed: compressed,
    );
    posts.add(post);
    final int? status = compressed
        ? compressedStatus ?? autoStatus
        : autoStatus;
    if (status != null) scheduleMicrotask(() => post.answer(status));
    return post;
  }

  @override
  SocketHandle connect(
    Uri address, {
    required AllowedRedirects redirects,
    required SocketListener listener,
  }) {
    final FakeSocket socket = FakeSocket(address, redirects, listener);
    sockets.add(socket);
    if (autoOpen) {
      scheduleMicrotask(() {
        if (!socket.closed) socket.open();
      });
    }
    return socket;
  }

  /// Every event sent by POST, in the order of the requests.
  List<Map<String, Object?>> get posted => <Map<String, Object?>>[
    for (final FakePost post in posts) ...post.lines,
  ];

  /// Every event handed to a socket.
  List<Map<String, Object?>> get streamed => <Map<String, Object?>>[
    for (final FakeSocket socket in sockets) ...socket.lines,
  ];
}

/// Made-up values for the recording's metadata. Counts what is read.
class FakeEnvironment implements UploaderEnvironment {
  FakeEnvironment({this.defaultDomain, this.followsRedirectsItself = false});

  @override
  final String? defaultDomain;

  @override
  final bool followsRedirectsItself;

  int visitorReads = 0;
  int timeZoneReads = 0;
  int screenReads = 0;

  @override
  String? language() => 'en-US';

  @override
  String? timeZone() {
    timeZoneReads++;
    return 'Europe/Berlin';
  }

  @override
  String visitor() {
    visitorReads++;
    return 'visitor-1';
  }

  @override
  ScreenSize? screen() {
    screenReads++;
    return (width: 412, height: 915, devicePixelRatio: 2.625);
  }
}

RREvent metaEvent(int timestamp) => RREvent(
  type: 4,
  data: const <String, Object?>{'width': 412, 'height': 915},
  timestamp: timestamp,
);

RREvent snapshotEvent(int timestamp, [String filler = '']) => RREvent(
  type: 2,
  data: <String, Object?>{
    'node': <String, Object?>{'id': 1, 'text': filler},
  },
  timestamp: timestamp,
);

RREvent changeEvent(int timestamp, [String filler = '']) => RREvent(
  type: 3,
  data: <String, Object?>{'source': 0, 'text': filler},
  timestamp: timestamp,
);

RREvent lifecycleEvent(String state, int timestamp) => RREvent(
  type: 6,
  data: <String, Object?>{
    'plugin': 'rrmobile/lifecycle@1',
    'payload': <String, Object?>{'state': state},
  },
  timestamp: timestamp,
);

String? tagOf(Map<String, Object?> event) {
  final Object? data = event['data'];
  return data is Map ? data['tag'] as String? : null;
}

int? sequenceIdOf(Map<String, Object?> event) => event['sequenceId'] as int?;

Map<String, Object?> payloadOf(Map<String, Object?> event) =>
    ((event['data']! as Map<String, Object?>)['payload']!
        as Map<String, Object?>);

/// The recording ID in a path of the form `/recordings/<id>/events`.
String recordingIdOf(Uri address) => address.pathSegments[1];
