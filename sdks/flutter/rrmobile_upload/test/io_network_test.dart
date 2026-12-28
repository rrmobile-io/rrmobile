@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/src/allowed_redirects.dart';
import 'package:rrmobile_upload/src/network.dart';
import 'package:rrmobile_upload/src/recorder_types.dart';
import 'package:rrmobile_upload/src/timing.dart';
import 'package:rrmobile_upload/src/transport_io.dart';
import 'package:rrmobile_upload/src/uploader.dart';
import 'package:rrmobile_upload/src/upload_options.dart';

import 'support/fakes.dart';

/// One request the local backend received.
class Received {
  Received(this.request, this.body);

  final HttpRequest request;
  final String body;

  String get path => request.uri.path;
  String? header(String name) => request.headers.value(name);
}

/// A backend on this machine, on a free port: it takes ndjson by POST and opens WebSockets.
class LocalBackend {
  late final HttpServer server;
  final StreamController<Received> posts = StreamController<Received>();
  final StreamController<String> messages = StreamController<String>();
  final List<Uri> upgrades = <Uri>[];
  bool acceptSocket = false;

  /// Where a POST to any other path than `/moved` is sent on, with a 307.
  String? redirectPostsTo;

  /// Where the opening of a WebSocket to any other path than `/moved/ws` is sent on.
  String? redirectSocketsTo;

  late final StreamIterator<Received> _posts = StreamIterator<Received>(
    posts.stream,
  );
  late final StreamIterator<String> _messages = StreamIterator<String>(
    messages.stream,
  );

  String get origin => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest request) async {
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      upgrades.add(request.uri);
      final String? to = redirectSocketsTo;
      if (to != null && request.uri.path != '/moved/ws') {
        request.response
          ..statusCode = 307
          ..headers.set(HttpHeaders.locationHeader, to);
        await request.response.close();
        return;
      }
      if (!acceptSocket) {
        request.response.statusCode = 404;
        await request.response.close();
        return;
      }
      final WebSocket socket = await WebSocketTransformer.upgrade(request);
      socket.listen((Object? data) => messages.add(data! as String));
      return;
    }
    final bool packed = request.headers.value('content-encoding') == 'gzip';
    final String body = await utf8.decodeStream(
      packed ? gzip.decoder.bind(request) : request,
    );
    final String? to = redirectPostsTo;
    if (to != null && request.uri.path != '/moved') {
      request.response
        ..statusCode = 307
        ..headers.set(HttpHeaders.locationHeader, to);
      await request.response.close();
      return;
    }
    posts.add(Received(request, body));
    // Every answer sets a cookie. The uploader keeps none.
    request.response
      ..statusCode = 200
      ..headers.add(HttpHeaders.setCookieHeader, 'sid=abc123; Path=/')
      ..write('{"ok":true}');
    await request.response.close();
  }

  Future<Received> nextPost() async {
    final bool has = await _posts.moveNext().timeout(
      const Duration(seconds: 5),
    );
    if (!has) throw StateError('No POST arrived');
    return _posts.current;
  }

  Future<Map<String, Object?>> nextMessage() async {
    final bool has = await _messages.moveNext().timeout(
      const Duration(seconds: 5),
    );
    if (!has) throw StateError('No WebSocket message arrived');
    return jsonDecode(_messages.current) as Map<String, Object?>;
  }

  Future<void> close() => server.close(force: true);
}

void main() {
  late LocalBackend backend;
  late FakeRecorder recorder;
  late List<Object> errors;

  setUp(() async {
    backend = LocalBackend();
    await backend.start();
    recorder = FakeRecorder();
    errors = <Object>[];
  });

  tearDown(() => backend.close());

  Uploader uploader() => Uploader(
    recorder: recorder,
    network: IoNetwork.new,
    environment: FakeEnvironment(),
    timing: Timing(leastWait: 1, reconnectFirst: 50),
  );

  UploadOptions options({
    AllowedRedirects allowedRedirects = AllowedRedirects.any,
    int sendInterval = 50,
  }) => UploadOptions(
    serverUrl: '${backend.origin}/recordings/{recordingId}/events/ws',
    publicApiKey: 'key_1',
    allowedRedirects: allowedRedirects,
    sendInterval: sendInterval,
    maxRetryInterval: 200,
    requestTimeout: 2000,
    record: RecordOptions(errorHandler: errors.add),
  );

  List<Map<String, Object?>> lines(Received post) => <Map<String, Object?>>[
    for (final String line in post.body.split('\n'))
      jsonDecode(line) as Map<String, Object?>,
  ];

  test(
    'events arrive by POST as ndjson with the key, and no cookie is sent back',
    () async {
      final Uploader up = uploader();
      up.start(options());
      final String id = up.getRecordingId();
      recorder.send(metaEvent(1000));
      recorder.send(snapshotEvent(1001));

      final Received first = await backend.nextPost();
      expect(first.request.method, 'POST');
      expect(first.path, '/recordings/$id/events');
      expect(first.request.uri.queryParameters, isEmpty);
      expect(first.header(HttpHeaders.authorizationHeader), 'Bearer key_1');
      expect(
        first.header(HttpHeaders.contentTypeHeader),
        'application/x-ndjson',
      );
      expect(first.request.cookies, isEmpty);
      expect(lines(first).map(sequenceIdOf), <int?>[null, 0, 1]);
      expect(tagOf(lines(first).first), 'recording-meta');

      // The backend's answer set a cookie. The request after it does not carry it.
      recorder.send(changeEvent(1100));
      final Received second = await backend.nextPost();
      expect(second.request.cookies, isEmpty);
      expect(second.header(HttpHeaders.cookieHeader), isNull);
      expect(lines(second).map(sequenceIdOf), <int>[2]);

      // The socket was tried first, with the key as its token.
      expect(
        backend.upgrades.first.toString(),
        '/recordings/$id/events/ws?token=key_1',
      );
      up.stop(resetRecordingId: true);
      expect(tagOf(lines(await backend.nextPost()).single), 'close-permanent');
      expect(errors, isEmpty);
    },
  );

  test('events stream over the WebSocket', () async {
    backend.acceptSocket = true;
    final Uploader up = uploader();
    // Long enough for the socket to open first on a busy machine.
    up.start(options(sendInterval: 5000));
    recorder.send(metaEvent(1000));
    recorder.send(snapshotEvent(1001));
    expect(tagOf(await backend.nextMessage()), 'recording-meta');
    expect(sequenceIdOf(await backend.nextMessage()), 0);
    expect(sequenceIdOf(await backend.nextMessage()), 1);
    recorder.send(changeEvent(1100));
    expect(sequenceIdOf(await backend.nextMessage()), 2);
    up.stop(resetRecordingId: false);
    expect(tagOf(await backend.nextMessage()), 'close-temporary');
  });

  test(
    'the opening of the socket follows a redirect to the same host only',
    () async {
      backend
        ..acceptSocket = true
        ..redirectSocketsTo = '/moved/ws';
      final Uploader up = uploader();
      up.start(
        options(
          allowedRedirects: AllowedRedirects.sameHost,
          sendInterval: 5000,
        ),
      );
      recorder.send(metaEvent(1000));
      expect(tagOf(await backend.nextMessage()), 'recording-meta');
      expect(
        backend.upgrades.map((Uri uri) => uri.path),
        contains('/moved/ws'),
      );
      up.stop(resetRecordingId: true);
      await backend.nextMessage();

      // No redirect is followed: the socket does not open, and the events go by POST.
      backend.upgrades.clear();
      up.start(options(allowedRedirects: AllowedRedirects.none));
      recorder.send(metaEvent(2000));
      expect(tagOf(lines(await backend.nextPost()).first), 'recording-meta');
      expect(
        backend.upgrades.where((Uri uri) => uri.path.startsWith('/moved')),
        isEmpty,
      );
      up.stop(resetRecordingId: true);
    },
  );

  group('IoNetwork redirects of a POST', () {
    late LocalBackend other;

    setUp(() async {
      other = LocalBackend();
      await other.start();
    });

    tearDown(() => other.close());

    Future<int> post(AllowedRedirects redirects) => IoNetwork()
        .post(
          Uri.parse('${backend.origin}/recordings/abc/events'),
          body: '{"a":1}',
          compressed: false,
          publicApiKey: 'key_1',
          redirects: redirects,
        )
        .status;

    test('a compressed request says so, also through a redirect', () async {
      backend.redirectPostsTo = '${backend.origin}/moved';
      final String body = '{"a":"Übersicht"}\n' * 5000;
      final int status = await IoNetwork()
          .post(
            Uri.parse('${backend.origin}/recordings/abc/events'),
            body: body,
            compressed: true,
            publicApiKey: 'key_1',
            redirects: AllowedRedirects.any,
          )
          .status;
      expect(status, 200);
      final Received post = await backend.nextPost();
      expect(post.path, '/moved');
      expect(post.header('content-encoding'), 'gzip');
      expect(int.parse(post.header('content-length')!), lessThan(2000));
      expect(post.body, body);
    });

    test('any follows to another host, without the key', () async {
      backend.redirectPostsTo = '${other.origin}/elsewhere';
      expect(await post(AllowedRedirects.any), 200);
      final Received received = await other.nextPost();
      expect(received.body, '{"a":1}');
      expect(received.header(HttpHeaders.authorizationHeader), isNull);
    });

    test(
      'sameHost follows to the same host with the key, and not to another',
      () async {
        backend.redirectPostsTo = '${other.origin}/elsewhere';
        expect(await post(AllowedRedirects.sameHost), 307);

        backend.redirectPostsTo = '/moved';
        expect(await post(AllowedRedirects.sameHost), 200);
        final Received moved = await backend.nextPost();
        expect(moved.path, '/moved');
        expect(moved.header(HttpHeaders.authorizationHeader), 'Bearer key_1');
      },
    );

    test('none follows no redirect', () async {
      backend.redirectPostsTo = '/moved';
      expect(await post(AllowedRedirects.none), 307);
    });
  });

  test(
    'a socket the backend does not upgrade is lost, and a closed one tells nothing',
    () async {
      final Completer<void> lost = Completer<void>();
      final _Listener listener = _Listener(whenLost: lost.complete);
      IoNetwork().connect(
        Uri.parse('ws://127.0.0.1:${backend.server.port}/ws'),
        redirects: AllowedRedirects.any,
        listener: listener,
      );
      await lost.future.timeout(const Duration(seconds: 5));
      expect(listener.opened, isFalse);

      backend.acceptSocket = true;
      final _Listener quiet = _Listener();
      IoNetwork()
          .connect(
            Uri.parse('ws://127.0.0.1:${backend.server.port}/ws'),
            redirects: AllowedRedirects.any,
            listener: quiet,
          )
          .close();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(quiet.opened, isFalse);
      expect(quiet.lost, isFalse);
    },
  );
}

class _Listener implements SocketListener {
  _Listener({this.whenLost});

  final void Function()? whenLost;
  bool opened = false;
  bool lost = false;

  @override
  void onOpen(SocketHandle socket) => opened = true;

  @override
  void onMessage(SocketHandle socket, String message) {}

  @override
  void onLost(SocketHandle socket) {
    lost = true;
    whenLost?.call();
  }
}
