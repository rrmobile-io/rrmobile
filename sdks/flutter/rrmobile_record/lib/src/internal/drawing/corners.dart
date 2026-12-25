import 'dart:math' as math;
import 'dart:ui' as ui;

import 'affine.dart';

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
