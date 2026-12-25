import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'affine.dart';
import 'blur.dart';
import 'colors.dart';
import 'corners.dart';
import 'drawing.dart';
import 'gradients.dart';
import 'path_writer.dart';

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
      final Map<String, Object?>? recorded = gradientValue(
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
