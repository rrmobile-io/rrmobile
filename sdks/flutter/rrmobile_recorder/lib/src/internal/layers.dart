import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'wireframe.dart';

/// A Flutter screen that shows HTML, split into layers by draw order
/// (specs/feature-specs/016-flutter-on-the-web.md, rules 50 to 53).
///
/// On the web rrweb records the HTML inside a Flutter screen as the elements they are, and the
/// Flutter screen goes into frames. One frame under Flutter's view would put every HTML view
/// over everything Flutter drew. So what Flutter draws over an HTML view goes into a layer above
/// that view, which gets a frame of its own right after the view's element.
class Layers {
  Layers._(this.trees, this.over, this._layerOf);

  /// A screen with no HTML in it: one layer, the tree as it is (rule 50).
  Layers.single(Node root)
    : trees = <int, Node>{0: root},
      over = const <int, int>{},
      _layerOf = const <int, int>{};

  /// Each layer's tree. Layer 0 is always there. A layer holds the screen with only its own
  /// wireframes drawing (rule 53).
  final Map<int, Node> trees;

  /// For each layer above 0, Flutter's ID of the HTML view it is drawn over.
  final Map<int, int> over;

  final Map<int, int> _layerOf;
  final Map<int, Set<int>> _held = <int, Set<int>>{};

  /// True when the screen is one layer.
  bool get isSingle => trees.length == 1 && trees.containsKey(0);

  /// The layer the wireframe [id] draws in.
  int layerOf(int id) => _layerOf[id] ?? 0;

  /// The layers that hold the wireframe [id]: the one it draws in, and every layer where it
  /// only holds something of the layer.
  Iterable<int> holding(int id) sync* {
    for (final MapEntry<int, Node> entry in trees.entries) {
      if ((_held[entry.key] ??= ids(entry.value)).contains(id)) {
        yield entry.key;
      }
    }
  }

  /// Style that draws nothing by itself, and changes how what is inside is drawn. A wireframe
  /// that only holds something of a layer keeps these.
  static const Set<String> _carried = <String>{
    'opacity',
    'borderRadius',
    'clip',
    'transform',
    'blur',
  };

  static const List<String> _placing = <String>[
    'x',
    'y',
    'width',
    'height',
    'scrollX',
    'scrollY',
    'contentWidth',
    'contentHeight',
  ];

  /// Splits [root]. [htmlViews] maps the ID of each wireframe that stands for an HTML view to
  /// Flutter's ID of that view.
  static Layers split(Node root, Map<int, int> htmlViews) {
    if (htmlViews.isEmpty) {
      return Layers.single(root);
    }
    final _Split split = _Split(htmlViews);
    split.walk(root, const _Matrix.identity(), null);
    if (split.views.isEmpty) {
      return Layers.single(root);
    }
    final Set<int> used = <int>{0, ...split.layerOf.values};
    final Map<int, Node> trees = <int, Node>{};
    final Map<int, int> over = <int, int>{};
    for (final int layer in used.toList()..sort()) {
      trees[layer] = split.only(root, layer, true)!;
      if (layer > 0) {
        over[layer] = htmlViews[split.views[layer - 1].id]!;
      }
    }
    return Layers._(trees, over, split.layerOf);
  }

  /// The ID of every wireframe in [node].
  static Set<int> ids(Node node, [Set<int>? into]) {
    final Set<int> all = into ?? <int>{};
    all.add(node.id);
    for (final Node child in node.children) {
      ids(child, all);
    }
    return all;
  }
}

class _View {
  const _View(this.id, this.index, this.seen);

  final int id;
  final int index;

  /// The part of the HTML view that is seen. Null when none of it is.
  final Rect? seen;
}

class _Split {
  _Split(this.htmlViews);

  final Map<int, int> htmlViews;

  /// The HTML views, in the order Flutter draws them.
  final List<_View> views = <_View>[];
  final Map<int, int> layerOf = <int, int>{};
  int _layer = 0;

  static double _number(Object? value) => value is num ? value.toDouble() : 0;

  static Rect? _cut(Rect box, Rect? clip) {
    if (clip == null) {
      return box.width > 0 && box.height > 0 ? box : null;
    }
    final Rect cut = box.intersect(clip);
    return cut.width > 0 && cut.height > 0 ? cut : null;
  }

  /// True when the wireframe draws something of its own. A view that only holds others does not.
  static bool _paints(Node node) {
    if (node.type != WireframeType.view && node.type != WireframeType.root) {
      return true;
    }
    final Object? style = node.props['style'];
    if (style is! Map) {
      return false;
    }
    for (final Object? key in style.keys) {
      if (!Layers._carried.contains(key)) {
        return true;
      }
    }
    return false;
  }

  /// Gives every wireframe its layer (rules 51 and 52). [place] maps the parent's content to the
  /// screen, and [clip] is where the parents cut off, on the screen.
  void walk(Node node, _Matrix place, Rect? clip) {
    final Map<String, Object?> props = node.props;
    final double width = _number(props['width']);
    final double height = _number(props['height']);
    _Matrix own = place.moved(_number(props['x']), _number(props['y']));
    final Object? style = props['style'];
    if (style is Map) {
      final Object? transform = style['transform'];
      if (transform is Map) {
        own = own.turned(transform, width, height);
      }
    }
    // Of a wireframe that is turned, the upright box around it.
    final Rect? seen = _cut(own.bounds(width, height), clip);
    if (htmlViews.containsKey(node.id)) {
      views.add(_View(node.id, views.length, seen));
      return;
    }
    if (seen != null && _paints(node)) {
      // Drawn after an HTML view and over it: the layer above that view. A layer never goes
      // down again, so two wireframes keep their order.
      for (final _View view in views) {
        final Rect? html = view.seen;
        if (view.index >= _layer && html != null && html.overlaps(seen)) {
          _layer = view.index + 1;
        }
      }
    }
    layerOf[node.id] = _layer;
    if (node.children.isEmpty) {
      return;
    }
    final bool scrolls =
        props.containsKey('scrollX') || props.containsKey('scrollY');
    final bool cuts = scrolls || (style is Map && style['clip'] == true);
    final Rect? inner = cuts ? (seen ?? Rect.zero) : clip;
    final _Matrix content = scrolls
        ? own.moved(-_number(props['scrollX']), -_number(props['scrollY']))
        : own;
    for (final Node child in node.children) {
      walk(child, content, inner);
    }
  }

  /// The screen with only what [layer] draws (rule 53).
  Node? only(Node node, int layer, bool isRoot) {
    if (htmlViews.containsKey(node.id)) {
      if (layer != 0) {
        return null;
      }
      // rrweb records the HTML. The guest reads nothing inside it, and makes an empty view
      // at its box (rule 15).
      return Node(
        id: node.id,
        type: WireframeType.view,
        props: <String, Object?>{
          for (final String key in const <String>['x', 'y', 'width', 'height'])
            if (node.props.containsKey(key)) key: node.props[key],
        },
        children: const <Node>[],
      );
    }
    bool same = true;
    final List<Node> children = <Node>[];
    for (final Node child in node.children) {
      final Node? kept = only(child, layer, false);
      if (kept == null) {
        same = false;
      } else {
        same = same && identical(kept, child);
        children.add(kept);
      }
    }
    final bool mine = layerOf[node.id] == layer;
    if (!mine && children.isEmpty && !isRoot) {
      return null;
    }
    if (mine) {
      return same
          ? node
          : Node(
              id: node.id,
              type: node.type,
              props: node.props,
              children: children,
              ignored: node.ignored,
              focused: node.focused,
            );
    }
    // It holds something of the layer and is not in it: a box that draws nothing, and still
    // places, cuts off and scrolls what is inside.
    final Object? style = node.props['style'];
    final Map<String, Object?> carried = <String, Object?>{
      if (style is Map)
        for (final MapEntry<Object?, Object?> entry in style.entries)
          if (Layers._carried.contains(entry.key))
            entry.key! as String: entry.value,
    };
    return Node(
      id: node.id,
      type: node.type == WireframeType.root
          ? WireframeType.root
          : WireframeType.view,
      props: <String, Object?>{
        for (final String key in Layers._placing)
          if (node.props.containsKey(key)) key: node.props[key],
        if (carried.isNotEmpty) 'style': carried,
      },
      children: children,
    );
  }
}

/// A point `(x, y)` of a wireframe's own box is at `(a*x + c*y + e, b*x + d*y + f)` on the screen.
class _Matrix {
  const _Matrix(this.a, this.b, this.c, this.d, this.e, this.f);

  const _Matrix.identity() : a = 1, b = 0, c = 0, d = 1, e = 0, f = 0;

  final double a;
  final double b;
  final double c;
  final double d;
  final double e;
  final double f;

  _Matrix moved(double x, double y) =>
      _Matrix(a, b, c, d, a * x + c * y + e, b * x + d * y + f);

  _Matrix _times(_Matrix other) => _Matrix(
    a * other.a + c * other.b,
    b * other.a + d * other.b,
    a * other.c + c * other.d,
    b * other.c + d * other.d,
    a * other.e + c * other.f + e,
    b * other.e + d * other.f + f,
  );

  /// The format's transform of a box of [width] by [height]: turned and resized around a point
  /// of the box (specs/format/wireframes.md, Rotation and scale).
  _Matrix turned(Map<Object?, Object?> transform, double width, double height) {
    double number(String key, double otherwise) {
      final Object? value = transform[key];
      return value is num ? value.toDouble() : otherwise;
    }

    final double angle = number('rotation', 0) * math.pi / 180;
    final double scaleX = number('scaleX', 1);
    final double scaleY = number('scaleY', 1);
    final double originX = number('originX', 0.5) * width;
    final double originY = number('originY', 0.5) * height;
    final double cos = math.cos(angle);
    final double sin = math.sin(angle);
    return moved(originX, originY)
        ._times(
          _Matrix(
            cos * scaleX,
            sin * scaleX,
            -sin * scaleY,
            cos * scaleY,
            0,
            0,
          ),
        )
        .moved(-originX, -originY);
  }

  Rect bounds(double width, double height) {
    double left = double.infinity;
    double top = double.infinity;
    double right = double.negativeInfinity;
    double bottom = double.negativeInfinity;
    for (final (double x, double y) in <(double, double)>[
      (0, 0),
      (width, 0),
      (0, height),
      (width, height),
    ]) {
      final double atX = a * x + c * y + e;
      final double atY = b * x + d * y + f;
      left = math.min(left, atX);
      top = math.min(top, atY);
      right = math.max(right, atX);
      bottom = math.max(bottom, atY);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}
