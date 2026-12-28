import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_upload/src/recorder_types.dart';
import 'package:rrmobile_upload/src/timing.dart';
import 'package:rrmobile_upload/src/upload_options.dart';
import 'package:rrmobile_upload/src/uploader.dart';

import 'support/fakes.dart';

/// The option `compressRequests` (specs/api/uploader.md, Compressed requests).
void main() {
  late FakeRecorder recorder;
  late FakeNetwork network;
  late List<Object> errors;

  setUp(() {
    recorder = FakeRecorder();
    network = FakeNetwork();
    errors = <Object>[];
  });

  Uploader started({bool on = true}) =>
      Uploader(
        recorder: recorder,
        network: () => network,
        environment: FakeEnvironment(),
        timing: Timing(leastWait: 1, reconnectFirst: 50),
        now: () => 1000,
      )..start(
        UploadOptions(
          serverUrl: 'http://127.0.0.1/recordings/{recordingId}/events/ws',
          publicApiKey: 'key_1',
          sendInterval: 100,
          maxRetryInterval: 400,
          compressRequests: on,
          record: RecordOptions(errorHandler: errors.add),
        ),
      );

  List<bool> compressed() => <bool>[
    for (final FakePost post in network.posts) post.compressed,
  ];
  void long() => recorder.send(changeEvent(1100, 'x' * 2000));
  const Duration look = Duration(milliseconds: 101);

  test('a long request is compressed and a short one is not', () {
    fakeAsync((FakeAsync async) {
      started();
      recorder.send(metaEvent(1000));
      async.elapse(look);
      long();
      async.elapse(look);
      expect(compressed(), <bool>[false, true]);
      expect(errors, isEmpty);
    });
  });

  test('nothing is compressed without the option, or on the web', () {
    fakeAsync((FakeAsync async) {
      final Uploader uploader = started(on: false);
      long();
      async.elapse(look);
      uploader.stop(resetRecordingId: true);
      async.elapse(look);
      network.canCompress = false;
      started();
      long();
      async.elapse(look);
      expect(compressed(), isNot(contains(true)));
      expect(errors, isEmpty);
    });
  });

  for (final int status in <int>[400, 415]) {
    test('a backend that answers $status gets the same events at once', () {
      fakeAsync((FakeAsync async) {
        network.compressedStatus = status;
        final Uploader uploader = started();
        long();
        async.elapse(look);
        expect(compressed(), <bool>[true, false]);
        expect(network.posts[0].body, network.posts[1].body);
        long();
        async.elapse(look);
        expect(compressed(), <bool>[true, false, false]);
        expect(errors, hasLength(1));
        expect('${errors.single}', contains('$status'));

        // The last request falls back too, and the next start tries it again.
        uploader.stop(resetRecordingId: true);
        async.flushMicrotasks();
        network.posts.clear();
        final Uploader next = started();
        long();
        next.stop(resetRecordingId: true);
        async.flushMicrotasks();
        expect(compressed(), <bool>[true, false]);
        expect(network.posts[1].body, contains('close-permanent'));
        expect(errors, hasLength(2));
      });
    });
  }

  test('another failure is tried again compressed', () {
    fakeAsync((FakeAsync async) {
      network.autoStatus = 500;
      started();
      long();
      async.elapse(const Duration(milliseconds: 310));
      expect(compressed(), <bool>[true, true]);
      expect(errors, isEmpty);
    });
  });
}
