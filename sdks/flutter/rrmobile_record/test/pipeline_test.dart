import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/src/event.dart';
import 'package:rrmobile_record/src/internal/recorder/pipeline.dart';
import 'package:rrmobile_record/src/internal/tree/wireframe.dart';
import 'package:rrmobile_record/src/options.dart';

class _Emitted {
  _Emitted(this.event, this.isCheckout);

  final RREvent event;
  final bool isCheckout;

  int get type => event.type;
  Object? get source => event.data['source'];
}

/// How readings become events: specs/api/recorder.md and specs/platforms/flutter.md, How the UI
/// is observed.
void main() {
  late List<_Emitted> emitted;
  late List<Object> errors;

  setUp(() {
    emitted = <_Emitted>[];
    errors = <Object>[];
  });

  Pipeline pipeline([
    RecordOptions options = const RecordOptions(),
    void Function(RREvent, bool)? emit,
  ]) => Pipeline(
    options,
    emit ??
        (RREvent event, bool isCheckout) =>
            emitted.add(_Emitted(event, isCheckout)),
    errors.add,
  );

  const Map<String, Object?> meta = <String, Object?>{
    'href': 'Home',
    'width': 400.0,
    'height': 800.0,
  };

  Wireframe input(
    int id,
    String value, {
    bool focused = false,
    bool ignored = false,
  }) => Wireframe(id, WireframeType.input, 0, 0, 100, 20)
    ..value = value
    ..mask = MaskScope.never
    ..focused = focused
    ..ignored = ignored;

  Wireframe root(List<Wireframe> children) {
    final Wireframe root = Wireframe(1, WireframeType.root, 0, 0, 400, 800);
    for (final Wireframe child in children) {
      root.add(child);
    }
    return root;
  }

  Wireframe label(int id, String text, {double y = 0}) =>
      Wireframe(id, WireframeType.text, 0, y, 100, 20)
        ..text = text
        ..mask = MaskScope.never;

  Wireframe scroller(double y) =>
      Wireframe(5, WireframeType.view, 0, 0, 400, 800)..put('scrollY', y);

  Wireframe slider(double value) =>
      Wireframe(6, WireframeType.slider, 0, 0, 200, 20)..put('value', value);

  List<int> types() => <int>[for (final _Emitted e in emitted) e.type];

  test('the first two events are the meta event and the full snapshot', () {
    final Pipeline p = pipeline();
    // Nothing reaches emit before the first snapshot.
    p.update(root(<Wireframe>[]), 900);
    p.tick(900);
    p.interaction(<String, Object?>{
      'source': 2,
      'type': 7,
      'id': 1,
      'x': 1.0,
      'y': 2.0,
    }, 900);
    expect(emitted, isEmpty);
    expect(p.started, isFalse);
    p.snapshot(root(<Wireframe>[label(2, 'Hi')]), meta, 1000);
    expect(types(), <int>[4, 2]);
    expect(emitted.every((_Emitted e) => !e.isCheckout), isTrue);
    expect(emitted[0].event.data, <String, Object?>{
      'href': 'Home',
      'width': 400,
      'height': 800,
    });
    expect(emitted[0].event.data['width'], isA<int>());
    final Map<String, Object?> data = emitted[1].event.data;
    expect(data['initialOffset'], <String, Object?>{'top': 0, 'left': 0});
    expect((data['node']! as Map<String, Object?>)['type'], 'root');
    expect(emitted.map((_Emitted e) => e.event.timestamp), <int>[1000, 1000]);
    expect(p.started, isTrue);
  });

  test(
    'custom, annotation and plugin events are held until the first snapshot',
    () {
      final Pipeline p = pipeline();
      p.extra(Pipeline.eventCustom, <String, Object?>{
        'tag': 'a',
        'payload': 1,
      }, 500);
      p.extra(Pipeline.eventAnnotation, <String, Object?>{
        'type': 'caption',
        'text': 'x',
      }, 600);
      expect(emitted, isEmpty);
      p.snapshot(root(<Wireframe>[]), meta, 1000);
      expect(types(), <int>[4, 2, 5, 8]);
      // They follow it, no earlier than it is.
      expect(emitted.map((_Emitted e) => e.event.timestamp), <int>[
        1000,
        1000,
        1000,
        1000,
      ]);
      p.extra(Pipeline.eventPlugin, <String, Object?>{
        'plugin': 'p',
        'payload': null,
      }, 1100);
      expect(types().last, 6);
      expect(emitted.last.isCheckout, isFalse);
    },
  );

  test(
    'a UI change, then a checkout after checkoutEveryNth incremental events',
    () {
      final Pipeline p = pipeline(const RecordOptions(checkoutEveryNth: 2));
      p.snapshot(root(<Wireframe>[label(2, 'a')]), meta, 1000);
      p.update(root(<Wireframe>[label(2, 'b')]), 1100);
      expect(types(), <int>[4, 2, 3]);
      expect(emitted.last.source, 0);
      expect(emitted.last.event.data['texts'], <Object?>[
        <String, Object?>{'id': 2, 'value': 'b'},
      ]);
      // Custom events do not count.
      p.extra(Pipeline.eventCustom, <String, Object?>{
        'tag': 't',
        'payload': null,
      }, 1150);
      p.update(root(<Wireframe>[label(2, 'c')]), 1200);
      expect(types(), <int>[4, 2, 3, 5, 3, 4, 2]);
      expect(emitted.sublist(5).every((_Emitted e) => e.isCheckout), isTrue);
      expect(
        emitted.sublist(0, 5).every((_Emitted e) => !e.isCheckout),
        isTrue,
      );
      // The checkout is written from the last reading, with the timestamp of the event that
      // made it due.
      final Map<String, Object?> node =
          emitted.last.event.data['node']! as Map<String, Object?>;
      expect(
        ((node['children']! as List<Object?>).single!
            as Map<String, Object?>)['text'],
        'c',
      );
      expect(emitted.last.event.timestamp, 1200);
      // The count starts again.
      p.update(root(<Wireframe>[label(2, 'd')]), 1300);
      expect(types().last, 3);
    },
  );

  test(
    'a checkout when an incremental event comes more than checkoutEveryNms later',
    () {
      final Pipeline p = pipeline(const RecordOptions(checkoutEveryNms: 1000));
      p.snapshot(root(<Wireframe>[label(2, 'a')]), meta, 1000);
      p.update(root(<Wireframe>[label(2, 'b')]), 2000);
      // Exactly 1000 ms is not more than 1000 ms.
      expect(types(), <int>[4, 2, 3]);
      p.interaction(<String, Object?>{
        'source': 2,
        'type': 7,
        'id': 1,
        'x': 0,
        'y': 0,
      }, 2001);
      expect(types(), <int>[4, 2, 3, 3, 4, 2]);
      expect(emitted[4].isCheckout && emitted[5].isCheckout, isTrue);
      expect(emitted[4].event.timestamp, 2001);
      // A tick with nothing to emit makes no checkout.
      p.tick(5000);
      expect(emitted, hasLength(6));
    },
  );

  test('a snapshot asked for as a checkout says so', () {
    final Pipeline p = pipeline();
    p.snapshot(root(<Wireframe>[]), meta, 1000);
    p.snapshot(root(<Wireframe>[]), meta, 2000, isCheckout: true);
    expect(emitted.map((_Emitted e) => e.isCheckout), <bool>[
      false,
      false,
      true,
      true,
    ]);
  });

  test(
    'with sampling.input all, every value; with last, the value at the blur',
    () {
      final Pipeline all = pipeline();
      all.snapshot(root(<Wireframe>[input(3, '', focused: true)]), meta, 1000);
      all.update(root(<Wireframe>[input(3, 'a', focused: true)]), 1100);
      all.update(root(<Wireframe>[input(3, 'ab', focused: true)]), 1200);
      expect(
        emitted
            .where((_Emitted e) => e.source == 5)
            .map((_Emitted e) => e.event.data['text']),
        <String>['a', 'ab'],
      );

      emitted.clear();
      final Pipeline last = pipeline(
        const RecordOptions(sampling: Sampling(input: InputSampling.last)),
      );
      last.snapshot(
        root(<Wireframe>[input(3, '', focused: true), input(4, '')]),
        meta,
        1000,
      );
      last.update(
        root(<Wireframe>[input(3, 'a', focused: true), input(4, '')]),
        1100,
      );
      last.update(
        root(<Wireframe>[input(3, 'ab', focused: true), input(4, '')]),
        1200,
      );
      last.tick(5000);
      expect(emitted.where((_Emitted e) => e.source == 5), isEmpty);
      last.update(
        root(<Wireframe>[input(3, 'ab'), input(4, '', focused: true)]),
        5100,
      );
      final List<_Emitted> after = emitted.sublist(2);
      // The value, then the blur, then the focus of the next input.
      expect(
        after.map(
          (_Emitted e) => <Object?>[
            e.source,
            e.event.data['type'],
            e.event.data['id'],
          ],
        ),
        <List<Object?>>[
          <Object?>[5, null, 3],
          <Object?>[2, 6, 3],
          <Object?>[2, 5, 4],
        ],
      );
      expect(after.first.event.data, <String, Object?>{
        'source': 5,
        'id': 3,
        'text': 'ab',
        'isChecked': false,
      });
    },
  );

  test(
    'with sampling.input last, a control is emitted at once and a slider after 300 ms',
    () {
      final Pipeline p = pipeline(
        const RecordOptions(sampling: Sampling(input: InputSampling.last)),
      );
      Wireframe box(bool checked) =>
          Wireframe(7, WireframeType.checkbox, 0, 0, 20, 20)
            ..put('checked', checked);
      p.snapshot(root(<Wireframe>[box(false), slider(1)]), meta, 1000);
      p.update(root(<Wireframe>[box(true), slider(2)]), 1100);
      expect(
        emitted.sublist(2).map((_Emitted e) => e.event.data),
        <Map<String, Object?>>[
          <String, Object?>{
            'source': 5,
            'id': 7,
            'text': '',
            'isChecked': true,
          },
        ],
      );
      p.update(root(<Wireframe>[box(true), slider(2.5)]), 1200);
      p.tick(1400);
      expect(emitted, hasLength(3));
      p.tick(1500);
      expect(emitted.last.event.data, <String, Object?>{
        'source': 5,
        'id': 6,
        'text': '2.5',
        'isChecked': false,
      });
      expect(emitted.last.event.timestamp, 1500);
      p.tick(3000);
      expect(emitted, hasLength(4));
    },
  );

  test('a waiting input that left the tree is dropped, with no blur', () {
    final Pipeline p = pipeline(
      const RecordOptions(sampling: Sampling(input: InputSampling.last)),
    );
    p.snapshot(root(<Wireframe>[input(3, '', focused: true)]), meta, 1000);
    p.update(root(<Wireframe>[input(3, 'a', focused: true)]), 1100);
    p.update(root(<Wireframe>[]), 1200);
    expect(emitted.sublist(2).map((_Emitted e) => e.source), <Object?>[0]);
  });

  test('an ignored input emits no input events', () {
    final Pipeline p = pipeline();
    p.snapshot(root(<Wireframe>[input(3, '', ignored: true)]), meta, 1000);
    p.update(root(<Wireframe>[input(3, 'secret', ignored: true)]), 1100);
    expect(emitted, hasLength(2));
  });

  test(
    'scrolls are sampled per wireframe, and the last position is always emitted',
    () {
      final Pipeline p = pipeline(
        const RecordOptions(sampling: Sampling(scroll: 100)),
      );
      p.snapshot(root(<Wireframe>[scroller(0)]), meta, 1000);
      p.update(root(<Wireframe>[scroller(10)]), 1010);
      p.update(root(<Wireframe>[scroller(20)]), 1050);
      p.update(root(<Wireframe>[scroller(30)]), 1080);
      expect(
        emitted.sublist(2).map((_Emitted e) => e.event.data),
        <Map<String, Object?>>[
          <String, Object?>{'source': 3, 'id': 5, 'x': 0, 'y': 10},
        ],
      );
      p.tick(1100);
      expect(emitted, hasLength(3));
      p.tick(1110);
      expect(emitted.last.event.data, <String, Object?>{
        'source': 3,
        'id': 5,
        'x': 0,
        'y': 30,
      });
      expect(emitted.last.event.data['y'], isA<int>());
      expect(emitted.last.event.timestamp, 1110);
      p.tick(2000);
      expect(emitted, hasLength(4));
    },
  );

  test('touch interactions are filtered by sampling', () {
    Map<String, Object?> touch(int type) => <String, Object?>{
      'source': 2,
      'type': type,
      'id': 1,
      'x': 1.0,
      'y': 2.5,
    };
    final Pipeline off = pipeline(
      const RecordOptions(sampling: Sampling(touchInteraction: false)),
    );
    off.snapshot(root(<Wireframe>[]), meta, 1000);
    off.interaction(touch(7), 1100);
    off.interaction(<String, Object?>{
      'source': 4,
      'width': 800.0,
      'height': 400.0,
    }, 1200);
    expect(emitted.sublist(2).map((_Emitted e) => e.source), <Object?>[4]);
    expect(emitted.last.event.data['width'], isA<int>());

    emitted.clear();
    final Pipeline some = pipeline(
      const RecordOptions(
        sampling: Sampling(
          touchMove: null,
          touchInteractions: <TouchInteraction, bool>{
            TouchInteraction.touchEnd: false,
            TouchInteraction.focus: false,
          },
        ),
      ),
    );
    some.snapshot(root(<Wireframe>[input(3, '')]), meta, 1000);
    some.interaction(touch(7), 1100);
    some.interaction(touch(9), 1150);
    some.interaction(touch(10), 1160);
    some.interaction(<String, Object?>{
      'source': 6,
      'positions': <Object?>[],
    }, 1170);
    some.update(root(<Wireframe>[input(3, '', focused: true)]), 1200);
    some.update(root(<Wireframe>[input(3, '')]), 1300);
    expect(
      emitted
          .sublist(2)
          .map((_Emitted e) => <Object?>[e.source, e.event.data['type']]),
      <List<Object?>>[
        <Object?>[2, 7],
        <Object?>[2, 10],
        <Object?>[2, 6],
      ],
    );
    expect(emitted[2].event.data['x'], isA<int>());
    expect(emitted[2].event.data['y'], 2.5);
  });

  test(
    'event processors run in order before emit, and one that throws is skipped',
    () {
      RREvent tag(RREvent event, String mark) => RREvent(
        type: event.type,
        data: <String, Object?>{
          ...event.data,
          'marks': <Object?>[...?event.data['marks'] as List<Object?>?, mark],
        },
        timestamp: event.timestamp,
      );
      final Pipeline p = pipeline(
        RecordOptions(
          plugins: <RecordPlugin>[
            RecordPlugin(
              name: 'first',
              eventProcessor: (RREvent event) => tag(event, 'first'),
            ),
            RecordPlugin(
              name: 'broken',
              eventProcessor: (RREvent event) => throw StateError('boom'),
            ),
            const RecordPlugin(name: 'none'),
            RecordPlugin(
              name: 'second',
              eventProcessor: (RREvent event) => tag(event, 'second'),
            ),
          ],
        ),
      );
      p.snapshot(root(<Wireframe>[]), meta, 1000);
      expect(emitted.map((_Emitted e) => e.event.data['marks']), <Object?>[
        <Object?>['first', 'second'],
        <Object?>['first', 'second'],
      ]);
      expect(errors, hasLength(2));
    },
  );

  test('an emit that throws is reported, and the pipeline carries on', () {
    int calls = 0;
    final Pipeline p = pipeline(const RecordOptions(), (
      RREvent event,
      bool isCheckout,
    ) {
      calls++;
      if (event.type == 4) {
        throw StateError('emit failed');
      }
      emitted.add(_Emitted(event, isCheckout));
    });
    p.snapshot(root(<Wireframe>[label(2, 'a')]), meta, 1000);
    p.update(root(<Wireframe>[label(2, 'b')]), 1100);
    expect(calls, 3);
    expect(types(), <int>[2, 3]);
    expect(errors, hasLength(1));
  });

  test('a report that throws does not break the pipeline either', () {
    final Pipeline p = Pipeline(
      const RecordOptions(),
      (RREvent event, bool isCheckout) => throw StateError('emit'),
      (Object error) => throw StateError('report'),
    );
    expect(() => p.snapshot(root(<Wireframe>[]), meta, 1000), returnsNormally);
  });

  test('timestamps never go back', () {
    final Pipeline p = pipeline();
    p.snapshot(root(<Wireframe>[label(2, 'a')]), meta, 1000);
    p.update(root(<Wireframe>[label(2, 'b')]), 900);
    p.extra(Pipeline.eventCustom, <String, Object?>{
      'tag': 't',
      'payload': null,
    }, 800);
    p.interaction(<String, Object?>{
      'source': 4,
      'width': 1,
      'height': 1,
    }, 1200);
    p.extra(Pipeline.eventCustom, <String, Object?>{
      'tag': 't',
      'payload': null,
    }, 1100);
    expect(emitted.map((_Emitted e) => e.event.timestamp), <int>[
      1000,
      1000,
      1000,
      1000,
      1200,
      1200,
    ]);
  });

  test('a call from inside emit comes after the events being delivered', () {
    late Pipeline p;
    bool added = false;
    p = pipeline(const RecordOptions(), (RREvent event, bool isCheckout) {
      emitted.add(_Emitted(event, isCheckout));
      if (event.type == 4 && !added) {
        added = true;
        p.extra(Pipeline.eventCustom, <String, Object?>{
          'tag': 'inside',
          'payload': null,
        }, 1000);
        p.snapshot(root(<Wireframe>[]), meta, 1000, isCheckout: true);
      }
    });
    p.snapshot(root(<Wireframe>[]), meta, 1000);
    // The meta event is still followed by its snapshot.
    expect(types(), <int>[4, 2, 5, 4, 2]);
  });

  test('nothing is emitted after close, also from inside emit', () {
    late Pipeline p;
    p = pipeline(const RecordOptions(), (RREvent event, bool isCheckout) {
      emitted.add(_Emitted(event, isCheckout));
      p.close();
    });
    p.extra(Pipeline.eventCustom, <String, Object?>{
      'tag': 'held',
      'payload': null,
    }, 900);
    p.snapshot(root(<Wireframe>[]), meta, 1000);
    p.update(root(<Wireframe>[label(2, 'a')]), 1100);
    p.extra(Pipeline.eventCustom, <String, Object?>{
      'tag': 't',
      'payload': null,
    }, 1200);
    expect(types(), <int>[4]);
  });

  test('a UI change carries masked values, never the real ones', () {
    final Pipeline p = pipeline();
    Wireframe secret(String value) =>
        Wireframe(2, WireframeType.text, 0, 0, 100, 20)
          ..text = value
          ..mask = MaskScope.always;
    Wireframe field(String value) =>
        Wireframe(3, WireframeType.input, 0, 0, 100, 20)
          ..value = value
          ..mask = MaskScope.always;
    p.snapshot(root(<Wireframe>[secret('Ada'), field('')]), meta, 1000);
    p.update(root(<Wireframe>[secret('Bob Smith'), field('hunter2')]), 1100);
    final String all = emitted
        .map((_Emitted e) => e.event.toJson().toString())
        .join();
    expect(all.contains('Bob'), isFalse);
    expect(all.contains('hunter2'), isFalse);
    expect(all.contains('*** *****'), isTrue);
    expect(all.contains('*******'), isTrue);
  });

  test('focus and blur are touch interactions with no position', () {
    final Pipeline p = pipeline();
    p.snapshot(root(<Wireframe>[input(3, '')]), meta, 1000);
    p.update(root(<Wireframe>[input(3, '', focused: true)]), 1100);
    p.update(root(<Wireframe>[input(3, '')]), 1200);
    expect(
      emitted.sublist(2).map((_Emitted e) => e.event.data),
      <Map<String, Object?>>[
        <String, Object?>{'source': 2, 'type': 5, 'id': 3},
        <String, Object?>{'source': 2, 'type': 6, 'id': 3},
      ],
    );
  });
}
