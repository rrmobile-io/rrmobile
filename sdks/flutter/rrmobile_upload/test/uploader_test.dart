import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/src/recorder_types.dart';
import 'package:rrmobile_upload/src/allowed_redirects.dart';
import 'package:rrmobile_upload/src/recording_metadata.dart';
import 'package:rrmobile_upload/src/checked_options.dart';
import 'package:rrmobile_upload/src/timing.dart';
import 'package:rrmobile_upload/src/uploader.dart';
import 'package:rrmobile_upload/src/upload_options.dart';

import 'support/fakes.dart';

/// The uploader with a made-up recorder and network, on a made-up clock. The cases follow the
/// Android uploader's tests and specs/api/uploader.md.
void main() {
  late FakeRecorder recorder;
  late FakeNetwork network;
  late FakeEnvironment environment;
  late List<Object> errors;
  late List<(RREvent, bool, int?)> emitted;
  late int clock;

  setUp(() {
    recorder = FakeRecorder();
    network = FakeNetwork();
    environment = FakeEnvironment();
    errors = <Object>[];
    emitted = <(RREvent, bool, int?)>[];
    clock = 1000;
  });

  Timing timing() => Timing(leastWait: 1, reconnectFirst: 50);

  Uploader uploader({Timing? with_}) => Uploader(
    recorder: recorder,
    network: () => network,
    environment: environment,
    timing: with_ ?? timing(),
    now: () => clock,
  );

  UploadOptions options({
    String serverUrl =
        'http://127.0.0.1:4100/recordings/{recordingId}/events/ws',
    Map<String, Object> meta = const <String, Object>{},
    int sessionTimeout = 1800000,
    int maxQueueBytes = 10000000,
    int sendInterval = 100,
    int maxRetryInterval = 400,
    int requestTimeout = 2000,
    int maxRequestBytes = 65000,
    int maxSocketMessageBytes = 1000000,
    bool includePii = false,
    AllowedRedirects allowedRedirects = AllowedRedirects.any,
    String? domain,
    String? visitor,
  }) => UploadOptions(
    serverUrl: serverUrl,
    publicApiKey: 'key_1',
    meta: meta,
    sessionTimeout: sessionTimeout,
    maxQueueBytes: maxQueueBytes,
    sendInterval: sendInterval,
    maxRetryInterval: maxRetryInterval,
    requestTimeout: requestTimeout,
    maxRequestBytes: maxRequestBytes,
    maxSocketMessageBytes: maxSocketMessageBytes,
    allowedRedirects: allowedRedirects,
    domain: domain,
    visitor: visitor,
    record: RecordOptions(errorHandler: errors.add, includePii: includePii),
    emit: (RREvent event, bool isCheckout, int? sequenceId) =>
        emitted.add((event, isCheckout, sequenceId)),
  );

  List<int?> ids(List<Map<String, Object?>> events) =>
      events.map(sequenceIdOf).toList();

  group('recording ID', () {
    test('is a random UUID in lowercase that the next start uses', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        final String id = up.getRecordingId();
        expect(
          id,
          matches(
            RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
            ),
          ),
        );
        up.start(options());
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 200));
        expect(recordingIdOf(network.posts.first.address), id);
        expect(up.getRecordingId(), id);

        up.stop(resetRecordingId: true);
        expect(up.getRecordingId(), isNot(id));
      });
    });

    test('stop(true) without a start still forgets it', () {
      final Uploader up = uploader();
      final String id = up.getRecordingId();
      up.stop(resetRecordingId: false);
      expect(up.getRecordingId(), id);
      up.stop(resetRecordingId: true);
      expect(up.getRecordingId(), isNot(id));
    });
  });

  group('sending by POST', () {
    test(
      'nothing is sent before the recorder emits; then recording-meta comes first',
      () {
        fakeAsync((FakeAsync async) {
          final Uploader up = uploader();
          up.start(options());
          final String id = up.getRecordingId();
          async.elapse(const Duration(seconds: 1));
          expect(network.posts, isEmpty);
          expect(network.sockets, isEmpty);

          recorder.send(metaEvent(1000), true);
          recorder.send(snapshotEvent(1001), true);
          recorder.send(changeEvent(1100));
          async.elapse(const Duration(milliseconds: 150));

          final List<Map<String, Object?>> lines = network.posted;
          expect(lines, hasLength(4));
          expect(network.posts.first.address.path, '/recordings/$id/events');
          expect(network.posts.first.address.queryParameters, isEmpty);
          expect(tagOf(lines[0]), 'recording-meta');
          expect(lines[0].containsKey('sequenceId'), isFalse);
          expect(
            lines.skip(1).map((Map<String, Object?> e) => e['type']),
            <int>[4, 2, 3],
          );
          expect(ids(lines.skip(1).toList()), <int>[0, 1, 2]);
          expect(lines[3]['timestamp'], 1100);
          expect(network.posts.first.publicApiKey, 'key_1');
          // The socket was tried first, with the key as its token.
          expect(
            network.sockets.single.address.toString(),
            'ws://127.0.0.1:4100/recordings/$id/events/ws?token=key_1',
          );
          expect(emitted.map(((RREvent, bool, int?) e) => e.$3), <int>[
            0,
            1,
            2,
          ]);
          expect(emitted.map(((RREvent, bool, int?) e) => e.$2), <bool>[
            true,
            true,
            false,
          ]);
          expect(errors, isEmpty);
        });
      },
    );

    test('the queue is looked at 5 seconds after an event enters it', () {
      fakeAsync((FakeAsync async) {
        uploader(with_: Timing(reconnectFirst: 500)).start(
          const UploadOptions(
            serverUrl: 'http://127.0.0.1:4100/recordings/{recordingId}/events',
            publicApiKey: 'key_1',
          ),
        );
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 4999));
        expect(network.posts, isEmpty);
        async.elapse(const Duration(milliseconds: 1));
        expect(network.posts, hasLength(1));
      });
    });

    test(
      'a failed POST is sent again, after a wait that doubles up to the most',
      () {
        fakeAsync((FakeAsync async) {
          network.autoStatus = 500;
          uploader().start(options());
          recorder.send(metaEvent(1000));
          recorder.send(snapshotEvent(1001));
          final List<int> times = <int>[];
          for (int i = 0; i < 5; i++) {
            final int before = network.posts.length;
            int waited = 0;
            while (network.posts.length == before) {
              async.elapse(const Duration(milliseconds: 10));
              waited += 10;
            }
            times.add(waited);
          }
          // 100, then 200, 400, and no more than 400.
          expect(times, <int>[100, 200, 400, 400, 400]);
          expect(
            network.posts.map((FakePost p) => p.body).toSet(),
            hasLength(1),
          );

          network.autoStatus = 200;
          recorder.send(changeEvent(1100));
          async.elapse(const Duration(milliseconds: 500));
          final FakePost last = network.posts.last;
          expect(ids(last.lines), <int?>[null, 0, 1, 2]);
          expect(last.body.startsWith(network.posts.first.body), isTrue);
          // A request that succeeds sets the wait back.
          final int count = network.posts.length;
          recorder.send(changeEvent(1200));
          async.elapse(const Duration(milliseconds: 100));
          expect(network.posts, hasLength(count + 1));
        });
      },
    );

    test('the wait is never shorter than the send interval', () {
      fakeAsync((FakeAsync async) {
        network.autoStatus = 500;
        uploader().start(options(sendInterval: 300, maxRetryInterval: 1));
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 599));
        expect(network.posts, hasLength(1));
        async.elapse(const Duration(milliseconds: 1));
        expect(network.posts, hasLength(2));
      });
    });

    test('a request with no answer in time is given up and sent again', () {
      fakeAsync((FakeAsync async) {
        network.autoStatus = null;
        uploader().start(options());
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 100));
        expect(network.posts, hasLength(1));
        async.elapse(const Duration(milliseconds: 1999));
        expect(network.posts.single.cancelled, isFalse);
        async.elapse(const Duration(milliseconds: 1));
        expect(network.posts.single.cancelled, isTrue);
        async.elapse(const Duration(milliseconds: 200));
        expect(network.posts, hasLength(2));
        expect(network.posts[1].body, network.posts[0].body);
      });
    });

    test('an error with no answer counts as a failure', () {
      fakeAsync((FakeAsync async) {
        network.autoStatus = null;
        uploader().start(options());
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 100));
        network.posts.single.fail(StateError('no network'));
        async.elapse(const Duration(milliseconds: 200));
        expect(network.posts, hasLength(2));
        // A failed request is not an error of the app (Errors, rule 3).
        expect(errors, isEmpty);
      });
    });

    test('one request carries a limited number of bytes', () {
      fakeAsync((FakeAsync async) {
        uploader().start(options(sendInterval: 200, maxRequestBytes: 400));
        recorder.send(metaEvent(1000));
        for (int i = 0; i < 8; i++) {
          recorder.send(changeEvent(1100 + i, 'x' * 60));
        }
        // Larger than a request may be: it travels alone.
        recorder.send(snapshotEvent(1200, 'y' * 600));
        recorder.send(changeEvent(1300));
        async.elapse(const Duration(seconds: 1));

        expect(network.posts.length, greaterThan(3));
        expect(ids(network.posted), <int?>[
          null,
          for (int i = 0; i <= 10; i++) i,
        ]);
        for (final FakePost post in network.posts) {
          expect(
            utf8.encode(post.body).length <= 400 || post.lines.length == 1,
            isTrue,
          );
        }
        expect(
          network.posts
              .singleWhere((FakePost p) => p.body.contains('yyyy'))
              .lines,
          hasLength(1),
        );
      });
    });

    test(
      'an event that enters the queue while requests follow each other goes with them',
      () {
        fakeAsync((FakeAsync async) {
          network.autoStatus = null;
          uploader().start(options(maxRequestBytes: 300));
          recorder.send(metaEvent(1000));
          recorder.send(changeEvent(1001, 'x' * 250));
          async.elapse(const Duration(milliseconds: 100));
          expect(network.posts, hasLength(1));
          recorder.send(changeEvent(1002));
          // No more time passes: each answer sends the next request at once.
          for (int answered = 0; answered < network.posts.length; answered++) {
            network.posts[answered].answer(200);
            async.flushMicrotasks();
          }
          expect(network.posts.length, greaterThan(1));
          expect(ids(network.posted), <int?>[null, 0, 1, 2]);
        });
      },
    );
  });

  group('WebSocket', () {
    test('events stream over an open socket, and nothing goes by POST', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        uploader().start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        async.flushMicrotasks();
        recorder.send(changeEvent(1100));
        async.elapse(const Duration(seconds: 1));

        final List<Map<String, Object?>> lines = network.sockets.single.lines;
        expect(tagOf(lines.first), 'recording-meta');
        expect(ids(lines), <int?>[null, 0, 1, 2]);
        expect(network.posts, isEmpty);
      });
    });

    test(
      'a socket that closes is opened again after a wait that doubles to 64 times',
      () {
        fakeAsync((FakeAsync async) {
          uploader().start(options());
          recorder.send(metaEvent(1000));
          expect(network.sockets, hasLength(1));
          final List<int> waits = <int>[];
          for (int i = 0; i < 9; i++) {
            network.sockets.last.drop();
            final int before = network.sockets.length;
            int waited = 0;
            while (network.sockets.length == before) {
              async.elapse(const Duration(milliseconds: 10));
              waited += 10;
            }
            waits.add(waited);
          }
          expect(waits, <int>[50, 100, 200, 400, 800, 1600, 3200, 3200, 3200]);

          // An open socket sets the wait back.
          network.sockets.last.open();
          network.sockets.last.drop();
          async.elapse(const Duration(milliseconds: 50));
          expect(network.sockets, hasLength(11));
        });
      },
    );

    test('the first wait is between 0.5 and 1.5 seconds', () {
      for (int i = 0; i < 50; i++) {
        expect(Timing().reconnectFirst, inInclusiveRange(500, 1500));
      }
    });

    test('while the socket is not open, events wait and go by POST', () {
      fakeAsync((FakeAsync async) {
        uploader().start(options());
        recorder.send(metaEvent(1000));
        network.sockets.single.drop();
        async.elapse(const Duration(milliseconds: 100));
        expect(ids(network.posted), <int?>[null, 0]);
      });
    });

    test('events that waited are sent over the socket when it opens', () {
      fakeAsync((FakeAsync async) {
        uploader().start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        network.sockets.single.open();
        async.elapse(const Duration(seconds: 1));
        expect(ids(network.sockets.single.lines), <int?>[null, 0, 1]);
        expect(network.posts, isEmpty);
      });
    });

    for (final String refusal in <String>[
      '{"type":"error","message":"bad key"}',
      '{"type":"upstream-result","ok":false}',
      '{"type":"upstream-result"}',
    ]) {
      test('a backend that says $refusal is left for POST', () {
        fakeAsync((FakeAsync async) {
          network.autoOpen = true;
          uploader().start(options());
          recorder.send(metaEvent(1000));
          async.flushMicrotasks();
          recorder.send(snapshotEvent(1001));
          final FakeSocket socket = network.sockets.single;
          expect(socket.messages, hasLength(3));

          socket.backendSends(refusal);
          recorder.send(changeEvent(1200));
          async.elapse(const Duration(milliseconds: 150));
          expect(socket.messages, hasLength(3));
          expect(ids(network.posted), <int>[2]);
          expect(network.sockets, hasLength(1));
        });
      });
    }

    test('other messages are ignored', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        uploader().start(options());
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        final FakeSocket socket = network.sockets.single;
        socket.backendSends('not json');
        socket.backendSends('{"type":"upstream-result","ok":true}');
        socket.backendSends('[1,2]');
        recorder.send(changeEvent(1200));
        async.elapse(const Duration(milliseconds: 150));
        expect(ids(socket.lines), <int?>[null, 0, 1]);
        expect(network.posts, isEmpty);
      });
    });

    test('an event over the socket limit is never sent over the socket', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        uploader().start(options(maxSocketMessageBytes: 500));
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        recorder.send(snapshotEvent(1001, 'y' * 600));
        recorder.send(changeEvent(1100));
        async.elapse(const Duration(milliseconds: 150));
        expect(ids(network.sockets.single.lines), <int?>[null, 0, 2]);
        expect(ids(network.posts.single.lines), <int>[1]);
      });
    });

    test('an event over the socket limit is counted in bytes', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        uploader().start(options(maxSocketMessageBytes: 500));
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        // Fewer than 500 characters, and more than 500 bytes.
        recorder.send(snapshotEvent(1001, '\u20ac' * 200));
        async.flushMicrotasks();
        expect(ids(network.sockets.single.lines), <int?>[null, 0]);
        expect(ids(network.posts.single.lines), <int>[1]);
      });
    });

    test('an oversized event whose POST fails is sent again by POST', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        network.autoStatus = 500;
        uploader().start(options(maxSocketMessageBytes: 500));
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        recorder.send(snapshotEvent(1001, 'y' * 600));
        async.flushMicrotasks();
        expect(network.posts, hasLength(1));
        // What comes after it waits behind it, so that the backend gets the events in order.
        recorder.send(changeEvent(1100));
        expect(ids(network.sockets.single.lines), <int?>[null, 0]);
        network.autoStatus = 200;
        async.elapse(const Duration(milliseconds: 100));
        expect(network.posts, hasLength(2));
        expect(network.posts.last.body, contains('yyyy'));
        // The socket takes over again.
        recorder.send(changeEvent(1200));
        async.elapse(const Duration(seconds: 1));
        expect(network.posts, hasLength(2));
        expect(
          ids(<Map<String, Object?>>[
            ...network.posts.last.lines,
            ...network.sockets.single.lines.skip(2),
          ]),
          <int>[1, 2, 3],
        );
      });
    });

    test('an oversized event that fails after stop is not tried again', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        network.autoStatus = null;
        final Uploader up = uploader()
          ..start(options(maxSocketMessageBytes: 500));
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        recorder.send(snapshotEvent(1001, 'y' * 600));
        up.stop(resetRecordingId: true);
        network.posts.single.answer(500);
        async.elapse(const Duration(seconds: 5));
        expect(network.posts, hasLength(1));
      });
    });
  });

  group('stop', () {
    test('closes the recording; start carries on with the same one', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(options());
        final String id = up.getRecordingId();
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        clock = 2000;
        up.stop(resetRecordingId: false);
        expect(recorder.emit, isNull);
        async.flushMicrotasks();

        List<Map<String, Object?>> lines = network.posted;
        expect(lines, hasLength(4));
        expect(tagOf(lines[3]), 'close-temporary');
        expect(sequenceIdOf(lines[3]), 2);
        expect(lines[3]['timestamp'], 2000);
        expect(payloadOf(lines[3]), isEmpty);
        expect(network.sockets.single.closed, isTrue);

        // The same recording, numbered on.
        network.posts.clear();
        up.start(options());
        expect(up.getRecordingId(), id);
        recorder.send(metaEvent(3000));
        up.stop(resetRecordingId: true);
        async.flushMicrotasks();
        lines = network.posted;
        expect(
          network.posts.map((FakePost p) => recordingIdOf(p.address)).toSet(),
          <String>{id},
        );
        expect(lines.map(tagOf), <String?>[
          'recording-meta',
          null,
          'close-permanent',
        ]);
        expect(ids(lines), <int?>[null, 3, 4]);

        // A new recording, numbered from 0.
        network.posts.clear();
        up.start(options());
        expect(up.getRecordingId(), isNot(id));
        recorder.send(metaEvent(4000));
        async.elapse(const Duration(milliseconds: 150));
        expect(
          recordingIdOf(network.posts.single.address),
          up.getRecordingId(),
        );
        expect(ids(network.posted), <int?>[null, 0]);
      });
    });

    test('the queue is sent once after stop', () {
      fakeAsync((FakeAsync async) {
        network.autoStatus = 500;
        final Uploader up = uploader();
        up.start(options());
        recorder.send(metaEvent(1000));
        up.stop(resetRecordingId: false);
        async.elapse(const Duration(seconds: 5));
        expect(network.posts, hasLength(1));
        expect(network.posts.single.lines.map(tagOf), <String?>[
          'recording-meta',
          null,
          'close-temporary',
        ]);
      });
    });

    test('the close event goes over an open socket', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        final Uploader up = uploader();
        up.start(options());
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        up.stop(resetRecordingId: true);
        async.elapse(const Duration(seconds: 1));
        expect(network.sockets.single.lines.map(tagOf), <String?>[
          'recording-meta',
          null,
          'close-permanent',
        ]);
        expect(network.sockets.single.closed, isTrue);
        expect(network.posts, isEmpty);
      });
    });

    test('before the recorder emits, nothing is sent', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(options());
        up.stop(resetRecordingId: false);
        async.elapse(const Duration(seconds: 1));
        expect(network.posts, isEmpty);
        expect(network.sockets, isEmpty);
      });
    });

    test('start while started stops first', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(options());
        recorder.send(metaEvent(1000));
        up.start(options());
        recorder.send(metaEvent(2000));
        async.elapse(const Duration(milliseconds: 150));

        final List<Map<String, Object?>> lines = network.posted;
        expect(lines.map(tagOf), <String?>[
          'recording-meta',
          null,
          'close-temporary',
          'recording-meta',
          null,
        ]);
        expect(ids(lines), <int?>[null, 0, 1, null, 2]);
        expect(
          network.posts.map((FakePost p) => p.address).toSet(),
          hasLength(1),
        );
        expect(recorder.starts, 2);
      });
    });

    test('without a start does nothing', () {
      final Uploader up = uploader();
      up.stop(resetRecordingId: false);
      expect(network.posts, isEmpty);
      expect(errors, isEmpty);
    });
  });

  group('a long time in the background', () {
    test('starts a new recording; a short absence does not', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(options(sessionTimeout: 1000));
        final String first = up.getRecordingId();
        recorder.send(metaEvent(10000));
        recorder.send(snapshotEvent(10001));

        recorder.send(lifecycleEvent('background', 11000));
        recorder.send(lifecycleEvent('foreground', 11500));
        expect(up.getRecordingId(), first);

        recorder.send(lifecycleEvent('background', 12000));
        recorder.send(lifecycleEvent('foreground', 20000));
        recorder.send(metaEvent(20001), true);
        recorder.send(snapshotEvent(20002), true);
        final String second = up.getRecordingId();
        expect(second, isNot(first));
        async.elapse(const Duration(seconds: 1));

        List<Map<String, Object?>> of(String id) => <Map<String, Object?>>[
          for (final FakePost post in network.posts)
            if (recordingIdOf(post.address) == id) ...post.lines,
        ];
        final List<Map<String, Object?>> old = of(first);
        final List<Map<String, Object?>> renewed = of(second);
        expect(ids(old), <int?>[null, 0, 1, 2, 3, 4, 5]);
        expect(tagOf(old.last), 'close-permanent');
        // The old recording ended when the app left.
        expect(old.last['timestamp'], 12000);

        expect(renewed.map(tagOf), <String?>[
          'recording-meta',
          null,
          null,
          null,
        ]);
        expect(ids(renewed), <int?>[null, 0, 1, 2]);
        expect(renewed.map((Map<String, Object?> e) => e['type']), <int>[
          5,
          6,
          4,
          2,
        ]);
        expect(renewed[0]['timestamp'], 20000);
      });
    });

    test('going to the background sends the queue at once', () {
      fakeAsync((FakeAsync async) {
        uploader().start(options(sendInterval: 10000));
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        recorder.send(lifecycleEvent('background', 2000));
        async.flushMicrotasks();
        final List<Map<String, Object?>> lines = network.posted;
        expect(lines, hasLength(4));
        expect(lines[3]['type'], 6);
      });
    });

    test('no socket is held in the background', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        uploader().start(options(sendInterval: 1000));
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        final FakeSocket socket = network.sockets.single;

        recorder.send(lifecycleEvent('background', 2000));
        expect(sequenceIdOf(socket.lines.last), 1);
        expect(socket.closed, isTrue);

        // An event in the background goes by POST and opens no socket.
        recorder.send(changeEvent(2500));
        async.elapse(const Duration(milliseconds: 1000));
        expect(ids(network.posted), <int>[2]);
        expect(network.sockets, hasLength(1));

        // The first event after the return opens it again.
        recorder.send(lifecycleEvent('foreground', 3000));
        async.flushMicrotasks();
        expect(network.sockets, hasLength(2));
        expect(ids(network.sockets[1].lines), <int>[3]);
      });
    });

    test('a socket the backend refused is tried again after the return', () {
      fakeAsync((FakeAsync async) {
        network.autoOpen = true;
        uploader().start(options());
        recorder.send(metaEvent(1000));
        async.flushMicrotasks();
        network.sockets.single.backendSends('{"type":"error"}');
        recorder.send(lifecycleEvent('background', 2000));
        recorder.send(lifecycleEvent('foreground', 3000));
        async.flushMicrotasks();
        recorder.send(changeEvent(3100));
        expect(network.sockets, hasLength(2));
        expect(ids(network.sockets[1].lines), <int>[2, 3]);
      });
    });
  });

  group('before the recording starts', () {
    test(
      'calls are kept with their time and payload, and sent after the first full snapshot',
      () {
        fakeAsync((FakeAsync async) {
          final Uploader up = uploader();
          final Map<String, Object> payload = <String, Object>{'step': 1};
          clock = 500;
          up.addCustomEvent('early', payload);
          payload['step'] = 2;
          clock = 600;
          up.addAnnotation(
            const RRAnnotation.timelineMarker('Checkout started'),
          );
          up.addAnnotation(const RRAnnotation.timelineMarker(''));
          up.addAnnotation(const RRAnnotation.caption());

          up.start(options());
          clock = 700;
          up.addCustomEvent('recording-meta', <String, Object>{'plan': 'pro'});
          recorder.send(metaEvent(1000));
          expect(recorder.added, isEmpty);
          recorder.send(snapshotEvent(1001));
          async.elapse(const Duration(milliseconds: 150));

          final List<Map<String, Object?>> lines = network.posted;
          expect(ids(lines), <int?>[null, 0, 1, 2, 3, 4, null]);
          expect(tagOf(lines[3]), 'early');
          expect(lines[3]['timestamp'], 500);
          // The payload as it was at the call.
          expect(payloadOf(lines[3])['step'], 1);
          expect(lines[4]['type'], 8);
          expect(lines[4]['data'], <String, Object?>{
            'type': 'timelineMarker',
            'text': 'Checkout started',
          });
          expect(lines[4]['timestamp'], 600);
          expect(lines[5]['data'], <String, Object?>{'type': 'caption'});
          expect(payloadOf(lines[6])['plan'], 'pro');
          expect(emitted.map(((RREvent, bool, int?) e) => e.$3), <int?>[
            0,
            1,
            2,
            3,
            4,
            null,
          ]);

          // Once the recorder is recording, the calls are its own.
          up.addCustomEvent('late', null);
          up.addAnnotation(const RRAnnotation.caption('A caption'));
          expect(recorder.added, <String>['late', 'annotation']);
          async.elapse(const Duration(milliseconds: 150));
          expect(sequenceIdOf(network.posted.last), 5);
        });
      },
    );

    test('at most 1,000 calls are kept and the oldest go first', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        for (int index = 0; index < 1005; index++) {
          up.addCustomEvent('early', <String, Object>{'index': index});
        }
        expect(up.waitingCount, 1000);
        up.start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        async.elapse(const Duration(seconds: 1));
        final List<Map<String, Object?>> kept = network.posted
            .where((Map<String, Object?> e) => tagOf(e) == 'early')
            .toList();
        expect(kept, hasLength(1000));
        expect(payloadOf(kept.first)['index'], 5);
        expect(payloadOf(kept.last)['index'], 1004);
      });
    });

    test('a call after stop is not kept', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        up.stop(resetRecordingId: false);
        async.flushMicrotasks();
        network.posts.clear();
        // The app stopped the recording, for example because its user said no to it.
        up.addCustomEvent('after-stop', null);
        up.addAnnotation(const RRAnnotation.timelineMarker('after stop'));
        expect(up.waitingCount, 0);
        up.start(options());
        up.addCustomEvent('after-start', null);
        recorder.send(metaEvent(2000));
        recorder.send(snapshotEvent(2001));
        async.elapse(const Duration(milliseconds: 150));
        expect(
          network.posted.map(
            (Map<String, Object?> e) => tagOf(e) ?? '${e['type']}',
          ),
          <String>['recording-meta', '4', '2', 'after-start'],
        );
      });
    });

    test('stop discards calls that are still waiting', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.addCustomEvent('early', null);
        up.stop(resetRecordingId: false);
        up.start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        async.elapse(const Duration(milliseconds: 150));
        expect(ids(network.posted), <int?>[null, 0, 1]);
      });
    });

    test('kept calls survive a start that replaces another', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(options());
        up.addCustomEvent('early', null);
        up.start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        async.elapse(const Duration(milliseconds: 150));
        expect(network.posted.map(tagOf), <String?>[
          'recording-meta',
          null,
          null,
          'early',
        ]);
      });
    });
  });

  group('queue limit', () {
    test('a full queue drops events and carries on from a checkout', () {
      fakeAsync((FakeAsync async) {
        network.autoStatus = 500;
        uploader().start(options(maxQueueBytes: 600));
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        for (int i = 0; i < 20; i++) {
          recorder.send(changeEvent(1100 + i, 'x' * 40));
        }
        async.flushMicrotasks();
        expect(errors, hasLength(1));
        expect(errors.single, isA<RRMobileError>());
        async.elapse(const Duration(seconds: 2));
        expect(recorder.snapshotsAsked, 0);

        // The backend is back: the queue is sent, and the recorder is asked for a checkout.
        network.posts.clear();
        network.autoStatus = 200;
        async.elapse(const Duration(seconds: 1));
        expect(recorder.snapshotsAsked, 1);
        recorder.send(changeEvent(2000));
        recorder.send(metaEvent(2100), true);
        recorder.send(snapshotEvent(2101), true);
        async.elapse(const Duration(seconds: 1));

        final List<int> numbers = network.posted
            .map(sequenceIdOf)
            .whereType<int>()
            .toList();
        final List<int> kept = numbers.where((int n) => n < 22).toList();
        // What was kept is the start of the recording, without a hole.
        expect(kept, List<int>.generate(kept.length, (int i) => i));
        expect(kept.length, inInclusiveRange(2, 21));
        // Number 22 is the change before the checkout: dropped. Sending carries on at the meta
        // event, and the dropped events kept their numbers.
        expect(numbers.skip(kept.length), <int>[23, 24]);
        expect(recorder.snapshotsAsked, 1);
        expect(errors, hasLength(1));
      });
    });

    test(
      'an event is always accepted into an empty queue, and recording-meta never dropped',
      () {
        fakeAsync((FakeAsync async) {
          network.autoStatus = null;
          final Uploader up = uploader();
          up.start(options(maxQueueBytes: 10));
          recorder.send(metaEvent(1000));
          // The recording-meta event went into the empty queue; the meta event over the limit.
          async.flushMicrotasks();
          expect(up.transport!.queueLength, 1);
          expect(errors, hasLength(1));
          up.addCustomEvent('recording-meta', <String, Object>{'plan': 'pro'});
          recorder.send(snapshotEvent(1001));
          expect(up.transport!.queueLength, 2);
          up.addCustomEvent('recording-meta', <String, Object>{'plan': 'max'});
          expect(up.transport!.queueLength, 3);
        });
      },
    );
  });

  group('the emit option', () {
    test(
      'receives every event of the recorder with its number, and not the uploader\'s own',
      () {
        fakeAsync((FakeAsync async) {
          final Uploader up = uploader();
          up.start(options());
          recorder.send(metaEvent(1000), true);
          recorder.send(snapshotEvent(1001), true);
          recorder.send(changeEvent(1002));
          up.addCustomEvent('recording-meta', <String, Object>{'plan': 'pro'});
          up.stop(resetRecordingId: true);
          expect(emitted.map(((RREvent, bool, int?) e) => e.$1.type), <int>[
            4,
            2,
            3,
            5,
          ]);
          expect(emitted.map(((RREvent, bool, int?) e) => e.$3), <int?>[
            0,
            1,
            2,
            null,
          ]);
          expect(emitted.map(((RREvent, bool, int?) e) => e.$2), <bool>[
            true,
            true,
            false,
            false,
          ]);
        });
      },
    );

    test('an emit that throws is reported and does not stop the upload', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(
          options().copyWith(
            emit: (RREvent event, bool isCheckout, int? id) =>
                throw StateError('app bug'),
          ),
        );
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 150));
        expect(errors.single, isA<StateError>());
        expect(network.posted, hasLength(2));
      });
    });

    test('may call stop', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(
          options().copyWith(
            emit: (RREvent event, bool isCheckout, int? id) =>
                up.stop(resetRecordingId: false),
          ),
        );
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 150));
        expect(network.posted.map(tagOf), <String?>[
          'recording-meta',
          null,
          'close-temporary',
        ]);
        expect(errors, isEmpty);
      });
    });
  });

  group('metadata', () {
    test('without includePii', () {
      fakeAsync((FakeAsync async) {
        uploader().start(options(domain: 'com.example.app'));
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 150));
        final Map<String, Object?> payload = payloadOf(network.posted.first);
        expect(payload, <String, Object?>{
          'domain': 'com.example.app',
          'includePii': false,
          'language': 'en-US',
          'recordVersion': uploaderVersion,
          'eventFormat': 'wireframe',
        });
        // The visitor is neither made nor read (Recording metadata, rule 2).
        expect(environment.visitorReads, 0);
        expect(environment.timeZoneReads, 0);
        expect(environment.screenReads, 0);
      });
    });

    test(
      'eventFormat says whose events follow, and the app cannot replace it',
      () {
        fakeAsync((FakeAsync async) {
          // On the web the recorder says so once rrweb makes the recording, which it knows
          // only after start returned (feature spec 016, rule 64).
          uploader().start(
            options(meta: <String, Object>{'eventFormat': 'mine'}),
          );
          recorder.eventFormat = 'rrweb';
          recorder.send(metaEvent(1000));
          async.elapse(const Duration(milliseconds: 150));
          expect(payloadOf(network.posted.first)['eventFormat'], 'rrweb');
          // And it keeps its place, after the uploader's version.
          expect(payloadOf(network.posted.first).keys.last, 'eventFormat');
        });
      },
    );

    test('with includePii, in the order of the spec', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.start(
          options(
            serverUrl: 'http://127.0.0.1:4100/ingest',
            includePii: true,
            domain: 'com.example.app',
            meta: <String, Object>{
              'userId': 'user-123',
              'language': 'de-DE',
              'beta': true,
            },
          ),
        );
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(milliseconds: 150));
        final FakePost post = network.posts.first;
        expect(
          post.address.toString(),
          'http://127.0.0.1:4100/ingest?recordingId=${up.getRecordingId()}',
        );
        expect(
          network.sockets.first.address.toString(),
          'ws://127.0.0.1:4100/ingest?recordingId=${up.getRecordingId()}&token=key_1',
        );
        final Map<String, Object?> payload = payloadOf(post.lines.first);
        expect(payload.keys, <String>[
          'domain',
          'includePii',
          'recordingId',
          'visitor',
          'timezone',
          'language',
          'screenWidth',
          'screenHeight',
          'devicePixelRatio',
          'userId',
          'beta',
          'recordVersion',
          'eventFormat',
        ]);
        expect(payload['recordingId'], up.getRecordingId());
        expect(payload['visitor'], 'visitor-1');
        expect(payload['timezone'], 'Europe/Berlin');
        expect(payload['screenWidth'], 412);
        expect(payload['screenHeight'], 915);
        expect(payload['devicePixelRatio'], 2.625);
        // The meta option replaces an entry of the same name.
        expect(payload['language'], 'de-DE');
        expect(payload['includePii'], isTrue);
      });
    });

    test(
      'the visitor the app gives wins, and the domain is left out when there is none',
      () {
        fakeAsync((FakeAsync async) {
          uploader().start(options(includePii: true, visitor: 'app-visitor'));
          recorder.send(metaEvent(1000));
          async.elapse(const Duration(milliseconds: 150));
          final Map<String, Object?> payload = payloadOf(network.posted.first);
          expect(payload['visitor'], 'app-visitor');
          expect(payload.containsKey('domain'), isFalse);
          expect(environment.visitorReads, 0);
        });
      },
    );

    test(
      'on the web the domain is the page\'s host, and allowedRedirects is reported',
      () {
        fakeAsync((FakeAsync async) {
          environment = FakeEnvironment(
            defaultDomain: 'shop.example.com',
            followsRedirectsItself: true,
          );
          uploader().start(
            options(allowedRedirects: AllowedRedirects.sameHost),
          );
          expect(errors.single, isA<RRMobileError>());
          expect(recorder.starts, 1);
          recorder.send(metaEvent(1000));
          async.elapse(const Duration(milliseconds: 150));
          expect(payloadOf(network.posted.first)['domain'], 'shop.example.com');
        });
      },
    );
  });

  group('wrong options', () {
    test('are reported and nothing starts', () {
      final Uploader up = uploader();
      up.start(options(serverUrl: 'recordings/{recordingId}'));
      up.start(options(serverUrl: 'ftp://host.example/{recordingId}'));
      up.start(
        options(
          meta: <String, Object>{
            'list': <int>[1],
          },
        ),
      );
      expect(errors, hasLength(3));
      expect(errors, everyElement(isA<RRMobileError>()));
      expect(recorder.starts, 0);
    });

    test('a number below the least is reported and the default used', () {
      const List<int> least = <int>[0, 1, 1000, 1000, 1000, 1, 1];
      UploadOptions with_(int less) => UploadOptions(
        serverUrl: 's',
        publicApiKey: 'k',
        sessionTimeout: least[0] - less,
        maxQueueBytes: least[1] - less,
        sendInterval: least[2] - less,
        maxRetryInterval: least[3] - less,
        requestTimeout: least[4] - less,
        maxRequestBytes: least[5] - less,
        maxSocketMessageBytes: least[6] - less,
      );
      List<int> numbers(UploadOptions options) => <int>[
        options.sessionTimeout,
        options.maxQueueBytes,
        options.sendInterval,
        options.maxRetryInterval,
        options.requestTimeout,
        options.maxRequestBytes,
        options.maxSocketMessageBytes,
      ];
      UploadOptions checked(UploadOptions options) => checkedOptions(
        options,
        leastWait: Timing().leastWait,
        report: errors.add,
      );

      expect(numbers(checked(with_(0))), least);
      expect(errors, isEmpty);
      expect(numbers(checked(with_(1))), <int>[
        1800000,
        10000000,
        5000,
        60000,
        30000,
        65000,
        1000000,
      ]);
      expect(errors, hasLength(7));
      expect(
        '${errors[2]}',
        contains('sendInterval must be 1000 or more, but is 999'),
      );
    });

    test('a wrong number does not stop the recording', () {
      fakeAsync((FakeAsync async) {
        uploader().start(options(maxQueueBytes: 0));
        recorder.send(metaEvent(1000));
        async.elapse(const Duration(seconds: 1));
        expect(errors, hasLength(1));
        expect(network.posts, hasLength(1));
      });
    });

    test('a recorder that throws at start is reported', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = Uploader(
          recorder: _ThrowingRecorder(),
          network: () => network,
          environment: environment,
          timing: timing(),
        );
        up.start(options());
        expect(errors.single, isA<RRMobileError>());
        up.addCustomEvent('kept', null);
        expect(up.waitingCount, 1);
      });
    });

    test('an event that is not JSON is reported and the rest is sent', () {
      fakeAsync((FakeAsync async) {
        final Uploader up = uploader();
        up.addCustomEvent('bad', Object());
        up.start(options());
        recorder.send(metaEvent(1000));
        recorder.send(snapshotEvent(1001));
        async.elapse(const Duration(milliseconds: 150));
        expect(errors.single, isA<RRMobileError>());
        expect(ids(network.posted), <int?>[null, 0, 1]);
      });
    });
  });

  test('UploadOptions.copyWith changes only what it is given', () {
    final UploadOptions base = options(domain: 'a', visitor: 'v');
    final UploadOptions changed = base.copyWith(maxQueueBytes: 5, domain: null);
    expect(changed.maxQueueBytes, 5);
    expect(changed.domain, isNull);
    expect(changed.visitor, 'v');
    expect(changed.serverUrl, base.serverUrl);
    expect(changed.emit, same(base.emit));
    expect(
      const UploadOptions(serverUrl: 's', publicApiKey: 'k').sessionTimeout,
      1800000,
    );
    expect(
      const UploadOptions(serverUrl: 's', publicApiKey: 'k').maxQueueBytes,
      10000000,
    );
    final UploadOptions numbers = base.copyWith(
      sendInterval: 1,
      maxRetryInterval: 2,
      requestTimeout: 3,
      maxRequestBytes: 4,
      maxSocketMessageBytes: 5,
    );
    for (final UploadOptions kept in <UploadOptions>[
      numbers,
      numbers.copyWith(domain: 'b'),
    ]) {
      expect(kept.sendInterval, 1);
      expect(kept.maxRetryInterval, 2);
      expect(kept.requestTimeout, 3);
      expect(kept.maxRequestBytes, 4);
      expect(kept.maxSocketMessageBytes, 5);
    }
    expect(
      const UploadOptions(serverUrl: 's', publicApiKey: 'k').allowedRedirects,
      AllowedRedirects.any,
    );
  });
}

class _ThrowingRecorder extends FakeRecorder {
  @override
  void Function() record(RecordOptions options, RecordEmit emit) =>
      throw StateError('broken');
}
