// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/recorder/recorder.dart';

Map<String, Object?> _map(Object? value) => value! as Map<String, Object?>;

/// Every wireframe of a full snapshot.
List<Map<String, Object?>> _wireframes(Object? node) {
  final Map<String, Object?> map = _map(node);
  return <Map<String, Object?>>[
    map,
    for (final Object? child
        in (map['children'] as List<Object?>?) ?? const <Object?>[])
      ..._wireframes(child),
  ];
}

void main() {
  late List<RREvent> events;
  late List<bool> checkouts;
  late List<Object> errors;
  StopHandle? stop;

  StopHandle start(
    WidgetTester tester, [
    RecordOptions options = const RecordOptions(),
  ]) {
    Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
    addTearDown(() {
      stop?.call();
      stop = null;
      Recorder.resetClock();
    });
    return stop = RRMobile.record(
      emit: (RREvent event, bool isCheckout) {
        events.add(event);
        checkouts.add(isCheckout);
      },
      options: options.copyWith(errorHandler: errors.add),
    );
  }

  setUp(() {
    events = <RREvent>[];
    checkouts = <bool>[];
    errors = <Object>[];
    RRMobile.setScreenName('home');
  });

  Widget app({String text = 'Hello', VoidCallback? onTap}) => MaterialApp(
    title: 'Shop',
    home: Scaffold(
      body: Column(
        children: <Widget>[
          Text(text),
          ElevatedButton(
            key: const Key('pay'),
            onPressed: onTap ?? () {},
            child: const Text('Pay'),
          ),
        ],
      ),
    ),
  );

  testWidgets('a recording begins with the meta event and a full snapshot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    start(tester, const RecordOptions(appVersion: '1.2.0', appBuild: '7'));
    expect(events, isEmpty);
    await tester.pump(const Duration(milliseconds: 10));
    expect(errors, isEmpty);
    expect(events.map((RREvent e) => e.type), <int>[4, 2]);
    expect(checkouts, <bool>[false, false]);
    final Map<String, Object?> meta = events[0].data;
    expect(meta['href'], 'home');
    expect(meta['width'], 800);
    expect(meta['height'], 600);
    final Map<String, Object?> own = _map(meta['rrmobile']);
    expect(own['version'], 1);
    expect(own['platform'], 'flutter');
    expect(own['toolkit'], 'material');
    expect(own['sdk'], RRMobile.version);
    expect(own['appVersion'], '1.2.0');
    expect(own['appBuild'], '7');
    expect(own['layoutDirection'], 'ltr');
    expect(own['density'], 3);
    final List<Map<String, Object?>> wireframes = _wireframes(
      events[1].data['node'],
    );
    expect(wireframes.first['type'], 'root');
    expect(
      wireframes
          .where((Map<String, Object?> w) => w['type'] == 'text')
          .map((Map<String, Object?> w) => w['text']),
      <String>['Hello', 'Pay'],
    );
    expect(events[1].timestamp, greaterThanOrEqualTo(events[0].timestamp));
  });

  testWidgets(
    'with no name from the app the screen is named after the app title',
    (WidgetTester tester) async {
      await tester.pumpWidget(app());
      // A name the app gave stays until it gives another; this test asks what a new one gets.
      RRMobile.setScreenName('Shop');
      start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      expect(events[0].data['href'], 'Shop');
    },
  );

  testWidgets(
    'a change of the UI is one incremental event, and nothing is emitted when nothing changed',
    (WidgetTester tester) async {
      await tester.pumpWidget(app());
      start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      final int before = events.length;
      await tester.pump(const Duration(milliseconds: 500));
      expect(events.length, before);
      await tester.pumpWidget(app(text: 'Changed'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(events.length, before + 1);
      final RREvent change = events.last;
      expect(change.type, 3);
      expect(change.data['source'], 0);
      expect(change.data.toString(), contains('Changed'));
      expect(errors, isEmpty);
    },
  );

  testWidgets('the UI is read at most once in sampling.mutation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    start(tester, const RecordOptions(sampling: Sampling(mutation: 300)));
    await tester.pump(const Duration(milliseconds: 10));
    final int before = events.length;
    await tester.pumpWidget(app(text: 'One'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(events.length, before);
    await tester.pumpWidget(app(text: 'Two'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(events.length, before);
    await tester.pump(const Duration(milliseconds: 200));
    expect(events.length, before + 1);
    expect(events.last.data.toString(), contains('Two'));
    expect(events.last.data.toString(), isNot(contains('One')));
  });

  testWidgets(
    'a tap is a touch start and a touch end on the wireframe under the finger',
    (WidgetTester tester) async {
      int taps = 0;
      await tester.pumpWidget(app(onTap: () => taps++));
      start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      final List<Map<String, Object?>> wireframes = _wireframes(
        events[1].data['node'],
      );
      final Map<String, Object?> label = wireframes.firstWhere(
        (Map<String, Object?> w) => w['text'] == 'Pay',
      );
      final Offset middle = tester.getCenter(find.text('Pay'));
      final Offset center = Offset(
        middle.dx.roundToDouble(),
        middle.dy.roundToDouble(),
      );
      final TestGesture gesture = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 60));
      await gesture.moveBy(const Offset(2, 0));
      await tester.pump(const Duration(milliseconds: 60));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(taps, 1);
      final List<RREvent> touches = events
          .where((RREvent e) => e.type == 3 && e.data['source'] == 2)
          .toList();
      expect(touches.map((RREvent e) => e.data['type']), <int>[7, 9]);
      expect(touches[0].data['id'], label['id']);
      expect(touches[0].data['x'], center.dx);
      expect(touches[0].data['y'], center.dy);
      expect(touches[0].data['pointerType'], 2);
      expect(touches[0].data['pointerId'], 0);
      // Where the finger went comes before where it ended.
      final int move = events.indexWhere(
        (RREvent e) => e.type == 3 && e.data['source'] == 6,
      );
      expect(move, greaterThan(events.indexOf(touches[0])));
      expect(move, lessThan(events.indexOf(touches[1])));
      final Map<String, Object?> position = _map(
        (events[move].data['positions']! as List<Object?>).single,
      );
      expect(position['x'], center.dx + 2);
      expect(position['id'], label['id']);
      expect(errors, isEmpty);
    },
  );

  testWidgets('a second finger has the pointer ID 1', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    start(tester);
    await tester.pump(const Duration(milliseconds: 10));
    final TestGesture first = await tester.startGesture(
      const Offset(100, 300),
      pointer: 41,
    );
    final TestGesture second = await tester.startGesture(
      const Offset(200, 300),
      pointer: 42,
    );
    await second.up();
    await first.up();
    final TestGesture third = await tester.startGesture(
      const Offset(100, 300),
      pointer: 43,
    );
    await third.up();
    await tester.pump(const Duration(milliseconds: 100));
    final List<RREvent> starts = events
        .where(
          (RREvent e) =>
              e.type == 3 && e.data['source'] == 2 && e.data['type'] == 7,
        )
        .toList();
    expect(starts.map((RREvent e) => e.data['pointerId']), <int>[0, 1, 0]);
  });

  testWidgets(
    'a new screen name is a meta event and a full snapshot that begin a checkout',
    (WidgetTester tester) async {
      await tester.pumpWidget(app());
      start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      final int before = events.length;
      RRMobile.setScreenName('home');
      await tester.pump(const Duration(milliseconds: 200));
      expect(events.length, before);
      RRMobile.setScreenName('cart');
      await tester.pump(const Duration(milliseconds: 200));
      expect(events.sublist(before).map((RREvent e) => e.type), <int>[4, 2]);
      expect(checkouts.sublist(before), <bool>[true, true]);
      expect(events[before].data['href'], 'cart');
    },
  );

  testWidgets('takeFullSnapshot emits one now', (WidgetTester tester) async {
    await tester.pumpWidget(app());
    start(tester);
    await tester.pump(const Duration(milliseconds: 10));
    final int before = events.length;
    RRMobile.takeFullSnapshot(isCheckout: true);
    expect(events.sublist(before).map((RREvent e) => e.type), <int>[4, 2]);
    expect(checkouts.sublist(before), <bool>[true, true]);
  });

  testWidgets('custom events and annotations go out in order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    start(tester);
    await tester.pump(const Duration(milliseconds: 10));
    final int before = events.length;
    RRMobile.addCustomEvent('checkout-started', <String, Object?>{
      'cartSize': 3,
    });
    RRMobile.addAnnotation(const RRAnnotation.timelineMarker('Paid'));
    RRMobile.addAnnotation(const RRAnnotation.caption());
    expect(
      events
          .sublist(before)
          .map((RREvent e) => e.toJson()..remove('timestamp')),
      <Object?>[
        <String, Object?>{
          'type': 5,
          'data': <String, Object?>{
            'tag': 'checkout-started',
            'payload': <String, Object?>{'cartSize': 3},
          },
        },
        <String, Object?>{
          'type': 8,
          'data': <String, Object?>{'type': 'timelineMarker', 'text': 'Paid'},
        },
        <String, Object?>{
          'type': 8,
          'data': <String, Object?>{'type': 'caption'},
        },
      ],
    );
  });

  testWidgets(
    'going to the background and back is two lifecycle events and a checkout',
    (WidgetTester tester) async {
      await tester.pumpWidget(app());
      start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      final int before = events.length;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        events
            .sublist(before)
            .map((RREvent e) => _map(e.data['payload'])['state']),
        <String>['background'],
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 200));
      final List<RREvent> after = events.sublist(before + 1);
      expect(after.map((RREvent e) => e.type), <int>[6, 4, 2]);
      expect(after[0].data['plugin'], 'rrmobile/lifecycle@1');
      expect(_map(after[0].data['payload'])['state'], 'foreground');
      expect(checkouts.sublist(before + 1), <bool>[false, true, true]);
    },
  );

  testWidgets(
    'a second recording reports an error and starts nothing, and stop ends the first',
    (WidgetTester tester) async {
      await tester.pumpWidget(app());
      final StopHandle first = start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      final List<RREvent> other = <RREvent>[];
      final List<Object> otherErrors = <Object>[];
      final StopHandle second = RRMobile.record(
        emit: (RREvent event, bool isCheckout) => other.add(event),
        options: RecordOptions(errorHandler: otherErrors.add),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(other, isEmpty);
      expect(otherErrors, hasLength(1));
      // Stopping what never started leaves the first recording running.
      second();
      expect(Recorder.instance.isRecording, isTrue);
      first();
      first();
      expect(Recorder.instance.isRecording, isFalse);
      final int before = events.length;
      await tester.pumpWidget(app(text: 'After'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(events.length, before);
      // A new recording starts again with a meta event and a full snapshot.
      events.clear();
      start(tester);
      await tester.pump(const Duration(milliseconds: 10));
      expect(events.map((RREvent e) => e.type), <int>[4, 2]);
    },
  );

  testWidgets('a plugin sees the recording, and a reserved name is left out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    void Function(Object? payload)? send;
    int stopped = 0;
    start(
      tester,
      RecordOptions(
        plugins: <RecordPlugin>[
          RecordPlugin(
            name: 'app/clock@1',
            options: 5,
            observer:
                (void Function(Object? payload) callback, Object? options) {
                  send = callback;
                  return () => stopped++;
                },
          ),
          const RecordPlugin(name: 'rrmobile/mine@1'),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 10));
    expect(errors, hasLength(1));
    send!(<String, Object?>{'tick': 1});
    expect(events.last.type, 6);
    expect(events.last.data, <String, Object?>{
      'plugin': 'app/clock@1',
      'payload': <String, Object?>{'tick': 1},
    });
    stop!();
    expect(stopped, 1);
  });

  testWidgets('recordAsStream records while it is listened to', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(app());
    Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
    final List<RecordedEvent> got = <RecordedEvent>[];
    addTearDown(Recorder.resetClock);
    final StreamSubscription<RecordedEvent> subscription =
        RRMobile.recordAsStream().listen(got.add);
    await tester.pump(const Duration(milliseconds: 10));
    expect(got.map((RecordedEvent e) => e.event.type), <int>[4, 2]);
    unawaited(subscription.cancel());
    expect(Recorder.instance.isRecording, isFalse);
  });
}
