import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'affine.dart';
import 'colors.dart';

/// A linear or radial gradient as the format writes it. Null for any other gradient.
Map<String, Object?>? gradientValue(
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
Map<String, Object?>? _tiled(
  LinearGradient gradient,
  List<ui.Color> colors,
  List<double>? given,
  ui.Size size,
  ui.TextDirection? direction,
) {
  final bool mirror = gradient.tileMode == ui.TileMode.mirror;
  if ((gradient.tileMode != ui.TileMode.repeated && !mirror) || size.isEmpty) {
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
