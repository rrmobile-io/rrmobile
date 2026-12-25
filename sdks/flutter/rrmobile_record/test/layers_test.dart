import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/src/internal/tree/changes.dart';
import 'package:rrmobile_record/src/internal/tree/differ.dart';
import 'package:rrmobile_record/src/internal/tree/layers.dart';
import 'package:rrmobile_record/src/internal/tree/wireframe.dart';

/// A Flutter screen that shows HTML, split into layers by draw order
/// (specs/feature-specs/016-flutter-on-the-web.md, rules 50 to 53).
void main() {
  Node box(
    int id,
    double x,
    double y,
    double width,
    double height, {
    String type = WireframeType.view,
    Map<String, Object?> more = const <String, Object?>{},
    List<Node> children = const <Node>[],
  }) => Node(
    id: id,
    type: type,
    props: <String, Object?>{
      if (type != WireframeType.root) 'x': x,
      if (type != WireframeType.root) 'y': y,
      'width': width,
      'height': height,
      ...more,
    },
    children: children,
  );

  const Map<String, Object?> filled = <String, Object?>{
    'style': <String, Object?>{'backgroundColor': '#ff0000'},
  };

  Node text(int id, double x, double y, [double width = 100]) => box(
    id,
    x,
    y,
    width,
    20,
    type: WireframeType.text,
    more: const <String, Object?>{'text': 't'},
  );

  Node screen(List<Node> children) => box(
    1,
    0,
    0,
    400,
    700,
    type: WireframeType.root,
    more: filled,
    children: children,
  );

  List<int> idsOf(Node node) => (Layers.ids(node).toList()..sort());

  Node? find(Node node, int id) {
    if (node.id == id) {
      return node;
    }
    for (final Node child in node.children) {
      final Node? found = find(child, id);
      if (found != null) {
        return found;
      }
    }
    return null;
  }

  test('a screen with no HTML is one layer, the tree as it is (rule 50)', () {
    final Node root = screen(<Node>[text(2, 10, 10)]);
    final Layers layers = Layers.split(root, const <int, int>{});
    expect(layers.trees.keys, <int>[0]);
    expect(identical(layers.trees[0], root), isTrue);
    expect(layers.over, isEmpty);
  });

  test(
    'what is drawn after an HTML view and over it goes into the layer above it (rule 51)',
    () {
      final Node root = screen(<Node>[
        text(2, 10, 10),
        box(3, 10, 100, 300, 200), // the HTML view
        text(4, 250, 150), // a badge over its edge
        text(5, 10, 400), // under it on the page, drawn later
      ]);
      final Layers layers = Layers.split(root, const <int, int>{3: 7});
      expect(layers.trees.keys, <int>[0, 1]);
      expect(layers.over, <int, int>{1: 7});
      // Layer 0 keeps the HTML view's place as an empty view (rule 15).
      expect(idsOf(layers.trees[0]!), <int>[1, 2, 3]);
      final Node html = find(layers.trees[0]!, 3)!;
      expect(html.type, WireframeType.view);
      expect(html.props, <String, Object?>{
        'x': 10.0,
        'y': 100.0,
        'width': 300.0,
        'height': 200.0,
      });
      // A layer never goes down again, so the two wireframes keep their order.
      expect(idsOf(layers.trees[1]!), <int>[1, 4, 5]);
    },
  );

  test('a wireframe that does not reach the HTML view stays under it', () {
    final Node root = screen(<Node>[
      box(3, 10, 100, 300, 200),
      text(4, 10, 400),
    ]);
    final Layers layers = Layers.split(root, const <int, int>{3: 0});
    expect(layers.trees.keys, <int>[0]);
    expect(idsOf(layers.trees[0]!), <int>[1, 3, 4]);
  });

  test(
    'a view that only holds others is not over the HTML; what it holds can be',
    () {
      final Node root = screen(<Node>[
        box(3, 10, 100, 300, 200),
        // A full-screen box with no look of its own, such as a stack.
        box(
          6,
          0,
          0,
          400,
          700,
          children: <Node>[text(7, 10, 400), text(8, 20, 120)],
        ),
      ]);
      final Layers layers = Layers.split(root, const <int, int>{3: 0});
      expect(idsOf(layers.trees[0]!), <int>[1, 3, 6, 7]);
      expect(idsOf(layers.trees[1]!), <int>[1, 6, 8]);
    },
  );

  test(
    'a wireframe that holds something of a layer stays as a box that draws nothing (rule 53)',
    () {
      final Node root = screen(<Node>[
        box(3, 10, 100, 300, 200),
        box(
          6,
          0,
          50,
          400,
          600,
          more: const <String, Object?>{
            'scrollX': 0,
            'scrollY': 40,
            'contentHeight': 2000,
            'style': <String, Object?>{
              'backgroundColor': '#00ff00',
              'opacity': 0.5,
              'clip': true,
            },
          },
          children: <Node>[text(7, 20, 120)],
        ),
      ]);
      final Layers layers = Layers.split(root, const <int, int>{3: 0});
      // The list has a background over the HTML view, so it is in layer 1 with its text.
      final Node whole = find(layers.trees[1]!, 6)!;
      expect(
        whole.props['style'],
        isA<Map<Object?, Object?>>().having(
          (Map<Object?, Object?> s) => s['backgroundColor'],
          'background',
          '#00ff00',
        ),
      );
      final Node ghostRoot = layers.trees[1]!;
      expect(ghostRoot.type, WireframeType.root);
      expect(ghostRoot.props, <String, Object?>{
        'width': 400.0,
        'height': 700.0,
      });
    },
  );

  test(
    'a parent of a lower layer keeps its place, its scrolling and its cutting off, without its look',
    () {
      final Node root = screen(<Node>[
        box(
          6,
          0,
          50,
          400,
          600,
          more: const <String, Object?>{
            'scrollX': 0,
            'scrollY': 40,
            'contentHeight': 2000,
            'style': <String, Object?>{
              'backgroundColor': '#00ff00',
              'opacity': 0.5,
            },
          },
          children: <Node>[box(3, 10, 100, 300, 200), text(7, 20, 120)],
        ),
      ]);
      final Layers layers = Layers.split(root, const <int, int>{3: 0});
      expect(idsOf(layers.trees[0]!), <int>[1, 3, 6]);
      expect(idsOf(layers.trees[1]!), <int>[1, 6, 7]);
      final Node ghost = find(layers.trees[1]!, 6)!;
      expect(ghost.type, WireframeType.view);
      expect(ghost.props, <String, Object?>{
        'x': 0.0,
        'y': 50.0,
        'width': 400.0,
        'height': 600.0,
        'scrollX': 0,
        'scrollY': 40,
        'contentHeight': 2000,
        'style': <String, Object?>{'opacity': 0.5},
      });
    },
  );

  test('an HTML view scrolled out of sight makes no layer (rule 52)', () {
    Node list(double scrollY) => box(
      6,
      0,
      100,
      400,
      300,
      more: <String, Object?>{'scrollX': 0, 'scrollY': scrollY},
      children: <Node>[box(3, 0, 0, 400, 200), text(7, 10, 600)],
    );
    // An app bar drawn after the list, over its top.
    final Node bar = box(9, 0, 0, 400, 100, more: filled);
    // Scrolled far down: none of the HTML view is seen.
    final Layers away = Layers.split(
      screen(<Node>[list(500), bar]),
      const <int, int>{3: 0},
    );
    expect(away.trees.keys, <int>[0]);
    // Scrolled half under the bar: Flutter cuts the HTML off there itself, so the bar needs no layer.
    final Layers under = Layers.split(
      screen(<Node>[list(100), bar]),
      const <int, int>{3: 0},
    );
    expect(under.trees.keys, <int>[0]);
    // A bar that reaches down over the part that is seen does.
    final Node tall = box(9, 0, 0, 400, 150, more: filled);
    final Layers over = Layers.split(
      screen(<Node>[list(0), tall]),
      const <int, int>{3: 0},
    );
    expect(over.trees.keys, <int>[0, 1]);
    expect(idsOf(over.trees[1]!), <int>[1, 9]);
  });

  test('of a turned wireframe the upright box around it counts (rule 52)', () {
    Node bar(Map<String, Object?> style) => box(
      4,
      0,
      300,
      200,
      20,
      more: <String, Object?>{
        'style': <String, Object?>{'backgroundColor': '#000000', ...style},
      },
    );
    final Node html = box(3, 90, 100, 20, 150);
    // As drawn, the bar lies under the HTML view's lower edge and does not reach it.
    final Layers flat = Layers.split(
      screen(<Node>[html, bar(const <String, Object?>{})]),
      const <int, int>{3: 0},
    );
    expect(flat.trees.keys, <int>[0]);
    // Turned by a quarter around its middle, it stands up through the view.
    final Layers turned = Layers.split(
      screen(<Node>[
        html,
        bar(const <String, Object?>{
          'transform': <String, Object?>{'rotation': 90},
        }),
      ]),
      const <int, int>{3: 0},
    );
    expect(turned.trees.keys, <int>[0, 1]);
  });

  test('two HTML views: a wireframe over the second only is in layer 2', () {
    final Node root = screen(<Node>[
      box(3, 10, 100, 300, 100),
      box(4, 10, 400, 300, 100),
      text(5, 20, 420),
    ]);
    final Layers layers = Layers.split(root, const <int, int>{3: 11, 4: 12});
    expect(layers.trees.keys, <int>[0, 2]);
    expect(layers.over, <int, int>{2: 12});
    expect(idsOf(layers.trees[2]!), <int>[1, 5]);
  });

  test(
    'a wireframe that moves to another layer is removed from the one and added to the other (rule 57)',
    () {
      Node at(double y) =>
          screen(<Node>[box(3, 10, 100, 300, 200), text(4, 20, y)]);
      final Layers before = Layers.split(at(400), const <int, int>{3: 0});
      final Layers after = Layers.split(at(150), const <int, int>{3: 0});
      expect(before.trees.keys, <int>[0]);
      expect(after.trees.keys, <int>[0, 1]);
      final Changes changes = Differ.diff(before.trees[0]!, after.trees[0]!);
      final Map<String, Object?> data = changes.mutation();
      expect(data['removes'], <Object?>[
        <String, Object?>{'parentId': 1, 'id': 4},
      ]);
      expect(data['adds'], isEmpty);
    },
  );
}
