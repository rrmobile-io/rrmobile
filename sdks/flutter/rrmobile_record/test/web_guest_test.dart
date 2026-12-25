// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/guest.dart';
import 'package:rrmobile_record/rrmobile_record.dart';
import 'package:rrmobile_record/src/internal/recorder/recorder.dart';
import 'package:rrmobile_record/src/internal/web/web_port.dart';
import 'package:rrmobile_record/src/internal/web/web_guest.dart';

/// The Flutter recorder as the guest of rrweb, on the web
/// (specs/feature-specs/016-flutter-on-the-web.md). A made-up script stands in the page's place.
void main() {
  late _Page page;
  late List<Object> errors;

  void clock(WidgetTester tester) {
    Recorder.clock = () => tester.binding.clock.now().millisecondsSinceEpoch;
    addTearDown(() {
      WebGuest.instance.reset();
      Recorder.resetClock();
    });
  }

  setUp(() {
    page = _Page();
    errors = <Object>[];
    WebGuest.instance.port = page;
  });

  Widget app({String text = 'Hello'}) => MaterialApp(
    home: Scaffold(
      body: Column(
        children: <Widget>[
          Text(text),
          const TextField(key: Key('name')),
        ],
      ),
    ),
  );

  /// A screen with HTML in it, as `HtmlElementView` builds one on the web.
  Widget htmlApp({
    String? over = 'Over it',
    String above = 'Above',
  }) => MaterialApp(
    // The banner's box is the whole screen, so it would be a layer over every HTML view.
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: Column(
        children: <Widget>[
          Text(above),
          SizedBox(
            width: 200,
            height: 100,
            child: Stack(
              children: <Widget>[const _Html(), if (over != null) Text(over)],
            ),
          ),
          const Text('Below'),
        ],
      ),
    ),
  );

  List<String> texts(Object? node) {
    final Map<String, Object?> map = node! as Map<String, Object?>;
    return <String>[
      if (map['text'] is String) map['text']! as String,
      for (final Object? child
          in (map['children'] as List<Object?>?) ?? const <Object?>[])
        ...texts(child),
    ];
  }

  Future<void> attach(WidgetTester tester, {bool recording = true}) async {
    page.isRecording = recording;
    RRMobile.attach(options: AttachOptions(errorHandler: errors.add));
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets(
    'attach joins the recording the page started, and hands over the screen',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      await attach(tester);
      expect(errors, isEmpty);
      expect(page.loaded, <bool>[false]); // rrweb is the page's own (rule 24)
      expect(page.started, isNull);
      expect(page.views, <String>['${tester.view.viewId}']);
      final _Tree tree = page.trees.single;
      expect(tree.layer, 0);
      expect(tree.slot, isNull);
      expect(tree.node['type'], 'root');
      expect(texts(tree.node), contains('Hello'));
      final Map<String, Object?> rrmobile =
          tree.meta['rrmobile']! as Map<String, Object?>;
      expect(rrmobile['platform'], 'flutter');
      expect(rrmobile['version'], 1);
    },
  );

  testWidgets('attach before rrweb starts joins when it does (rule 23)', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    await attach(tester, recording: false);
    expect(page.trees, isEmpty);
    expect(page.views, isEmpty);
    page.begin();
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.trees, hasLength(1));
    expect(page.warnings, isEmpty);
    // No warning later either.
    await tester.pump(const Duration(seconds: 6));
    expect(page.warnings, isEmpty);
  });

  testWidgets(
    'attach with no recording that lists the plugin warns once (rule 23)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      await attach(tester, recording: false);
      await tester.pump(const Duration(seconds: 6));
      expect(page.warnings.single, contains('rrmobile/flutter@1'));
      expect(page.trees, isEmpty);
      expect(errors, isEmpty);
    },
  );

  testWidgets(
    'after the screen only what changed is handed over, to layer 0 (rule 50)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      await attach(tester);
      await tester.pumpWidget(app(text: 'Goodbye'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.trees, hasLength(1));
      final _Change change = page.changes.single;
      expect(change.layer, 0);
      expect(change.data['source'], 0);
      expect(jsonEncode(change.data), contains('Goodbye'));
      // A reading that changed nothing hands over nothing (rule 2).
      await tester.pump(const Duration(milliseconds: 400));
      expect(page.changes, hasLength(1));
    },
  );

  testWidgets(
    'the mouse and the touches are rrweb\'s; the focus is the guest\'s (rules 19 and 20)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      await attach(tester);
      await tester.tap(find.byKey(const Key('name')));
      await tester.pump(const Duration(milliseconds: 400));
      final List<Map<String, Object?>> interactions = <Map<String, Object?>>[
        for (final _Change change in page.changes)
          if (change.data['source'] == 2) change.data,
      ];
      expect(interactions, isNotEmpty);
      for (final Map<String, Object?> interaction in interactions) {
        expect(interaction['type'], anyOf(5, 6));
      }
      expect(
        page.changes.where((_Change change) => change.data['source'] == 6),
        isEmpty,
      );
    },
  );

  testWidgets('a screen with HTML is handed over in layers (rules 51 to 57)', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(htmlApp());
    await attach(tester);
    expect(errors, isEmpty);
    expect(page.trees.map((_Tree tree) => tree.layer), <int>[0, 1]);
    final _Tree under = page.trees[0];
    final _Tree over = page.trees[1];
    expect(texts(under.node), <String>['Above']);
    // What is drawn after a wireframe of a layer never goes under it (rule 51).
    expect(texts(over.node), <String>['Over it', 'Below']);
    // The guest names the HTML view by the place Flutter gives it in the page (rule 55).
    expect(over.slot, 'flt-pv-slot-${_Html.viewId}');
    // A change over the HTML goes to its layer only.
    await tester.pumpWidget(htmlApp(over: 'Still over it'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.changes.map((_Change change) => change.layer), <int>[1]);
    expect(jsonEncode(page.changes.single.data), contains('Still over it'));
    // And one under it to layer 0.
    await tester.pumpWidget(htmlApp(over: 'Still over it', above: 'Higher'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.changes.map((_Change change) => change.layer), <int>[1, 0]);
    // Nothing is over the HTML any more: the layer goes, with its frame, and what it held
    // beside the HTML is added to layer 0.
    await tester.pumpWidget(htmlApp(over: null, above: 'Higher'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.removedLayers, <int>[1]);
    expect(page.trees, hasLength(2));
    expect(page.changes.last.layer, 0);
    expect(jsonEncode(page.changes.last.data['adds']), contains('Below'));
    // It comes back: a new layer is handed over whole, and layer 0 loses what moved.
    await tester.pumpWidget(htmlApp(over: 'Again', above: 'Higher'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.trees, hasLength(3));
    expect(page.trees.last.layer, 1);
    expect(texts(page.trees.last.node), <String>['Again', 'Below']);
    expect(page.changes.last.layer, 0);
    expect(page.changes.last.data['removes'], hasLength(1));
  });

  testWidgets(
    'a layer that has no place yet is handed over when the script asks (rule 55)',
    (WidgetTester tester) async {
      clock(tester);
      page.placed = false;
      await tester.pumpWidget(htmlApp());
      await attach(tester);
      expect(page.trees.map((_Tree tree) => tree.layer), <int>[0, 1]);
      // rrweb recorded the HTML view's element.
      page.placed = true;
      page.listener!.wanted('${tester.view.viewId}', <int>[1]);
      expect(page.trees.map((_Tree tree) => tree.layer), <int>[0, 1, 1]);
      await tester.pump(const Duration(seconds: 2));
      expect(errors, isEmpty);
      expect(page.removedLayers, isEmpty);
    },
  );

  testWidgets(
    'a layer whose place never comes: the screen goes into one frame (rule 58)',
    (WidgetTester tester) async {
      clock(tester);
      page.placed = false;
      await tester.pumpWidget(htmlApp());
      await attach(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 200));
      expect(errors, hasLength(1));
      expect(page.removedLayers, <int>[1]);
      final _Tree whole = page.trees.last;
      expect(whole.layer, 0);
      expect(
        texts(whole.node),
        containsAll(<String>['Above', 'Over it', 'Below']),
      );
      // It stays in one frame, and is reported once.
      await tester.pumpWidget(htmlApp(over: 'Still over it'));
      await tester.pump(const Duration(seconds: 2));
      expect(errors, hasLength(1));
      expect(page.changes.last.layer, 0);
      expect(page.trees.last, same(whole));
    },
  );

  testWidgets(
    'a hidden page is waited for: Flutter draws nothing there (rule 58)',
    (WidgetTester tester) async {
      clock(tester);
      page.placed = false;
      page.where = WebPlace.hidden;
      await tester.pumpWidget(htmlApp());
      await attach(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(errors, isEmpty);
      expect(page.removedLayers, isEmpty);
      // The page is shown again, and rrweb records the HTML view's element: the next look
      // hands the layer over, also where the script did not ask.
      final int before = page.trees.length;
      page.placed = true;
      await tester.pump(const Duration(seconds: 1));
      expect(page.trees.length, before + 1);
      expect(page.trees.last.layer, 1);
      await tester.pump(const Duration(seconds: 10));
      expect(errors, isEmpty);
    },
  );

  testWidgets(
    'an HTML view that Flutter never shows where it is looked for: one frame, after five looks (rule 58)',
    (WidgetTester tester) async {
      clock(tester);
      page.placed = false;
      page.where = WebPlace.none;
      await tester.pumpWidget(htmlApp());
      await attach(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(errors, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 200));
      expect(errors, hasLength(1));
      expect(page.removedLayers, <int>[1]);
      expect(page.trees.last.layer, 0);
    },
  );

  testWidgets(
    'the script asks for the layers again, and the guest answers from what it holds (rule 8)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(htmlApp());
      await attach(tester);
      expect(page.trees, hasLength(2));
      // rrweb took a full snapshot. No frame is drawn in between.
      page.listener!.wanted('${tester.view.viewId}', null);
      expect(page.trees.map((_Tree tree) => tree.layer), <int>[0, 1, 0, 1]);
      expect(texts(page.trees[3].node), <String>['Over it', 'Below']);
    },
  );

  testWidgets(
    'an element of Flutter\'s own that rrweb does not block: the guest leaves (rule 62)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      await attach(tester);
      page.listener!.unblocked(<String>['flt-semantics-host']);
      page.listener!.unblocked(<String>['flt-semantics-host']);
      expect(errors, hasLength(1));
      expect(page.warnings.single, contains('blockSelector'));
      expect(page.removedViews, hasLength(1));
      await tester.pumpWidget(app(text: 'Goodbye'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(page.trees, hasLength(1));
      expect(page.changes, isEmpty);
    },
  );

  testWidgets(
    'rrweb stops and starts again: the screen is handed over to each recording',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      await attach(tester);
      page.end();
      expect(page.removedViews, hasLength(1));
      await tester.pumpWidget(app(text: 'Goodbye'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(page.trees, hasLength(1));
      page.begin();
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.trees, hasLength(2));
      expect(texts(page.trees.last.node), contains('Goodbye'));
    },
  );

  testWidgets('the handle of attach leaves, and rrweb goes on (rule 26)', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    page.isRecording = true;
    final StopHandle leave = RRMobile.attach();
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.trees, hasLength(1));
    leave();
    leave();
    expect(page.removedViews, hasLength(1));
    expect(page.stops, 0);
    expect(page.listener, isNull);
    await tester.pumpWidget(app(text: 'Goodbye'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(page.changes, isEmpty);
  });

  testWidgets('the app\'s calls are rrweb\'s (rules 32 and 33)', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    await attach(tester);
    RRMobile.addCustomEvent('paid', <String, Object?>{'amount': 3});
    expect(page.events.single.convert, isFalse);
    expect(page.events.single.event, <String, Object?>{
      'type': 5,
      'data': <String, Object?>{
        'tag': 'paid',
        'payload': <String, Object?>{'amount': 3},
      },
    });
    RRMobile.addAnnotation(const RRAnnotation.timelineMarker('Paid'));
    expect(page.events.last.convert, isTrue);
    expect(page.events.last.event['type'], 8);
    // A screen's name adds nothing yet: a meta event that no snapshot of the page follows
    // would leave rrweb's replay empty.
    RRMobile.setScreenName('Checkout');
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.events, hasLength(2));
    expect(page.trees, hasLength(1));
    // The recording is the page's: no snapshot of the page is taken.
    RRMobile.takeFullSnapshot();
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.trees, hasLength(2));
    expect(page.snapshots, isEmpty);
    expect(errors, isEmpty);
  });

  testWidgets(
    'a Dart plugin\'s event enters the stream under its own name (rule 31)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      page.isRecording = true;
      RRMobile.attach(
        options: AttachOptions(
          plugins: <RecordPlugin>[
            RecordPlugin(
              name: 'app/taps@1',
              observer: (void Function(Object? payload) emit, Object? options) {
                emit(<String, Object?>{'count': 1});
                return () {};
              },
            ),
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      // The screen's name, where an earlier test left one, is another event.
      final _Event event = page.events.singleWhere(
        (_Event event) => event.event['type'] == 6,
      );
      expect(event.convert, isFalse);
      expect(event.event['type'], 6);
      expect(event.event['data'], <String, Object?>{
        'plugin': 'app/taps@1',
        'payload': <String, Object?>{'count': 1},
      });
    },
  );

  testWidgets(
    'Dart starts rrweb with the options that mean the same for the page (rules 22 and 29)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      final List<String> emitted = <String>[];
      expect(
        WebGuest.instance.join(
          own: RecordOptions(
            errorHandler: errors.add,
            checkoutEveryNms: 60000,
            maskInputOptions: const <InputKind, bool>{InputKind.email: false},
            maskTextKeywords: const <String>['secret'],
            blockSelector: const <Object>['card'],
            sampling: const Sampling(scroll: 250, input: InputSampling.last),
          ),
          emit: (String json, bool isCheckout) => emitted.add(json),
        ),
        isTrue,
      );
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 200));
      expect(errors, isEmpty);
      expect(page.loaded, <bool>[true]);
      expect(page.started, <String, Object?>{
        'checkoutEveryNms': 60000,
        'maskAllInputs': true,
        'maskInputOptions': <String, Object?>{'email': false},
        'sampling': <String, Object?>{'scroll': 250, 'input': 'last'},
      });
      expect(WebGuest.instance.startedRrweb, isTrue);
      expect(page.trees, hasLength(1));
      page.emit!('{"type":4}', true);
      expect(emitted, <String>['{"type":4}']);
      // rrweb's own snapshot when Dart started it (rule 32).
      RRMobile.takeFullSnapshot(isCheckout: true);
      expect(page.snapshots, <bool>[true]);
      // Leaving stops rrweb (rule 26).
      WebGuest.instance.leave();
      expect(page.stops, 1);
      expect(page.removedViews, hasLength(1));
    },
  );

  testWidgets(
    'the uploader\'s recording is rrweb\'s where the page has the scripts (rules 22, 34 and 35)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      final List<RREvent> emitted = <RREvent>[];
      final List<bool> checkouts = <bool>[];
      final List<String> formats = <String>[];
      final void Function() stop = RRMobileWebHost.record(
        RecordOptions(errorHandler: errors.add),
        (RREvent event, bool isCheckout) {
          emitted.add(event);
          checkouts.add(isCheckout);
        },
        format: formats.add,
      );
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.started, isNotNull);
      expect(WebGuest.instance.startedRrweb, isTrue);
      // Nothing is known of the format until rrweb emits.
      expect(formats, isEmpty);
      page.emit!(
        '{"type":4,"data":{"href":"https://app.example/","width":800,"height":600},"timestamp":1700000000001}',
        false,
      );
      page.emit!(
        '{"type":2,"data":{"node":{"type":0,"id":1,"childNodes":[]}},"timestamp":1700000000002}',
        true,
      );
      expect(formats, <String>['rrweb']);
      expect(emitted.map((RREvent event) => event.type), <int>[4, 2]);
      expect(emitted.first.data['href'], 'https://app.example/');
      expect(emitted.first.timestamp, 1700000000001);
      expect(checkouts, <bool>[false, true]);
      // What is not an event of rrweb's is left out, and nothing is thrown into rrweb.
      page.emit!('[]', false);
      page.emit!('not json', false);
      expect(emitted, hasLength(2));
      expect(errors, hasLength(1));
      stop();
      expect(page.stops, 1);
      // Nothing reaches the uploader after its stop.
      page.emit!('{"type":3,"data":{},"timestamp":1700000000003}', false);
      expect(emitted, hasLength(2));
    },
  );

  testWidgets(
    'where a default script cannot be loaded the uploader\'s recording is made in Dart (rule 39)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      page.problem = 'the converter could not be loaded from its address';
      page.absent = true;
      final List<RREvent> emitted = <RREvent>[];
      final List<String> formats = <String>[];
      final void Function() stop = RRMobileWebHost.record(
        RecordOptions(errorHandler: errors.add),
        (RREvent event, bool isCheckout) => emitted.add(event),
        format: formats.add,
      );
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 200));
      // Not an error: one warning in the browser's log.
      expect(errors, isEmpty);
      expect(page.warnings, hasLength(1));
      expect(page.warnings.single, contains('The recording is made in Dart'));
      expect(formats, <String>['wireframe']);
      expect(page.started, isNull);
      expect(WebGuest.instance.joined, isFalse);
      expect(Recorder.instance.isRecording, isTrue);
      // The wireframe format's meta event and full snapshot.
      expect(emitted.map((RREvent event) => event.type).take(2), <int>[4, 2]);
      expect(emitted.first.data.containsKey('rrmobile'), isTrue);
      stop();
      expect(Recorder.instance.isRecording, isFalse);
    },
  );

  testWidgets(
    'a script the app named that cannot be loaded is an error, and nothing is recorded (rule 41)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      page.problem = 'the converter could not be loaded';
      final List<RREvent> emitted = <RREvent>[];
      final List<String> formats = <String>[];
      final void Function() stop = RRMobileWebHost.record(
        RecordOptions(errorHandler: errors.add),
        (RREvent event, bool isCheckout) => emitted.add(event),
        format: formats.add,
      );
      await tester.pump(const Duration(milliseconds: 10));
      await tester.pump(const Duration(milliseconds: 200));
      expect(errors, hasLength(1));
      expect(formats, isEmpty);
      expect(emitted, isEmpty);
      expect(Recorder.instance.isRecording, isFalse);
      stop();
    },
  );

  testWidgets('a stop before the scripts are loaded starts nothing', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    page.problem = 'rrweb\'s recorder is not in the page';
    page.absent = true;
    final List<String> formats = <String>[];
    RRMobileWebHost.record(
      RecordOptions(errorHandler: errors.add),
      (RREvent event, bool isCheckout) {},
      format: formats.add,
    )();
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 200));
    expect(formats, isEmpty);
    expect(Recorder.instance.isRecording, isFalse);
    expect(page.started, isNull);
    expect(errors, isEmpty);
  });

  testWidgets(
    'Dart does not start a second rrweb on a page that records (rule 37)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      page.isRecording = true;
      WebGuest.instance.join(
        own: RecordOptions(errorHandler: errors.add),
        emit: (String json, bool isCheckout) {},
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.started, isNull);
      expect(errors, hasLength(1));
      expect(WebGuest.instance.joined, isFalse);
      expect(page.trees, isEmpty);
    },
  );

  testWidgets(
    'a script that cannot be loaded is reported, and the view does not join (rule 41)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      page.problem = 'the converter is not in the page';
      await attach(tester);
      expect(errors.single.toString(), contains('the converter'));
      expect(WebGuest.instance.joined, isFalse);
      expect(page.listener, isNull);
      expect(page.trees, isEmpty);
    },
  );

  testWidgets(
    'with attach a default script that cannot be loaded is reported too: '
    'there is no recording in Dart to make',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      page.problem = 'the converter could not be loaded from its address';
      page.absent = true;
      await attach(tester);
      expect(errors.single.toString(), contains('the converter'));
      expect(page.warnings, isEmpty);
      expect(WebGuest.instance.joined, isFalse);
      expect(Recorder.instance.isRecording, isFalse);
    },
  );

  /// A screen with one HTML view, inside whatever [around] puts around it.
  Widget marked([Widget Function(Widget child)? around]) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SizedBox(
        width: 200,
        height: 100,
        child: around == null ? const _Html() : around(const _Html()),
      ),
    ),
  );

  testWidgets(
    'the markers around an HTML view reach rrweb as its marks (rule 17)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(marked());
      await attach(tester);
      expect(errors, isEmpty);
      expect(page.html, <int, String>{_Html.viewId: 'open'});

      Future<void> show(Widget Function(Widget child)? around) async {
        await tester.pumpWidget(marked(around));
        await tester.pump(const Duration(milliseconds: 200));
      }

      await show((Widget child) => RRMask(child: child));
      expect(page.html[_Html.viewId], 'open mask');
      await show((Widget child) => RRIgnore(child: child));
      expect(page.html[_Html.viewId], 'open ignore');
      await show((Widget child) => RRMask(child: RRIgnore(child: child)));
      expect(page.html[_Html.viewId], 'open mask ignore');
      // rrweb has no mark that unmasks.
      await show((Widget child) => RRUnmask(child: child));
      expect(page.html[_Html.viewId], 'open');
      // The reading does not look into a blocked widget: the word is taken back.
      await show((Widget child) => RRBlock(child: child));
      expect(page.html[_Html.viewId], 'closed');
      await show((Widget child) => RRBlock(enabled: false, child: child));
      expect(page.html[_Html.viewId], 'open');
    },
  );

  testWidgets('an HTML view is read in the frame that first shows it (rule 17)', (
    WidgetTester tester,
  ) async {
    clock(tester);
    await tester.pumpWidget(app());
    await attach(tester);
    // A reading was made a moment ago, so the next one would wait for `sampling.mutation`.
    await tester.pumpWidget(app(text: 'Now'));
    expect(page.changes, hasLength(1));
    await tester.pumpWidget(marked((Widget child) => RRMask(child: child)));
    await tester.pump();
    expect(page.html, <int, String>{_Html.viewId: 'open mask'});
    expect(page.said, <String>['${_Html.viewId} open mask']);
  });

  testWidgets(
    'a marker turned on closes an open HTML view in the same frame (rule 17)',
    (WidgetTester tester) async {
      clock(tester);
      Widget blocked(bool enabled) =>
          marked((Widget child) => RRBlock(enabled: enabled, child: child));
      await tester.pumpWidget(blocked(true));
      await attach(tester);
      expect(page.html, isEmpty);
      await tester.pumpWidget(blocked(false));
      expect(page.html, <int, String>{_Html.viewId: 'open'});
      // That reading was made a moment ago, so the next one would wait for `sampling.mutation`.
      await tester.pumpWidget(blocked(true));
      expect(page.html, <int, String>{_Html.viewId: 'closed'});
      await tester.pumpWidget(blocked(false));
      expect(page.html, <int, String>{_Html.viewId: 'open'});
      // A frame in which no marker changed reads nothing before its time.
      final int said = page.said.length;
      await tester.pumpWidget(blocked(false));
      await tester.pump();
      expect(page.said, hasLength(said));
    },
  );

  testWidgets(
    'no HTML view is open before a reading, or after the guest left (rule 17)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(marked());
      await tester.pump(const Duration(milliseconds: 200));
      // Nobody has read the markers: nothing is said, and rrweb records no HTML view.
      expect(page.said, isEmpty);
      page.isRecording = true;
      final StopHandle leave = RRMobile.attach();
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.html[_Html.viewId], 'open');
      leave();
      expect(page.html[_Html.viewId], 'closed');
    },
  );

  testWidgets(
    'RRWebView adds nothing on the web: its frame is rrweb\'s, and onReady does not wait (rule 18)',
    (WidgetTester tester) async {
      clock(tester);
      int ready = 0;
      await tester.pumpWidget(
        marked(
          (Widget child) => RRWebView(
            options: const WebViewOptions(
              allowedOrigins: <String>['https://help.example.com'],
            ),
            onReady: () => ready++,
            child: child,
          ),
        ),
      );
      await attach(tester);
      expect(errors, isEmpty);
      expect(ready, 1);
      // rrweb records the frame as it records any HTML view.
      expect(page.html, <int, String>{_Html.viewId: 'open'});
    },
  );

  testWidgets(
    'an HTML view on a screen that is not drawn keeps what was said of it',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(marked());
      await attach(tester);
      expect(page.html[_Html.viewId], 'open');
      final NavigatorState navigator = tester.state(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (BuildContext context) =>
                const Scaffold(body: Text('Another screen')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.said, <String>['${_Html.viewId} open']);
      navigator.pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));
      expect(page.said, <String>['${_Html.viewId} open']);
    },
  );

  testWidgets(
    'a recording made in Dart and a host recording never run at once (rule 27)',
    (WidgetTester tester) async {
      clock(tester);
      await tester.pumpWidget(app());
      final StopHandle stop = RRMobile.record(
        emit: (RREvent event, bool isCheckout) {},
      );
      await tester.pump(const Duration(milliseconds: 200));
      await attach(tester);
      expect(errors, hasLength(1));
      expect(page.trees, isEmpty);
      stop();
    },
  );
}

class _Tree {
  _Tree(this.layer, this.meta, this.node, this.slot);

  final int layer;
  final Map<String, Object?> meta;
  final Map<String, Object?> node;
  final String? slot;
}

class _Change {
  _Change(this.layer, this.data);

  final int layer;
  final Map<String, Object?> data;
}

class _Event {
  _Event(this.event, this.convert);

  final Map<String, Object?> event;
  final bool convert;
}

/// The package's script, made up: it keeps what the guest gives it.
class _Page implements WebPort {
  String? problem;

  /// With [problem]: a default script could not be loaded.
  bool absent = false;
  bool isRecording = false;

  /// False: a layer above 0 has no place in the recording.
  bool placed = true;

  /// What the page says of an HTML view whose layer waits.
  WebPlace where = WebPlace.unknown;

  final List<bool> loaded = <bool>[];
  WebPortListener? listener;
  final List<String> views = <String>[];
  final List<String> removedViews = <String>[];
  final List<_Tree> trees = <_Tree>[];
  final List<_Change> changes = <_Change>[];
  final List<int> removedLayers = <int>[];
  final List<_Event> events = <_Event>[];
  final List<bool> snapshots = <bool>[];
  final List<String> warnings = <String>[];
  Map<String, Object?>? started;
  void Function(String json, bool isCheckout)? emit;
  int stops = 0;

  /// The page starts rrweb with the plugin.
  void begin() {
    isRecording = true;
    listener?.started();
  }

  void end() {
    isRecording = false;
    listener?.stopped();
  }

  @override
  Future<WebLoad> load(WebScripts scripts, {required bool record}) async {
    loaded.add(record);
    final String? problem = this.problem;
    if (problem == null) {
      return const WebLoad.ok();
    }
    return absent ? WebLoad.absent(problem) : WebLoad.failed(problem);
  }

  @override
  bool connect(WebPortListener listener) {
    this.listener = listener;
    return isRecording;
  }

  @override
  void disconnect() => listener = null;

  @override
  bool get recording => isRecording;

  @override
  void addView(String key) => views.add(key);

  @override
  void removeView(String key) => removedViews.add(key);

  @override
  bool tree(String key, int layer, String json, String? slot) {
    final Map<String, Object?> given = jsonDecode(json) as Map<String, Object?>;
    trees.add(
      _Tree(
        layer,
        given['meta']! as Map<String, Object?>,
        given['node']! as Map<String, Object?>,
        slot,
      ),
    );
    return layer == 0 || placed;
  }

  @override
  void change(String key, int layer, String json) =>
      changes.add(_Change(layer, jsonDecode(json) as Map<String, Object?>));

  @override
  void removeLayer(String key, int layer) => removedLayers.add(layer);

  @override
  WebPlace place(String slot) => placed ? WebPlace.known : where;

  @override
  void event(String key, String json, {required bool convert}) =>
      events.add(_Event(jsonDecode(json) as Map<String, Object?>, convert));

  @override
  void Function() start(
    String options,
    void Function(String json, bool isCheckout) emit,
    void Function(String message)? error,
  ) {
    started = jsonDecode(options) as Map<String, Object?>;
    this.emit = emit;
    // rrweb calls the plugin from inside its `record`.
    begin();
    return () {
      stops++;
      end();
    };
  }

  @override
  void takeFullSnapshot(bool isCheckout) => snapshots.add(isCheckout);

  /// What was last said of each HTML view: `open`, `open mask`, `open ignore`, or `closed`.
  final Map<int, String> html = <int, String>{};

  /// Every word on an HTML view, in order.
  final List<String> said = <String>[];

  @override
  void markHtml(
    int viewId, {
    required bool open,
    required bool mask,
    required bool ignore,
  }) {
    final String word = open
        ? <String>['open', if (mask) 'mask', if (ignore) 'ignore'].join(' ')
        : 'closed';
    if (html[viewId] != word) {
      said.add('$viewId $word');
    }
    html[viewId] = word;
  }

  @override
  void warn(String message) => warnings.add(message);
}

/// An HTML view, as `HtmlElementView` builds one on the web: a platform view with Flutter's ID.
class _Html extends StatelessWidget {
  const _Html();

  static const int viewId = 7;

  @override
  Widget build(BuildContext context) => PlatformViewLink(
    viewType: 'html',
    onCreatePlatformView: (PlatformViewCreationParams params) {
      params.onPlatformViewCreated(viewId);
      return _HtmlController();
    },
    surfaceFactory: (BuildContext context, PlatformViewController controller) =>
        PlatformViewSurface(
          controller: controller,
          gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        ),
  );
}

class _HtmlController extends PlatformViewController {
  @override
  int get viewId => _Html.viewId;

  @override
  Future<void> clearFocus() async {}

  @override
  Future<void> dispatchPointerEvent(PointerEvent event) async {}

  @override
  Future<void> dispose() async {}
}
