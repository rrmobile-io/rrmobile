import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/guest.dart';
import 'package:rrmobile_record/rrmobile_record.dart' show RRMobile;
import 'package:rrmobile_upload/rrmobile_upload.dart';
import 'package:rrmobile_upload/src/host_uploader.dart';

/// The uploader where the native SDK owns the recording, on Android and iOS (feature spec 012). A
/// made-up native side stands behind the channels of the two plugins.
void main() {
  const MethodChannel uploader = MethodChannel('io.rrmobile.uploader/control');
  const MethodChannel recorder = MethodChannel('io.rrmobile.recorder/control');

  /// Every call that reached the native side, of both plugins, in order.
  late List<String> order;
  late List<MethodCall> calls;
  late List<Object> errors;
  late List<String> logged;
  late HostUploader host;
  bool missing = false;

  /// What the native recorder answers to `join`: the recording that is active, or none.
  Map<String, Object?>? recording;

  /// The calls that are not the ones that only ask for the recording's ID.
  Iterable<String> made() =>
      order.where((String call) => call != 'uploader.getRecordingId');

  UploadOptions options({UploaderEmit? emit}) => UploadOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_test',
    meta: const <String, Object>{'plan': 'pro'},
    sendInterval: 3000,
    maxRetryInterval: 4000,
    requestTimeout: 5000,
    maxRequestBytes: 6000,
    maxSocketMessageBytes: 7000,
    compressRequests: true,
    record: RecordOptions(
      errorHandler: errors.add,
      maskTextPatterns: <RegExp>[RegExp('order [0-9]+', caseSensitive: false)],
      blockSelector: <Object>['#secret', RegExp('^card')],
      maxInlineIconLength: 8000,
      maxDrawingLength: 9000,
      appVersion: '3.2.1',
    ),
    emit: emit,
  );

  void native(WidgetTester tester) {
    order = <String>[];
    calls = <MethodCall>[];
    errors = <Object>[];
    logged = <String>[];
    missing = false;
    recording = null;
    host = HostUploader(
      (String message, Object? error) => logged.add('$message $error'),
    );
    final TestDefaultBinaryMessenger messenger =
        tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(recorder, (MethodCall call) async {
      order.add('recorder.${call.method}');
      return call.method == 'join'
          ? <String, Object?>{'idBase': 1000000000, 'recording': recording}
          : null;
    });
    messenger.setMockMethodCallHandler(uploader, (MethodCall call) async {
      if (missing) {
        throw MissingPluginException();
      }
      order.add('uploader.${call.method}');
      calls.add(call);
      return 'recording-1';
    });
    addTearDown(() {
      RRMobileGuest.leave();
      messenger.setMockMethodCallHandler(recorder, null);
      messenger.setMockMethodCallHandler(uploader, null);
    });
  }

  testWidgets(
    'start joins the guest, then starts the native uploader with the options that are data',
    (WidgetTester tester) async {
      native(tester);
      expect(host.getRecordingId(), '');
      host.start(options());
      // The call returns at once, and the ID is the native side's to tell (rule 7).
      expect(host.getRecordingId(), '');
      await tester.pump();
      expect(made().take(2), <String>['recorder.join', 'uploader.start']);
      expect(host.getRecordingId(), 'recording-1');

      final Map<Object?, Object?> sent =
          calls
                  .singleWhere((MethodCall call) => call.method == 'start')
                  .arguments
              as Map<Object?, Object?>;
      expect(sent['serverUrl'], contains('{recordingId}'));
      expect(sent['publicApiKey'], 'public_key_test');
      expect(sent['meta'], <String, Object>{'plan': 'pro'});
      final Map<Object?, Object?> record =
          sent['record']! as Map<Object?, Object?>;
      expect(sent['sendInterval'], 3000);
      expect(sent['maxRetryInterval'], 4000);
      expect(sent['requestTimeout'], 5000);
      expect(sent['maxRequestBytes'], 6000);
      expect(sent['maxSocketMessageBytes'], 7000);
      expect(sent['compressRequests'], isTrue);
      expect(record['maxInlineIconLength'], 8000);
      expect(record['maxDrawingLength'], 9000);
      expect(record['appVersion'], '3.2.1');
      expect(record['maskTextPatterns'], <Object?>[
        <String, Object?>{
          'pattern': 'order [0-9]+',
          'caseSensitive': false,
          'multiLine': false,
          'dotAll': false,
        },
      ]);
      final List<Object?> block = record['blockSelector']! as List<Object?>;
      expect(block.first, '#secret');
      expect((block.last! as Map<Object?, Object?>)['pattern'], '^card');
      // No function crosses: the ones the app gave stay in Dart (rule 28).
      expect(record.containsKey('errorHandler'), isFalse);
      expect(record.containsKey('maskTextFn'), isFalse);
      expect(errors, isEmpty);
    },
  );

  testWidgets('an emit is not called there, which is reported once', (
    WidgetTester tester,
  ) async {
    native(tester);
    int emitted = 0;
    host.start(
      options(
        emit: (RREvent event, bool isCheckout, int? sequenceId) => emitted++,
      ),
    );
    await tester.pump();
    host.stop(resetRecordingId: false);
    host.start(
      options(
        emit: (RREvent event, bool isCheckout, int? sequenceId) => emitted++,
      ),
    );
    await tester.pump();
    expect(errors, hasLength(1));
    expect('${errors.single}', contains('emit'));
    expect(emitted, 0);
  });

  testWidgets(
    'the other calls are the native uploader\'s, in the order they were made',
    (WidgetTester tester) async {
      native(tester);
      host.start(options());
      host.addCustomEvent('cart', <String, Object?>{'items': 2});
      host.addAnnotation(const RRAnnotation.timelineMarker('Checkout'));
      host.addMeta(<String, Object>{'plan': 'team'});
      host.addPageviewMeta(<String, Object>{'tab': 'home'});
      host.stop(resetRecordingId: true);
      await tester.pump();
      expect(calls.map((MethodCall call) => call.method), <String>[
        'start',
        'addCustomEvent',
        'addAnnotation',
        'addMeta',
        'addPageviewMeta',
        'stop',
      ]);
      expect(calls[1].arguments, <Object?>[
        'cart',
        <String, Object?>{'items': 2},
      ]);
      expect(calls[2].arguments, <String, Object?>{
        'type': 'timelineMarker',
        'text': 'Checkout',
      });
      expect(calls.last.arguments, true);
      // The guest leaves with the recording Dart started.
      expect(order.last, 'recorder.leave');
    },
  );

  testWidgets('an error of the native SDK reaches the Dart errorHandler', (
    WidgetTester tester,
  ) async {
    native(tester);
    host.start(options());
    await tester.pump();
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      uploader.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('error', 'no network'),
      ),
      (ByteData? reply) {},
    );
    expect(errors, hasLength(1));
    expect('${errors.single}', contains('no network'));
  });

  testWidgets(
    'a build without the native uploader reports it and starts nothing',
    (WidgetTester tester) async {
      native(tester);
      missing = true;
      host.start(options());
      await tester.pump();
      expect(errors, hasLength(1));
      expect('${errors.single}', contains('native uploader'));
      expect(host.getRecordingId(), '');
      expect(
        order,
        containsAllInOrder(<String>['recorder.join', 'recorder.leave']),
      );
    },
  );

  testWidgets('with no ID yet, asking for it also asks the native side', (
    WidgetTester tester,
  ) async {
    native(tester);
    // Native code started the recording, and Dart only attached: no call of Dart's own has
    // been answered with the ID (rule 7).
    expect(host.getRecordingId(), '');
    expect(host.getRecordingId(), '');
    await tester.pump();
    expect(
      order.where((String call) => call == 'uploader.getRecordingId'),
      hasLength(1),
    );
    expect(host.getRecordingId(), 'recording-1');
    expect(made(), isEmpty);
  });

  testWidgets(
    'the ID is asked for when the Flutter screen joins a recording native code started',
    (WidgetTester tester) async {
      native(tester);
      await tester.pump();
      order.clear();
      recording = <String, Object?>{};
      RRMobile.attach();
      await tester.pump();
      expect(
        order,
        containsAllInOrder(<String>[
          'recorder.join',
          'uploader.getRecordingId',
        ]),
      );
      expect(host.getRecordingId(), 'recording-1');
      // On the web there is no native recorder to attach to.
    },
    skip: kIsWeb,
  );

  testWidgets(
    'the ID is asked for again when the app comes back to the front',
    (WidgetTester tester) async {
      native(tester);
      host.start(options());
      await tester.pump();
      calls.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 2));
      expect(
        calls.map((MethodCall call) => call.method),
        contains('getRecordingId'),
      );
      host.stop(resetRecordingId: false);
      await tester.pump();
    },
  );
}
