// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/guest.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/guest/guest.dart';
import 'package:rrmobile_record/src/internal/recorder/recorder.dart';

/// The Flutter recorder as the guest of a native recorder (feature spec 012). A made-up native
/// side stands behind the two channels.
void main() {
  const MethodChannel control = MethodChannel('io.rrmobile.recorder/control');
  const BasicMessageChannel<Object?> handover = BasicMessageChannel<Object?>(
    'io.rrmobile.recorder/handover',
    StandardMessageCodec(),
  );
  const int base = 1000000000;

  /// The options that are data of a recording native code started.
  Map<String, Object?> hostOptions({
    // The Android SDK's own expression for an email address.
    List<String> patterns = const <String>[
      r'[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+',
    ],
  }) => <String, Object?>{
    'maskAllInputs': true,
    'maskInputOptions': <String, Object?>{},
    'maskTextKeywords': <String>['secret'],
    'maskTextPatterns': patterns,
    'blockSelector': <Object?>[],
    'ignoreSelector': <Object?>[],
    'maskTextSelector': <Object?>[],
    'inlineIconSize': 36,
    'includePii': false,
    'sampling': <String, Object?>{
      'touchMove': 50,
      'touchMoveCallback': 500,
      'touchInteraction': true,
      'touchInteractions': <Object?, Object?>{},
      'scroll': 100,
      'input': 'all',
      'mutation': 100,
    },
  };

  late List<MethodCall> calls;
  late List<List<Object?>> handed;
  late List<Object> errors;

  /// What the native side answers to `join`: the recording that is active, or none.
  Map<String, Object?>? recording;
  bool missing = false;

  /// Not null: the native side's answer to `join` waits for this.
  Completer<void>? held;
  Completer<void>? webHeld;

  /// The native side tells Dart something.
  Future<void> tell(WidgetTester tester, String method, [Object? arguments]) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        control.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, arguments),
        ),
        (ByteData? _) {},
      );

  List<List<Object?>> trees() =>
      handed.where((List<Object?> message) => message[0] == 0).toList();
  List<Map<Object?, Object?>> changes() => <Map<Object?, Object?>>[
    for (final List<Object?> message in handed)
      if (message[0] == 1) message[1]! as Map<Object?, Object?>,
  ];

  List<Map<Object?, Object?>> wireframes(Object? node) {
    final Map<Object?, Object?> map = node! as Map<Object?, Object?>;
    return <Map<Object?, Object?>>[
      map,
      for (final Object? child
          in (map['children'] as List<Object?>?) ?? const <Object?>[])
        ...wireframes(child),
    ];
  }

  setUp(() {
    calls = <MethodCall>[];
    handed = <List<Object?>>[];
    errors = <Object>[];
    recording = null;
    missing = false;
    held = null;
    webHeld = null;
    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(control, (MethodCall call) async {
      if (missing) {
        throw MissingPluginException();
      }
      calls.add(call);
      if (call.method == 'webView') {
        await webHeld?.future;
        return true;
      }
      if (call.method == 'join') {
        final Map<String, Object?> answer = <String, Object?>{
          'idBase': base,
          'recording': recording,
        };
        await held?.future;
        return answer;
      }
      return null;
    });
    messenger.setMockDecodedMessageHandler<Object?>(handover, (
      Object? message,
    ) async {
      handed.add(message! as List<Object?>);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(control, null);
      messenger.setMockDecodedMessageHandler<Object?>(handover, null);
    });
  });

  /// Called first in every test: what it tears down must go before the test's own checks of
  /// what is left running.
  void clock(WidgetTester tester) {
    Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
    addTearDown(() {
      Guest.instance.reset();
      Recorder.resetClock();
    });
  }

  Widget app({String text = 'Hello', VoidCallback? onTap}) => MaterialApp(
    home: Scaffold(
      body: Column(
        children: <Widget>[
          Text(text),
          const Text('a.person@example.com'),
          ElevatedButton(
            key: const Key('pay'),
            onPressed: onTap ?? () {},
            child: const Text('Pay'),
          ),
        ],
      ),
    ),
  );

  testWidgets('a guest that joins a recording hands over its whole subtree', (
    WidgetTester tester,
  ) async {
    clock(tester);
    recording = hostOptions();
    await tester.pumpWidget(app());
    final StopHandle detach = RRMobile.attach(
      options: AttachOptions(errorHandler: errors.add),
    );
    await tester.pump(const Duration(milliseconds: 10));
    expect(errors, isEmpty);
    expect(calls.map((MethodCall call) => call.method), <String>['join']);
    expect(trees(), hasLength(1));
    expect(changes(), isEmpty);
    final Map<Object?, Object?> root =
        trees().single[1]! as Map<Object?, Object?>;
    // The guest's root is a view at the start of the native view that shows Flutter (rule 20).
    expect(root['id'], base + 1);
    expect(root['type'], 'view');
    expect(root['x'], 0);
    expect(root['y'], 0);
    expect(root['width'], 800);
    expect(root['height'], 600);
    expect(trees().single[2], 'material');
    final List<Map<Object?, Object?>> all = wireframes(root);
    // Every ID is the guest's (rule 21), and none is used twice.
    expect(
      all.every((Map<Object?, Object?> w) => (w['id']! as int) > base),
      isTrue,
    );
    expect(
      all.map((Map<Object?, Object?> w) => w['id']).toSet(),
      hasLength(all.length),
    );
    expect(all.any((Map<Object?, Object?> w) => w['text'] == 'Hello'), isTrue);
    // Nothing unmasked leaves Dart (rule 14): the built-in pattern masks the email.
    expect(
      all.any((Map<Object?, Object?> w) => '${w['text']}'.contains('example')),
      isFalse,
    );
    expect(
      all.where((Map<Object?, Object?> w) => w['masked'] == true),
      hasLength(1),
    );
    detach();
    await tester.pump(const Duration(milliseconds: 10));
    expect(calls.last.method, 'leave');
  });

  testWidgets('after the subtree a guest hands over only what changed', (
    WidgetTester tester,
  ) async {
    clock(tester);
    recording = hostOptions();
    await tester.pumpWidget(app());
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    final Map<Object?, Object?> hello = wireframes(
      trees().single[1],
    ).firstWhere((Map<Object?, Object?> w) => w['text'] == 'Hello');
    // A frame that changed nothing hands over nothing (rule 15).
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(handed, hasLength(1));
    await tester.pumpWidget(app(text: 'Goodbye'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(errors, isEmpty);
    expect(trees(), hasLength(1));
    expect(changes(), hasLength(1));
    final Map<Object?, Object?> change = changes().single;
    expect(change['source'], 0);
    expect(change['removes'], isEmpty);
    expect(change['adds'], isEmpty);
    expect(change['texts'], <Object?>[
      <String, Object?>{'id': hello['id'], 'value': 'Goodbye'},
    ]);
  });

  testWidgets('a tap is handed over with the wireframe under it', (
    WidgetTester tester,
  ) async {
    clock(tester);
    recording = hostOptions();
    await tester.pumpWidget(app());
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    final Set<Object?> ids = wireframes(
      trees().single[1],
    ).map((Map<Object?, Object?> w) => w['id']).toSet();
    await tester.tap(find.byKey(const Key('pay')));
    await tester.pump(const Duration(milliseconds: 10));
    final List<Map<Object?, Object?>> touches = changes()
        .where((Map<Object?, Object?> data) => data['source'] == 2)
        .toList();
    expect(touches.map((Map<Object?, Object?> t) => t['type']), <int>[7, 9]);
    expect(ids.contains(touches[0]['id']), isTrue);
    expect(touches[0]['id'], isNot(base + 1));
    expect(touches[0]['x'], isA<num>());
  });

  testWidgets('the guest reads only while a recording is active', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    // attach before the native recording starts (rule 9).
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pumpWidget(app(text: 'Early'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(handed, isEmpty);
    await tell(tester, 'recording', hostOptions());
    await tester.pump(const Duration(milliseconds: 10));
    expect(trees(), hasLength(1));
    // The recording stops: nothing more is handed over.
    await tell(tester, 'recording');
    await tester.pumpWidget(app(text: 'Late'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(handed, hasLength(1));
    // It joins again when the next one starts, with the whole subtree.
    await tell(tester, 'recording', hostOptions());
    await tester.pump(const Duration(milliseconds: 10));
    expect(trees(), hasLength(2));
    expect(
      wireframes(
        trees().last[1],
      ).any((Map<Object?, Object?> w) => w['text'] == 'Late'),
      isTrue,
    );
    expect(errors, isEmpty);
  });

  testWidgets(
    'a recording that starts before the answer to join has come is joined',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      // The host answered `join` with no recording, and then one started. Its word about the
      // recording can reach Dart before its answer does.
      final Completer<void> answer = held = Completer<void>();
      RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
      await tester.pump(const Duration(milliseconds: 10));
      await tell(tester, 'recording', hostOptions());
      await tester.pump(const Duration(milliseconds: 10));
      expect(handed, isEmpty);
      answer.complete();
      await tester.pump(const Duration(milliseconds: 10));
      expect(trees(), hasLength(1));
      expect(errors, isEmpty);
    },
  );

  testWidgets(
    'a recording that stops before the answer to join has come is not joined',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      // The host answered `join` with its recording, which then stopped.
      recording = hostOptions();
      final Completer<void> answer = held = Completer<void>();
      RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
      await tester.pump(const Duration(milliseconds: 10));
      await tell(tester, 'recording');
      answer.complete();
      await tester.pump(const Duration(milliseconds: 200));
      expect(handed, isEmpty);
      expect(errors, isEmpty);
    },
  );

  testWidgets('the host can ask for the whole subtree again', (
    WidgetTester tester,
  ) async {
    clock(tester);
    recording = hostOptions();
    await tester.pumpWidget(app());
    RRMobile.attach();
    await tester.pump(const Duration(milliseconds: 10));
    expect(trees(), hasLength(1));
    await tell(tester, 'treeWanted');
    await tester.pump(const Duration(milliseconds: 10));
    expect(trees(), hasLength(2));
    expect(changes(), isEmpty);
  });

  testWidgets('the options that are data come from the host', (
    WidgetTester tester,
  ) async {
    clock(tester);
    // A pattern Dart cannot read is reported and left out (rule 30).
    recording = hostOptions(patterns: <String>['Hel+o', '(unclosed']);
    await tester.pumpWidget(app());
    RRMobile.attach(
      options: AttachOptions(
        errorHandler: errors.add,
        maskTextFn: (String text, ViewInfo view) => '#' * text.length,
      ),
    );
    await tester.pump(const Duration(milliseconds: 10));
    expect(errors, hasLength(1));
    final List<Map<Object?, Object?>> all = wireframes(trees().single[1]);
    // The host's pattern decides what is masked, and the Dart function masks it (rule 28).
    expect(all.any((Map<Object?, Object?> w) => w['text'] == '#####'), isTrue);
    expect(
      all.any((Map<Object?, Object?> w) => w['text'] == 'a.person@example.com'),
      isTrue,
    );
  });

  testWidgets('the app\'s calls are the host\'s', (WidgetTester tester) async {
    clock(tester);
    recording = hostOptions();
    await tester.pumpWidget(app());
    RRMobile.attach();
    await tester.pump(const Duration(milliseconds: 10));
    RRMobile.setScreenName('checkout');
    RRMobile.addCustomEvent('paid', <String, Object?>{'total': 12});
    RRMobile.addAnnotation(const RRAnnotation.timelineMarker('here'));
    RRMobile.takeFullSnapshot(isCheckout: true);
    await tester.pump(const Duration(milliseconds: 10));
    expect(calls.skip(1).map((MethodCall call) => call.method), <String>[
      'setScreenName',
      'addCustomEvent',
      'addAnnotation',
      'takeFullSnapshot',
    ]);
    expect(calls[1].arguments, 'checkout');
    expect(calls[2].arguments, <Object?>[
      'paid',
      <String, Object?>{'total': 12},
    ]);
    expect(calls[4].arguments, true);
    // Nothing of them is handed over as an event: a full snapshot is the host's to make.
    expect(trees(), hasLength(1));
    expect(changes(), isEmpty);
  });

  testWidgets('each recording that starts is told the screen\'s name', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    RRMobile.setScreenName('cart');
    RRMobile.attach();
    await tester.pump(const Duration(milliseconds: 10));
    int named() => calls
        .where(
          (MethodCall call) =>
              call.method == 'setScreenName' && call.arguments == 'cart',
        )
        .length;
    expect(named(), 1);
    // A recording of the host's that starts knows nothing of a name set before it (rule 25).
    await tell(tester, 'recording', hostOptions());
    await tester.pump(const Duration(milliseconds: 10));
    expect(named(), 2);
    expect(calls.last.method, 'setScreenName');
    expect(trees(), hasLength(1));
  });

  testWidgets('a guest and a recording made in Dart never run at once', (
    WidgetTester tester,
  ) async {
    clock(tester);
    recording = hostOptions();
    await tester.pumpWidget(app());
    expect(RRMobileGuest.join(RecordOptions(errorHandler: errors.add)), isTrue);
    await tester.pump(const Duration(milliseconds: 10));
    expect(trees(), hasLength(1));
    final List<RREvent> events = <RREvent>[];
    final StopHandle stop = RRMobile.record(
      emit: (RREvent event, bool isCheckout) => events.add(event),
      options: RecordOptions(errorHandler: errors.add),
    );
    await tester.pump(const Duration(milliseconds: 10));
    expect(events, isEmpty);
    expect(errors, hasLength(1));
    stop();
    RRMobileGuest.leave();
    await tester.pump(const Duration(milliseconds: 10));
    // The other way round: a recording made in Dart is active, and attach starts nothing.
    final StopHandle own = RRMobile.record(
      emit: (RREvent event, bool isCheckout) => events.add(event),
      options: RecordOptions(errorHandler: errors.add),
    );
    await tester.pump(const Duration(milliseconds: 10));
    expect(events, hasLength(2));
    final int joins = calls
        .where((MethodCall call) => call.method == 'join')
        .length;
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    expect(errors, hasLength(2));
    expect(
      calls.where((MethodCall call) => call.method == 'join'),
      hasLength(joins),
    );
    own();
  });

  // Native views inside the Flutter screen (rules 31 to 35 and 40 to 44).

  /// Flutter's own channel for platform views, answered as an engine would.
  void platformViews(WidgetTester tester) {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (MethodCall call) async => switch (call.method) {
        'create' => 1,
        'resize' => <String, Object?>{
          'width': (call.arguments as Map<Object?, Object?>)['width'],
          'height': (call.arguments as Map<Object?, Object?>)['height'],
        },
        _ => null,
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views,
        null,
      );
    });
  }

  List<List<Object?>> natives() => <List<Object?>>[
    for (final List<Object?> message in handed)
      if (message[0] == 2) message[1]! as List<Object?>,
  ];

  Widget nativeApp(Widget native, {String over = 'Over it'}) => MaterialApp(
    home: Scaffold(
      body: Column(
        children: <Widget>[
          const Text('Above'),
          SizedBox(
            width: 200,
            height: 100,
            child: Stack(children: <Widget>[native, Text(over)]),
          ),
        ],
      ),
    ),
  );

  const Widget label = AndroidView(viewType: 'label', key: Key('native'));

  testWidgets('a native view is a view the host fills, and the host is told', (
    WidgetTester tester,
  ) async {
    clock(tester);
    platformViews(tester);
    recording = hostOptions();
    await tester.pumpWidget(nativeApp(label));
    await tester.pump();
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 200));
    expect(errors, isEmpty);
    // The host is told once, after the subtree that holds the wireframe.
    expect(natives(), hasLength(1));
    expect(handed.last[0], 2);
    final Map<Object?, Object?> named =
        natives().single.single! as Map<Object?, Object?>;
    final List<Map<Object?, Object?>> all = wireframes(trees().single[1]);
    final Map<Object?, Object?> view = all.firstWhere(
      (Map<Object?, Object?> w) => w['id'] == named['id'],
    );
    // Not a placeholder: a view of its box with nothing inside, and an ID of the guest's.
    expect(view['type'], 'view');
    expect(view['width'], 200);
    expect(view['height'], 100);
    expect(view.containsKey('children'), isFalse);
    expect(view['id']! as int, greaterThan(base));
    // The Flutter widget over it is recorded after it, so over it (rule 34).
    final int at = all.indexOf(view);
    expect(
      all.indexWhere((Map<Object?, Object?> w) => w['text'] == 'Over it'),
      greaterThan(at),
    );
    expect(named['view'], isA<int>());
    expect(named['mask'], isNull);
    expect(named['ignore'], isFalse);
    expect(named.containsKey('web'), isFalse);
    // Nothing changed: nothing more is said.
    await tester.pumpWidget(nativeApp(label, over: 'Still over it'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(natives(), hasLength(1));
    // The native view leaves: the host is told there is none.
    await tester.pumpWidget(nativeApp(const SizedBox()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(natives(), hasLength(2));
    expect(natives().last, isEmpty);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'the markers around a native view are handed over, and a block is not',
    (WidgetTester tester) async {
      clock(tester);
      platformViews(tester);
      recording = hostOptions();
      await tester.pumpWidget(
        nativeApp(const RRMask(child: RRIgnore(child: label))),
      );
      await tester.pump();
      RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 200));
      Map<Object?, Object?> named =
          natives().last.single! as Map<Object?, Object?>;
      expect(named['mask'], isTrue);
      expect(named['ignore'], isTrue);
      await tester.pumpWidget(nativeApp(const RRUnmask(child: label)));
      await tester.pump(const Duration(milliseconds: 200));
      named = natives().last.single! as Map<Object?, Object?>;
      expect(named['mask'], isFalse);
      expect(named['ignore'], isFalse);
      // Blocked: a placeholder, and the host never hears of the native view (rule 35).
      await tester.pumpWidget(nativeApp(const RRBlock(child: label)));
      await tester.pump(const Duration(milliseconds: 200));
      expect(natives().last, isEmpty);
      await tell(tester, 'treeWanted');
      await tester.pump(const Duration(milliseconds: 200));
      final List<Map<Object?, Object?>> all = wireframes(trees().last[1]);
      expect(
        all.where((Map<Object?, Object?> w) => w['label'] == 'blocked'),
        hasLength(1),
      );
      expect(errors, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('RRWebView makes the native view a web, with its options', (
    WidgetTester tester,
  ) async {
    clock(tester);
    platformViews(tester);
    recording = hostOptions();
    Widget web(List<String> origins) => RRWebView(
      options: WebViewOptions(allowedOrigins: origins, keepDataUrls: true),
      child: label,
    );
    await tester.pumpWidget(
      nativeApp(web(<String>['https://help.example.com'])),
    );
    await tester.pump();
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 200));
    final Map<Object?, Object?> view = wireframes(
      trees().single[1],
    ).firstWhere((Map<Object?, Object?> w) => w['type'] == 'web');
    expect(view.containsKey('children'), isFalse);
    Map<Object?, Object?> named =
        natives().single.single! as Map<Object?, Object?>;
    expect(named['id'], view['id']);
    expect(named['web'], <String, Object?>{
      'allowedOrigins': <String>['https://help.example.com'],
      'scriptUrl': null,
      'scriptIntegrity': null,
      'keepDataUrls': true,
    });
    // Other options: the host is told, so it starts again with them (rule 43).
    await tester.pumpWidget(
      nativeApp(web(<String>['https://shop.example.com'])),
    );
    await tester.pump(const Duration(milliseconds: 200));
    named = natives().last.single! as Map<Object?, Object?>;
    expect((named['web']! as Map<Object?, Object?>)['allowedOrigins'], <String>[
      'https://shop.example.com',
    ]);
    // No marker: a native view like any other, which the host reads by its own rules (rule 44).
    await tester.pumpWidget(nativeApp(label));
    await tester.pump(const Duration(milliseconds: 200));
    named = natives().last.single! as Map<Object?, Object?>;
    expect(named.containsKey('web'), isFalse);
    expect(errors, isEmpty);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
    'RRWebView tells the host of its web view with no recording, then calls onReady',
    (WidgetTester tester) async {
      clock(tester);
      platformViews(tester);
      // The host has no recording.
      RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
      await tester.pump(const Duration(milliseconds: 10));
      webHeld = Completer<void>();
      int ready = 0;
      Widget web() => RRWebView(
        options: const WebViewOptions(
          allowedOrigins: <String>['https://help.example.com'],
        ),
        onReady: () => ready++,
        child: label,
      );
      await tester.pumpWidget(nativeApp(web()));
      await tester.pump(const Duration(milliseconds: 10));
      final MethodCall told = calls.singleWhere(
        (MethodCall call) => call.method == 'webView',
      );
      final Map<Object?, Object?> arguments =
          told.arguments as Map<Object?, Object?>;
      final Object? viewId = arguments['view'];
      expect(viewId, isA<int>());
      expect(arguments['options'], <String, Object?>{
        'allowedOrigins': <String>['https://help.example.com'],
        'scriptUrl': null,
        'scriptIntegrity': null,
        'keepDataUrls': false,
      });
      // Not before the host has the web view.
      expect(ready, 0);
      webHeld!.complete();
      await tester.pump(const Duration(milliseconds: 10));
      expect(ready, 1);
      // Once for a widget, whatever is built again.
      await tester.pumpWidget(nativeApp(web(), over: 'Built again'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(ready, 1);
      expect(
        calls.where((MethodCall call) => call.method == 'webView'),
        hasLength(1),
      );
      // The widget goes: the host is told.
      await tester.pumpWidget(nativeApp(const SizedBox()));
      await tester.pump(const Duration(milliseconds: 10));
      expect(calls.last.method, 'webViewGone');
      expect(calls.last.arguments, viewId);
      expect(errors, isEmpty);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('onReady does not wait when there is nothing to wait for', (
    WidgetTester tester,
  ) async {
    clock(tester);
    int ready = 0;
    Widget web({bool enabled = true, Widget child = const SizedBox()}) =>
        MaterialApp(
          home: RRWebView(
            enabled: enabled,
            options: const WebViewOptions(
              allowedOrigins: <String>['https://help.example.com'],
            ),
            onReady: () => ready++,
            child: child,
          ),
        );
    // The app has not attached: there is no native recorder to tell.
    await tester.pumpWidget(web());
    expect(ready, 1);
    expect(calls, isEmpty);
    await tester.pumpWidget(const SizedBox());
    // A marker that is turned off does nothing.
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pumpWidget(web(enabled: false));
    expect(ready, 2);
    await tester.pumpWidget(const SizedBox());
    // Inside a block the web view is not recorded: the host is not told of it.
    await tester.pumpWidget(RRBlock(child: web()));
    expect(ready, 3);
    await tester.pumpWidget(const SizedBox());
    ready = 2;
    // No native view shows up inside it: two seconds, and no longer.
    await tester.pumpWidget(web());
    await tester.pump(const Duration(milliseconds: 1900));
    expect(ready, 2);
    await tester.pump(const Duration(milliseconds: 200));
    expect(ready, 3);
    expect(calls.where((MethodCall call) => call.method == 'webView'), isEmpty);
    expect(errors, isEmpty);
  });

  testWidgets('the host is told of sensitive content before the screen', (
    WidgetTester tester,
  ) async {
    clock(tester);
    recording = hostOptions();
    Widget shown({required bool sensitive}) => MaterialApp(
      home: sensitive
          ? const SensitiveContent(
              sensitivity: ContentSensitivity.sensitive,
              child: Text('Card number'),
            )
          : const Text('Card number'),
    );
    List<Object?> words() => <Object?>[
      for (final List<Object?> message in handed)
        if (message[0] == 3) message[1],
    ];
    await tester.pumpWidget(shown(sensitive: true));
    RRMobile.attach();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(words(), <Object?>[true]);
    expect(
      handed.indexWhere((List<Object?> message) => message[0] == 3),
      lessThan(handed.indexWhere((List<Object?> message) => message[0] == 0)),
    );
    // Not again while nothing changed.
    await tester.pump(const Duration(milliseconds: 200));
    expect(words(), <Object?>[true]);
    await tester.pumpWidget(shown(sensitive: false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(words(), <Object?>[true, false]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a recording made in Dart keeps a native view a placeholder', (
    WidgetTester tester,
  ) async {
    clock(tester);
    platformViews(tester);
    final List<RREvent> events = <RREvent>[];
    await tester.pumpWidget(nativeApp(label));
    await tester.pump();
    final StopHandle stop = RRMobile.record(
      emit: (RREvent event, bool isCheckout) => events.add(event),
    );
    await tester.pump(const Duration(milliseconds: 200));
    addTearDown(stop.call);
    final RREvent snapshot = events.firstWhere((RREvent e) => e.type == 2);
    final String json = '${snapshot.data}';
    expect(json, contains('label: native'));
    expect(natives(), isEmpty);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a missing native recorder is reported', (
    WidgetTester tester,
  ) async {
    clock(tester);
    missing = true;
    await tester.pumpWidget(app());
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    expect(errors, hasLength(1));
    expect(handed, isEmpty);
  });

  testWidgets('attach does nothing where there is no native recorder', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      await tester.pumpWidget(app());
      final StopHandle detach = RRMobile.attach();
      await tester.pump(const Duration(milliseconds: 10));
      detach();
      expect(calls, isEmpty);
      expect(handed, isEmpty);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
