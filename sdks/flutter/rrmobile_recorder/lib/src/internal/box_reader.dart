import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'affine.dart';
import 'drawing.dart';
import 'text_reader.dart' show shadowBlur;

/// The corner radii of a box as the wireframe format writes them: one number when they are all
/// alike, four otherwise, and null when the corners are square.
Object? radiusValue(
  double topLeft,
  double topRight,
  double bottomRight,
  double bottomLeft,
) {
  if (topLeft <= 0 && topRight <= 0 && bottomRight <= 0 && bottomLeft <= 0) {
    return null;
  }
  if (topLeft == topRight && topLeft == bottomRight && topLeft == bottomLeft) {
    return tidy(topLeft);
  }
  return <num>[
    tidy(topLeft),
    tidy(topRight),
    tidy(bottomRight),
    tidy(bottomLeft),
  ];
}

/// The radii of a rounded rectangle. A corner that is rounded more one way than the other is
/// recorded by the smaller of its two radii.
Object? radiusOfRRect(ui.RRect r) => radiusValue(
  math.min(r.tlRadiusX, r.tlRadiusY),
  math.min(r.trRadiusX, r.trRadiusY),
  math.min(r.brRadiusX, r.brRadiusY),
  math.min(r.blRadiusX, r.blRadiusY),
);

/// The corner radii of the rounded rectangle closest to [path], whose bounds are [bounds]. A
/// path does not say what shape it is, so each corner is felt out: how far along its diagonal
/// the path begins.
Object? radiusOfPath(ui.Path path, ui.Rect bounds) {
  final double most = bounds.shortestSide / 2;
  if (!(most > 0.5)) {
    return null;
  }
  double corner(double x, double y, double dx, double dy) {
    // A corner of radius r begins r·(1 − 1/√2) along the diagonal.
    const double part = 0.2928932188134524;
    final double reach = most * part;
    if (path.contains(ui.Offset(x + dx * 0.35, y + dy * 0.35))) {
      return 0;
    }
    if (!path.contains(
      ui.Offset(x + dx * (reach + 0.35), y + dy * (reach + 0.35)),
    )) {
      return most;
    }
    double low = 0;
    double high = reach;
    for (int i = 0; i < 6; i++) {
      final double middle = (low + high) / 2;
      if (path.contains(ui.Offset(x + dx * middle, y + dy * middle))) {
        high = middle;
      } else {
        low = middle;
      }
    }
    return math.min(most, round1(high / part));
  }

  try {
    return radiusValue(
      corner(bounds.left, bounds.top, 1, 1),
      corner(bounds.right, bounds.top, -1, 1),
      corner(bounds.right, bounds.bottom, -1, -1),
      corner(bounds.left, bounds.bottom, 1, -1),
    );
  } catch (_) {
    return null;
  }
}

/// How strongly a blur filter blurs, as the wireframe format's `blur`: twice its sigma. Null for
/// a filter that is no blur. Flutter keeps the numbers of a filter to itself, so they are asked
/// for by name, and read from the filter's description where that fails.
double? blurOf(ui.ImageFilter? filter) {
  if (filter == null) {
    return null;
  }
  try {
    final dynamic blur = filter;
    // ignore: avoid_dynamic_calls
    final Object? x = blur.sigmaX;
    // ignore: avoid_dynamic_calls
    final Object? y = blur.sigmaY;
    if (x is num && y is num) {
      final double sigma = (x + y) / 2;
      return sigma > 0 ? sigma * 2 : null;
    }
  } catch (_) {
    // Not a blur, or one that names its numbers otherwise.
  }
  final RegExpMatch? match = RegExp(
    r'blur\(\s*([0-9.]+)\s*,\s*([0-9.]+)',
  ).firstMatch(filter.toString());
  if (match != null) {
    final double? x = double.tryParse(match.group(1)!);
    final double? y = double.tryParse(match.group(2)!);
    if (x != null && y != null && x + y > 0) {
      return x + y;
    }
  }
  return null;
}

/// How a box with a decoration looks.
class BoxLook {
  final Map<String, Object?> style = <String, Object?>{};

  /// The sides of a border whose sides differ, drawn over the box (feature spec 011, rule 21).
  List<DrawOp>? sides;

  /// The picture of the decoration (feature spec 011, rule 23).
  DecorationImage? image;
}

/// Reads decorations and shapes into wireframe styles (feature spec 011, rules 20 to 24).
abstract final class BoxReader {
  /// The look of [decoration] on a box of [size]. Null for a decoration that is not one of
  /// Flutter's two, which is recorded by what it draws.
  static BoxLook? decoration(
    Decoration decoration,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    final BoxLook look = BoxLook();
    if (decoration is BoxDecoration) {
      _fill(look, decoration.color, decoration.gradient, size, direction);
      _shadow(look, decoration.boxShadow);
      look.image = decoration.image;
      if (decoration.shape == BoxShape.circle) {
        look.style['borderRadius'] = tidy(size.shortestSide / 2);
      } else {
        final BorderRadius? radius = decoration.borderRadius?.resolve(
          direction,
        );
        if (radius != null) {
          final Object? value = _radius(radius, size);
          if (value != null) {
            look.style['borderRadius'] = value;
          }
        }
      }
      final BoxBorder? border = decoration.border;
      if (border != null) {
        _border(look, border, size, direction);
      }
      return look;
    }
    if (decoration is ShapeDecoration) {
      final ShapeBorder shape = decoration.shape;
      final _Shape? known = _shape(shape, size, direction);
      if (known == null) {
        return null;
      }
      _fill(look, decoration.color, decoration.gradient, size, direction);
      _shadow(look, decoration.shadows);
      look.image = decoration.image;
      known.into(look.style);
      return look;
    }
    return null;
  }

  /// The style of a box cut to [shape], when the shape is one the format can say: its radii
  /// and its border. Null for any other shape.
  static Map<String, Object?>? shapeStyle(
    ShapeBorder shape,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    final _Shape? known = _shape(shape, size, direction);
    if (known == null) {
      return null;
    }
    final Map<String, Object?> style = <String, Object?>{};
    known.into(style);
    return style;
  }

  static void _fill(
    BoxLook look,
    ui.Color? color,
    Gradient? gradient,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    if (color != null && !isClear(color)) {
      look.style['backgroundColor'] = colorText(color);
    }
    if (gradient != null) {
      final Map<String, Object?>? recorded = BoxReader.gradient(
        gradient,
        size,
        direction,
      );
      if (recorded != null) {
        look.style['backgroundGradient'] = recorded;
      } else if (gradient.colors.isNotEmpty) {
        // Any other gradient is recorded by its first color.
        look.style['backgroundColor'] = colorText(gradient.colors.first);
      }
    }
  }

  /// A linear or radial gradient as the format writes it. Null for any other gradient.
  static Map<String, Object?>? gradient(
    Gradient gradient,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    final List<ui.Color> colors = gradient.colors;
    if (colors.length < 2) {
      return null;
    }
    final List<double>? given = gradient.stops;
    final List<Object?> stops = <Object?>[
      for (int i = 0; i < colors.length; i++)
        <String, Object?>{
          'offset': tidy2(
            given != null && i < given.length
                ? given[i].clamp(0, 1).toDouble()
                : i / (colors.length - 1),
          ),
          'color': colorText(colors[i]),
        },
    ];
    List<num> point(AlignmentGeometry alignment) {
      final Alignment resolved = alignment.resolve(direction);
      return <num>[tidy2((resolved.x + 1) / 2), tidy2((resolved.y + 1) / 2)];
    }

    if (gradient is LinearGradient) {
      final Map<String, Object?>? tiled = _tiled(
        gradient,
        colors,
        given,
        size,
        direction,
      );
      if (tiled != null) {
        return tiled;
      }
      return <String, Object?>{
        'type': 'linear',
        'stops': stops,
        'from': point(gradient.begin),
        'to': point(gradient.end),
      };
    }
    if (gradient is RadialGradient) {
      return <String, Object?>{
        'type': 'radial',
        'stops': stops,
        'center': point(gradient.center),
        // Flutter has the radius as a part of the box's shorter side.
        'radius': tidy(gradient.radius * size.shortestSide),
      };
    }
    return null;
  }

  /// A linear gradient that repeats or mirrors beyond its two ends, written as one gradient
  /// over the whole box with its stops repeated. Null when it does not repeat, when the box
  /// is inside its two ends, or when it would repeat more than 40 times.
  static Map<String, Object?>? _tiled(
    LinearGradient gradient,
    List<ui.Color> colors,
    List<double>? given,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    final bool mirror = gradient.tileMode == ui.TileMode.mirror;
    if ((gradient.tileMode != ui.TileMode.repeated && !mirror) ||
        size.isEmpty) {
      return null;
    }
    final ui.Rect box = ui.Offset.zero & size;
    final ui.Offset from = gradient.begin.resolve(direction).withinRect(box);
    final ui.Offset to = gradient.end.resolve(direction).withinRect(box);
    final ui.Offset along = to - from;
    final double length = along.distanceSquared;
    if (length < 1e-6) {
      return null;
    }
    // How far each corner of the box is along the gradient, in lengths of the gradient.
    double least = double.infinity;
    double most = double.negativeInfinity;
    for (final ui.Offset corner in <ui.Offset>[
      box.topLeft,
      box.topRight,
      box.bottomLeft,
      box.bottomRight,
    ]) {
      final ui.Offset to = corner - from;
      final double t = (to.dx * along.dx + to.dy * along.dy) / length;
      least = t < least ? t : least;
      most = t > most ? t : most;
    }
    final int first = least.floor();
    final int last = most.ceil();
    final int times = last - first;
    if (times <= 1 && first == 0) {
      return null;
    }
    if (times < 1 || times > 40) {
      return null;
    }
    final List<Object?> stops = <Object?>[];
    for (int k = first; k < last; k++) {
      final bool back = mirror && k.isOdd;
      for (int n = 0; n < colors.length; n++) {
        final int i = back ? colors.length - 1 - n : n;
        final double own = given != null && i < given.length
            ? given[i].clamp(0, 1).toDouble()
            : i / (colors.length - 1);
        final double offset = (k - first + (back ? 1 - own : own)) / times;
        stops.add(<String, Object?>{
          'offset': (offset * 10000).round() / 10000,
          'color': colorText(colors[i]),
        });
      }
    }
    List<num> place(ui.Offset point) => <num>[
      tidy2(point.dx / size.width),
      tidy2(point.dy / size.height),
    ];
    return <String, Object?>{
      'type': 'linear',
      'stops': stops,
      'from': place(from + along * first.toDouble()),
      'to': place(from + along * last.toDouble()),
    };
  }

  static void _shadow(BoxLook look, List<BoxShadow>? shadows) {
    if (shadows == null || shadows.isEmpty) {
      return;
    }
    final BoxShadow first = shadows.first;
    if (isClear(first.color) || first.blurStyle == ui.BlurStyle.inner) {
      return;
    }
    look.style['shadow'] = <String, Object?>{
      'color': colorText(first.color),
      if (first.offset.dx != 0) 'offsetX': tidy(first.offset.dx),
      if (first.offset.dy != 0) 'offsetY': tidy(first.offset.dy),
      'blur': tidy(shadowBlur(first.blurRadius)),
    };
  }

  static Object? _radius(BorderRadius radius, ui.Size size) {
    // Radii that do not fit their side are made smaller together, as Flutter draws them.
    final ui.RRect fitted = radius.toRRect(ui.Offset.zero & size).scaleRadii();
    return radiusOfRRect(fitted);
  }

  static void _side(Map<String, Object?> style, BorderSide side) {
    if (side.style == BorderStyle.none ||
        side.width <= 0 ||
        isClear(side.color)) {
      return;
    }
    style['borderWidth'] = tidy2(side.width);
    style['borderColor'] = colorText(side.color);
  }

  static void _border(
    BoxLook look,
    BoxBorder border,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    final BorderSide top = border.top;
    final BorderSide bottom = border.bottom;
    BorderSide left;
    BorderSide right;
    if (border is Border) {
      left = border.left;
      right = border.right;
    } else if (border is BorderDirectional) {
      final bool ltr = direction != ui.TextDirection.rtl;
      left = ltr ? border.start : border.end;
      right = ltr ? border.end : border.start;
    } else {
      return;
    }
    if (border.isUniform) {
      _side(look.style, top);
      return;
    }
    // Sides that differ are a drawing over the box.
    final List<DrawOp> sides = <DrawOp>[];
    void add(BorderSide side, ui.Rect rect) {
      if (side.style == BorderStyle.none ||
          side.width <= 0 ||
          isClear(side.color) ||
          rect.isEmpty) {
        return;
      }
      final PathWriter writer = PathWriter(Affine.identity)..rect(rect);
      sides.add(
        DrawOp(d: writer.data, bounds: rect, fill: colorText(side.color)),
      );
    }

    add(top, ui.Rect.fromLTWH(0, 0, size.width, top.width));
    add(
      bottom,
      ui.Rect.fromLTWH(0, size.height - bottom.width, size.width, bottom.width),
    );
    add(left, ui.Rect.fromLTWH(0, 0, left.width, size.height));
    add(
      right,
      ui.Rect.fromLTWH(size.width - right.width, 0, right.width, size.height),
    );
    if (sides.isNotEmpty) {
      look.sides = sides;
    }
  }

  /// The shapes that are a rounded rectangle, or close to one (feature spec 011, rule 22).
  static _Shape? _shape(
    ShapeBorder shape,
    ui.Size size,
    ui.TextDirection? direction,
  ) {
    final double half = size.shortestSide / 2;
    if (shape is RoundedRectangleBorder) {
      return _Shape(
        _radius(shape.borderRadius.resolve(direction), size),
        shape.side,
      );
    }
    if (shape is RoundedSuperellipseBorder) {
      return _Shape(
        _radius(shape.borderRadius.resolve(direction), size),
        shape.side,
      );
    }
    if (shape is ContinuousRectangleBorder) {
      // A continuous corner begins further out and turns less: it looks like a rounded one of
      // about half its radius.
      final BorderRadius radius = shape.borderRadius.resolve(direction);
      return _Shape(_radius(radius * 0.5, size), shape.side);
    }
    if (shape is StadiumBorder) {
      return _Shape(tidy(half), shape.side);
    }
    if (shape is CircleBorder) {
      return _Shape(tidy(half), shape.side);
    }
    if (shape is Border || shape is BorderDirectional) {
      final BoxBorder border = shape as BoxBorder;
      return border.isUniform ? _Shape(null, border.top) : null;
    }
    return null;
  }
}

class _Shape {
  _Shape(this.radius, this.side);

  final Object? radius;
  final BorderSide side;

  void into(Map<String, Object?> style) {
    if (radius != null) {
      style['borderRadius'] = radius;
    }
    BoxReader._side(style, side);
  }
}
