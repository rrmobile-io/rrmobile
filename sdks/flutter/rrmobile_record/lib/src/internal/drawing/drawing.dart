import 'dart:math' as math;
import 'dart:ui' as ui;

import 'affine.dart';
import 'path_writer.dart';

/// A cut that drawing code set on the canvas, kept as the shape and the transform it was set
/// with, so that it can be written in the space of whichever drawing it cuts.
class ClipShape {
  ClipShape(this.matrix, this.write, {this.evenOdd = false});

  /// The canvas's transform when the clip was set, into the root's space.
  final Affine matrix;

  /// Writes the shape, in the canvas's own units at that time.
  final bool Function(PathWriter writer) write;
  final bool evenOdd;
}

/// A shape that a box can show as well as a drawing can: a rectangle with a fill or a border,
/// and corners that may be round.
class PlainBox {
  PlainBox(
    this.rect,
    this.radius, {
    this.fill,
    this.borderColor,
    this.borderWidth = 0,
  });

  /// Where it is, in the space of the render object that drew it.
  final ui.Rect rect;

  /// The corner radii as the format writes them, or null for square corners.
  final Object? radius;
  final String? fill;
  final String? borderColor;
  final double borderWidth;

  Map<String, Object?> get style => <String, Object?>{
    if (fill != null) 'backgroundColor': fill,
    if (borderColor != null) 'borderWidth': tidy2(borderWidth),
    if (borderColor != null) 'borderColor': borderColor,
    if (radius != null) 'borderRadius': radius,
  };
}

/// One call that drew a shape, as a path of a drawing.
class DrawOp {
  DrawOp({
    required this.d,
    required this.bounds,
    this.fill,
    this.evenOdd = false,
    this.stroke,
    this.strokeWidth = 0,
    this.lineCap,
    this.lineJoin,
    this.miterLimit,
    this.clips = const <ClipShape>[],
    this.plain,
  });

  /// Path data in the space of the render object that drew it.
  final String d;
  final ui.Rect bounds;
  final String? fill;
  final bool evenOdd;
  final String? stroke;
  final double strokeWidth;
  final String? lineCap;
  final String? lineJoin;
  final double? miterLimit;

  /// The cuts in force when it was drawn, outermost first.
  final List<ClipShape> clips;

  /// Set for a rectangle, a rounded rectangle or a circle that was drawn upright, filled or
  /// outlined: a drawing of that alone is recorded as a box (feature spec 011, rule 51).
  final PlainBox? plain;

  /// The bounds with the outline's width around them.
  ui.Rect get inked =>
      stroke == null ? bounds : bounds.inflate(strokeWidth / 2);

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'type': 'path',
      'd': d,
      if (fill != null) 'fill': fill,
      if (fill != null && evenOdd) 'fillRule': 'evenodd',
      if (stroke != null) 'stroke': stroke,
      if (stroke != null && strokeWidth != 1) 'strokeWidth': tidy2(strokeWidth),
      if (stroke != null && lineCap != null) 'lineCap': lineCap,
      if (stroke != null && lineJoin != null) 'lineJoin': lineJoin,
      if (stroke != null && miterLimit != null && miterLimit != 4)
        'miterLimit': tidy2(miterLimit!),
    };
  }
}

/// What a set of [DrawOp]s becomes: a drawing and the box it fills.
class Drawing {
  Drawing(this.box, this.vector);

  /// Where the drawing is, in the space of the render object that drew it. It can reach
  /// outside the render object's box.
  final ui.Rect box;
  final Map<String, Object?> vector;
}

/// The most characters of path data one drawing may hold (specs/format/wireframes.md, Drawings,
/// rule 7).
const int maxPathData = 10000;

/// Makes one drawing of [ops], which are in the space of a box of [size]. The drawing's own
/// space is the box, made larger where a shape reaches outside it. [inverseGlobal] takes the
/// root's space to the box's, for writing cuts. Null when the path data is too long.
Drawing? buildDrawing(List<DrawOp> ops, ui.Size size, Affine inverseGlobal) {
  ui.Rect box = ui.Offset.zero & size;
  for (final DrawOp op in ops) {
    final ui.Rect inked = op.inked;
    if (inked.isFinite && !inked.isEmpty) {
      box = box.expandToInclude(inked);
    } else if (inked.isFinite) {
      // A line has no area, but it is there.
      box = box.expandToInclude(inked.inflate(0.5));
    }
  }
  // A drawing that reaches far outside its box is cut: a shape drawn over the whole screen
  // from a small widget would make an image of the screen's size.
  final ui.Rect most = (ui.Offset.zero & size).inflate(
    math.max(256, size.longestSide * 2),
  );
  box = box.intersect(most);
  final bool moved = box.left != 0 || box.top != 0;

  int length = 0;
  final List<Object?> children = <Object?>[];
  List<ClipShape> current = const <ClipShape>[];
  List<Object?> target = children;
  for (final DrawOp op in ops) {
    if (!identical(op.clips, current)) {
      current = op.clips;
      target = children;
      for (final ClipShape clip in current) {
        final PathWriter writer = PathWriter(inverseGlobal.after(clip.matrix));
        if (!clip.write(writer) || writer.isEmpty) {
          continue;
        }
        final String data = writer.data;
        length += data.length;
        final List<Object?> inside = <Object?>[];
        target.add(<String, Object?>{
          'type': 'group',
          'clip': data,
          if (clip.evenOdd) 'clipRule': 'evenodd',
          'children': inside,
        });
        target = inside;
      }
    }
    length += op.d.length;
    if (length > maxPathData) {
      return null;
    }
    target.add(op.toMap());
  }
  _dropEmptyGroups(children);
  if (children.isEmpty) {
    return null;
  }
  return Drawing(box, <String, Object?>{
    'width': tidy2(box.width),
    'height': tidy2(box.height),
    'children': moved
        ? <Object?>[
            <String, Object?>{
              'type': 'group',
              'transform': <num>[1, 0, 0, 1, tidy2(-box.left), tidy2(-box.top)],
              'children': children,
            },
          ]
        : children,
  });
}

void _dropEmptyGroups(List<Object?> nodes) {
  nodes.removeWhere((Object? node) {
    if (node is Map<String, Object?> && node['type'] == 'group') {
      final Object? inside = node['children'];
      if (inside is List<Object?>) {
        _dropEmptyGroups(inside);
        return inside.isEmpty;
      }
    }
    return false;
  });
}
