import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/src/internal/tree/changes.dart';
import 'package:rrmobile_record/src/internal/tree/differ.dart';
import 'package:rrmobile_record/src/internal/tree/ignored.dart';
import 'package:rrmobile_record/src/internal/tree/values.dart';
import 'package:rrmobile_record/src/internal/tree/wireframe.dart';

/// The difference between two wireframe trees: specs/format/events.md, UI change.
void main() {
  Node node(
    int id, {
    String type = WireframeType.view,
    Map<String, Object?> props = const <String, Object?>{},
    List<Node> children = const <Node>[],
    bool ignored = false,
    bool focused = false,
  }) => Node(
    id: id,
    type: type,
    props: Map<String, Object?>.of(props),
    children: children,
    ignored: ignored,
    focused: focused,
  );

  Node root(List<Node> children) =>
      node(1, type: WireframeType.root, children: children);

  Node textNode(
    int id,
    String text, [
    Map<String, Object?> more = const <String, Object?>{},
  ]) => node(
    id,
    type: WireframeType.text,
    props: <String, Object?>{'text': text, ...more},
  );

  Object? addedId(Map<String, Object?> add) =>
      (add['node']! as Map<String, Object?>)['id'];

  test('nothing changed', () {
    Node tree() => root(<Node>[
      node(
        2,
        props: <String, Object?>{
          'style': <String, Object?>{'opacity': 0.5},
        },
        children: <Node>[textNode(3, 'a')],
      ),
    ]);
    final Changes changes = Differ.diff(tree(), tree());
    expect(changes.hasMutation, isFalse);
    expect(changes.inputs, isEmpty);
    expect(changes.scrolls, isEmpty);
    expect(changes.focused, isEmpty);
    expect(changes.blurred, isEmpty);
    expect(changes.mutation(), <String, Object?>{
      'source': 0,
      'removes': <Object?>[],
      'adds': <Object?>[],
      'texts': <Object?>[],
      'attributes': <Object?>[],
    });
  });

  test('added with children, and removed at the top', () {
    final Node old = root(<Node>[
      node(
        2,
        children: <Node>[
          node(3),
          node(4, children: <Node>[node(5)]),
        ],
      ),
    ]);
    final Node now = root(<Node>[
      node(
        2,
        children: <Node>[
          node(3),
          node(6, children: <Node>[textNode(7, 'new')]),
        ],
      ),
    ]);
    final Changes changes = Differ.diff(old, now);
    // Removing a wireframe removes what is inside it: 5 is not listed.
    expect(changes.removes, <Map<String, Object?>>[
      <String, Object?>{'parentId': 2, 'id': 4},
    ]);
    expect(changes.adds, hasLength(1));
    final Map<String, Object?> add = changes.adds.single;
    expect(add['parentId'], 2);
    expect(add.containsKey('nextId'), isTrue);
    expect(add['nextId'], isNull);
    final Map<String, Object?> added = add['node']! as Map<String, Object?>;
    expect(added['id'], 6);
    expect(
      ((added['children']! as List<Object?>).single!
          as Map<String, Object?>)['text'],
      'new',
    );
  });

  test('nextId is the sibling drawn above, and it is already there', () {
    final Node old = root(<Node>[
      node(2, children: <Node>[node(3), node(6)]),
    ]);
    final Node now = root(<Node>[
      node(2, children: <Node>[node(3), node(4), node(5), node(6)]),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(
      changes.adds.map(
        (Map<String, Object?> add) => <Object?>[addedId(add), add['nextId']],
      ),
      <List<Object?>>[
        <Object?>[5, 6],
        <Object?>[4, 5],
      ],
    );
    expect(changes.removes, isEmpty);
  });

  test('attributes, text and style, with null for what went away', () {
    final Node old = root(<Node>[
      node(
        2,
        props: <String, Object?>{
          'x': 0,
          'y': 10,
          'style': <String, Object?>{
            'opacity': 0.5,
            'clip': true,
            'backgroundColor': '#ff0000',
          },
        },
      ),
      textNode(3, 'Total: 1', <String, Object?>{
        'lineBreaks': <int>[3],
        'masked': true,
      }),
      node(
        4,
        type: WireframeType.progress,
        props: <String, Object?>{'value': 0.2},
      ),
      node(
        8,
        props: <String, Object?>{
          'style': <String, Object?>{'opacity': 0.5},
        },
      ),
    ]);
    final Node now = root(<Node>[
      node(
        2,
        props: <String, Object?>{
          'x': 0,
          'y': 20,
          'style': <String, Object?>{
            'opacity': 0.8,
            'backgroundColor': '#ff0000',
          },
        },
      ),
      textNode(3, 'Total: 2'),
      node(4, type: WireframeType.progress),
      node(8),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(changes.texts, <Map<String, Object?>>[
      <String, Object?>{'id': 3, 'value': 'Total: 2'},
    ]);
    final Map<Object?, Object?> attributes = <Object?, Object?>{
      for (final Map<String, Object?> item in changes.attributes)
        item['id']: item['attributes'],
    };
    // Only what changed. Style is merged key by key, and null removes.
    expect(attributes[2], <String, Object?>{
      'y': 20,
      'style': <String, Object?>{'opacity': 0.8, 'clip': null},
    });
    expect(attributes[3], <String, Object?>{
      'lineBreaks': null,
      'masked': null,
    });
    // A progress value is a UI change, not an input.
    expect(attributes[4], <String, Object?>{'value': null});
    expect(attributes[8], <String, Object?>{
      'style': <String, Object?>{'opacity': null},
    });
    expect(changes.inputs, isEmpty);
    expect(changes.adds, isEmpty);
    expect(changes.removes, isEmpty);
  });

  test(
    'a new text and its new line breaks and spans come in the same changes',
    () {
      final Node old = root(<Node>[
        textNode(3, 'One', <String, Object?>{'lineBreaks': <int>[]}),
      ]);
      final Node now = root(<Node>[
        textNode(3, 'One and two', <String, Object?>{
          'lineBreaks': <int>[4],
          'spans': <Object?>[
            <String, Object?>{'start': 0, 'end': 3},
          ],
        }),
      ]);
      final Changes changes = Differ.diff(old, now);
      expect(changes.texts.single['value'], 'One and two');
      expect(changes.attributes.single['attributes'], <String, Object?>{
        'lineBreaks': <int>[4],
        'spans': <Object?>[
          <String, Object?>{'start': 0, 'end': 3},
        ],
      });
    },
  );

  test('a text that goes back to one line gets an empty list of line breaks', () {
    final Node old = root(<Node>[
      textNode(3, 'Two lines', <String, Object?>{
        'lineBreaks': <int>[4],
      }),
    ]);
    final Node now = root(<Node>[
      textNode(3, 'Two lines', <String, Object?>{'lineBreaks': <int>[]}),
    ]);
    expect(Differ.diff(old, now).attributes, <Map<String, Object?>>[
      <String, Object?>{
        'id': 3,
        'attributes': <String, Object?>{'lineBreaks': <int>[]},
      },
    ]);
    // An empty list and no list are not the same: the second says the lines are not known.
    expect(
      Differ.diff(now, root(<Node>[textNode(3, 'Two lines')])).attributes,
      <Map<String, Object?>>[
        <String, Object?>{
          'id': 3,
          'attributes': <String, Object?>{'lineBreaks': null},
        },
      ],
    );
    // Lists and maps are compared by what they hold.
    expect(
      Differ.diff(
        now,
        root(<Node>[
          textNode(3, 'Two lines', <String, Object?>{'lineBreaks': <int>[]}),
        ]),
      ).attributes,
      isEmpty,
    );
  });

  test('numbers are compared by value', () {
    final Node old = root(<Node>[
      node(
        2,
        props: <String, Object?>{
          'x': 12,
          'vector': <String, Object?>{'w': 1},
        },
      ),
    ]);
    final Node now = root(<Node>[
      node(
        2,
        props: <String, Object?>{
          'x': 12.0,
          'vector': <String, Object?>{'w': 1.0},
        },
      ),
    ]);
    expect(Differ.diff(old, now).hasMutation, isFalse);
  });

  test('inputs, controls and scrolling', () {
    final Node old = root(<Node>[
      node(
        2,
        type: WireframeType.input,
        props: <String, Object?>{'value': '**'},
      ),
      node(
        3,
        type: WireframeType.input,
        props: <String, Object?>{'value': 'a'},
        ignored: true,
      ),
      node(
        4,
        type: WireframeType.checkbox,
        props: <String, Object?>{'checked': false},
      ),
      node(
        5,
        type: WireframeType.slider,
        props: <String, Object?>{'value': 1, 'min': 0},
      ),
      node(6, props: <String, Object?>{'scrollY': 0}),
      node(7, props: <String, Object?>{'scrollX': 5}),
      node(9, type: WireframeType.slider, props: <String, Object?>{'value': 1}),
      node(
        10,
        type: WireframeType.toggle,
        props: <String, Object?>{'checked': true},
      ),
    ]);
    final Node now = root(<Node>[
      node(
        2,
        type: WireframeType.input,
        props: <String, Object?>{'value': '***'},
      ),
      node(
        3,
        type: WireframeType.input,
        props: <String, Object?>{'value': 'ab'},
        ignored: true,
      ),
      node(
        4,
        type: WireframeType.checkbox,
        props: <String, Object?>{'checked': true},
      ),
      node(
        5,
        type: WireframeType.slider,
        props: <String, Object?>{'value': 2.5, 'min': 0},
      ),
      node(6, props: <String, Object?>{'scrollY': 48}),
      node(7, props: <String, Object?>{'scrollX': 5}),
      node(9, type: WireframeType.slider, props: <String, Object?>{'value': 3}),
      node(
        10,
        type: WireframeType.toggle,
        props: <String, Object?>{'checked': false},
      ),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(changes.hasMutation, isFalse);
    // The ignored input says nothing.
    final List<InputChange> inputs = changes.inputs.toList()
      ..sort((InputChange a, InputChange b) => a.id.compareTo(b.id));
    expect(
      inputs.map(
        (InputChange input) => <Object?>[
          input.id,
          input.text,
          input.isChecked,
          input.isText,
          input.isSlider,
        ],
      ),
      <List<Object?>>[
        <Object?>[2, '***', false, true, false],
        <Object?>[4, '', true, false, false],
        <Object?>[5, '2.5', false, false, true],
        <Object?>[9, '3', false, false, true],
        <Object?>[10, '', false, false, false],
      ],
    );
    expect(
      changes.scrolls.map(
        (ScrollChange scroll) => <Object?>[scroll.id, scroll.x, scroll.y],
      ),
      <List<Object?>>[
        <Object?>[6, 0, 48],
      ],
    );
  });

  test('a view that becomes a scrolling wireframe is a change to the view', () {
    final Node before = root(<Node>[
      node(2),
      node(3, props: <String, Object?>{'scrollY': 4}),
    ]);
    final Node after = root(<Node>[
      node(2, props: <String, Object?>{'scrollY': 12}),
      node(3),
    ]);
    final Changes changes = Differ.diff(before, after);
    expect(changes.scrolls, isEmpty);
    final List<Map<String, Object?>> attributes = changes.attributes.toList()
      ..sort(
        (Map<String, Object?> a, Map<String, Object?> b) =>
            (a['id']! as int).compareTo(b['id']! as int),
      );
    expect(attributes, <Map<String, Object?>>[
      <String, Object?>{
        'id': 2,
        'attributes': <String, Object?>{'scrollY': 12},
      },
      <String, Object?>{
        'id': 3,
        'attributes': <String, Object?>{'scrollY': null},
      },
    ]);
    // From then on, moving its content is a scroll.
    final Changes scrolled = Differ.diff(
      after,
      root(<Node>[
        node(2, props: <String, Object?>{'scrollY': 30}),
        node(3),
      ]),
    );
    expect(scrolled.hasMutation, isFalse);
    expect(scrolled.scrolls.single.id, 2);
    expect(scrolled.scrolls.single.x, 0);
    expect(scrolled.scrolls.single.y, 30);
  });

  test('a move to another parent is a remove and an add with the same ID', () {
    final Node old = root(<Node>[
      node(2, children: <Node>[textNode(4, 'x')]),
      node(3),
    ]);
    final Node now = root(<Node>[
      node(2),
      node(3, children: <Node>[textNode(4, 'x')]),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(changes.removes, <Map<String, Object?>>[
      <String, Object?>{'parentId': 2, 'id': 4},
    ]);
    expect(
      changes.adds.map(
        (Map<String, Object?> add) => <Object?>[add['parentId'], addedId(add)],
      ),
      <List<Object?>>[
        <Object?>[3, 4],
      ],
    );
  });

  test('a new order adds again only what moved', () {
    final Node old = root(<Node>[
      node(2, children: <Node>[node(3), node(4), node(5), node(6)]),
    ]);
    final Node now = root(<Node>[
      node(2, children: <Node>[node(4), node(5), node(6), node(3)]),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(changes.removes, <Map<String, Object?>>[
      <String, Object?>{'parentId': 2, 'id': 3},
    ]);
    expect(
      changes.adds.map(
        (Map<String, Object?> add) => <Object?>[addedId(add), add['nextId']],
      ),
      <List<Object?>>[
        <Object?>[3, null],
      ],
    );
  });

  test('moving one item to the front of a list adds that one again', () {
    final Node old = root(<Node>[
      node(2, children: <Node>[node(3), node(4), node(5), node(6)]),
    ]);
    final Node now = root(<Node>[
      node(2, children: <Node>[node(6), node(3), node(4), node(5)]),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(
      changes.removes.map((Map<String, Object?> remove) => remove['id']),
      <Object?>[6],
    );
    expect(
      changes.adds.map(
        (Map<String, Object?> add) => <Object?>[addedId(add), add['nextId']],
      ),
      <List<Object?>>[
        <Object?>[6, 3],
      ],
    );
  });

  test('a new type is a remove and an add', () {
    final Node old = root(<Node>[node(2)]);
    final Node now = root(<Node>[
      node(
        2,
        type: WireframeType.placeholder,
        props: <String, Object?>{'label': 'blocked'},
      ),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(changes.removes, <Map<String, Object?>>[
      <String, Object?>{'parentId': 1, 'id': 2},
    ]);
    expect(
      (changes.adds.single['node']! as Map<String, Object?>)['type'],
      'placeholder',
    );
    expect(changes.attributes, isEmpty);
  });

  test('focus moves from one input to another', () {
    final Node old = root(<Node>[
      node(
        2,
        type: WireframeType.input,
        props: <String, Object?>{'value': ''},
        focused: true,
      ),
      node(3, type: WireframeType.input, props: <String, Object?>{'value': ''}),
      node(
        4,
        type: WireframeType.input,
        props: <String, Object?>{'value': ''},
        focused: true,
      ),
    ]);
    final Node now = root(<Node>[
      node(2, type: WireframeType.input, props: <String, Object?>{'value': ''}),
      node(
        3,
        type: WireframeType.input,
        props: <String, Object?>{'value': ''},
        focused: true,
      ),
    ]);
    final Changes changes = Differ.diff(old, now);
    expect(changes.focused, <int>[3]);
    // 4 lost focus by leaving; the pipeline emits no blur for a wireframe that is gone.
    expect(changes.blurred.toSet(), <int>{2, 4});
    expect(changes.ids, <int>{1, 2, 3});
  });

  group('ignored inputs', () {
    test('an ignored input keeps what it was recorded with', () {
      // Its value, its look and what is inside it stay; only its place and size follow the
      // widget (specs/api/privacy.md, Ignore, rule 5).
      final Node old = root(<Node>[
        node(
          2,
          type: WireframeType.slider,
          props: <String, Object?>{
            'x': 0,
            'y': 0,
            'width': 100,
            'height': 20,
            'value': 1,
          },
          children: <Node>[
            node(
              3,
              type: WireframeType.image,
              props: <String, Object?>{'vector': 'thumb at 1'},
            ),
          ],
          ignored: true,
        ),
        node(
          4,
          type: WireframeType.slider,
          props: <String, Object?>{'x': 0, 'y': 30, 'value': 1},
          children: <Node>[
            node(
              5,
              type: WireframeType.image,
              props: <String, Object?>{'vector': 'thumb at 1'},
            ),
          ],
        ),
      ]);
      final Node now = root(<Node>[
        node(
          2,
          type: WireframeType.slider,
          props: <String, Object?>{
            'x': 0,
            'y': 8,
            'width': 100,
            'height': 20,
            'value': 9,
          },
          children: <Node>[
            node(
              3,
              type: WireframeType.image,
              props: <String, Object?>{'vector': 'thumb at 9'},
            ),
          ],
          ignored: true,
        ),
        node(
          4,
          type: WireframeType.slider,
          props: <String, Object?>{'x': 0, 'y': 30, 'value': 9},
          children: <Node>[
            node(
              5,
              type: WireframeType.image,
              props: <String, Object?>{'vector': 'thumb at 9'},
            ),
          ],
        ),
      ]);
      final Node kept = Ignored.freeze(old, now);
      final Changes changes = Differ.diff(old, kept);
      expect(changes.attributes, <Map<String, Object?>>[
        <String, Object?>{
          'id': 5,
          'attributes': <String, Object?>{'vector': 'thumb at 9'},
        },
        <String, Object?>{
          'id': 2,
          'attributes': <String, Object?>{'y': 8},
        },
      ]);
      expect(changes.inputs.map((InputChange input) => input.id), <int>[4]);
      // The tree the next change is measured from is what the replay shows.
      expect(kept.children[0].props['value'], 1);
      expect(kept.children[0].children[0].props['vector'], 'thumb at 1');
    });

    test('an ignored input takes the focus of what is inside it', () {
      final Node old = root(<Node>[
        node(
          2,
          children: <Node>[
            node(
              3,
              type: WireframeType.input,
              props: <String, Object?>{'value': 'a'},
            ),
          ],
          ignored: true,
        ),
      ]);
      final Node now = root(<Node>[
        node(
          2,
          children: <Node>[
            node(
              3,
              type: WireframeType.input,
              props: <String, Object?>{'value': 'ab'},
              focused: true,
            ),
          ],
          ignored: true,
        ),
      ]);
      final Node kept = Ignored.freeze(old, now);
      final Changes changes = Differ.diff(old, kept);
      expect(changes.hasMutation, isFalse);
      expect(changes.inputs, isEmpty);
      expect(changes.focused, <int>[3]);
    });

    test('an input is kept only while it is ignored and of the same type', () {
      final Node old = root(<Node>[
        node(
          2,
          type: WireframeType.checkbox,
          props: <String, Object?>{'checked': false},
          ignored: true,
        ),
        node(
          3,
          type: WireframeType.checkbox,
          props: <String, Object?>{'checked': false},
          ignored: true,
        ),
      ]);
      // The marker came off one; the other is now something else.
      final Node now = root(<Node>[
        node(
          2,
          type: WireframeType.checkbox,
          props: <String, Object?>{'checked': true},
        ),
        node(3, ignored: true),
      ]);
      final Node kept = Ignored.freeze(old, now);
      expect(kept.children[0].props['checked'], isTrue);
      expect(kept.children[1].type, WireframeType.view);
    });

    test('a part that moved out of an ignored input is not kept twice', () {
      final Node old = root(<Node>[
        node(
          2,
          children: <Node>[textNode(3, ''), textNode(4, '')],
          ignored: true,
        ),
      ]);
      final Node now = root(<Node>[
        node(2, children: <Node>[textNode(3, '')], ignored: true),
        textNode(4, ''),
      ]);
      final Node kept = Ignored.freeze(old, now);
      expect(kept.children[0].children.map((Node child) => child.id), <int>[3]);
      expect(kept.children[1].id, 4);
    });

    test('a tree with nothing ignored is returned as it is', () {
      final Node old = root(<Node>[node(2)]);
      final Node now = root(<Node>[node(2)]);
      expect(identical(Ignored.freeze(old, now), now), isTrue);
    });
  });

  test('numberText writes a slider value as JSON does', () {
    expect(numberText(2.0), '2');
    expect(numberText(2.5), '2.5');
    expect(numberText(3), '3');
    expect(numberText(double.nan), '0');
    expect(numberText(null), 'null');
  });
}
