import 'dart:math' as math;
import 'dart:ui' as ui;

import 'affine.dart';

/// Builds SVG path data from points in one space, written in another: every point goes through
/// [to] first. It also keeps the bounds of what it wrote.
class PathWriter {
  PathWriter(this.to);

  final Affine to;
  final StringBuffer _data = StringBuffer();
  double left = double.infinity;
  double top = double.infinity;
  double right = double.negativeInfinity;
  double bottom = double.negativeInfinity;

  /// How many points were written.
  int points = 0;

  bool get isEmpty => _data.isEmpty;

  String get data => _data.toString();

  ui.Rect get bounds =>
      isEmpty ? ui.Rect.zero : ui.Rect.fromLTRB(left, top, right, bottom);

  static String _number(double value) {
    final double rounded = round2(value);
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toString();
  }

  void _point(double x, double y) {
    final double px = to.x(x, y);
    final double py = to.y(x, y);
    if (px < left) left = px;
    if (px > right) right = px;
    if (py < top) top = py;
    if (py > bottom) bottom = py;
    _data
      ..write(_number(px))
      ..write(' ')
      ..write(_number(py));
    points++;
  }

  void moveTo(double x, double y) {
    _data.write('M');
    _point(x, y);
  }

  void lineTo(double x, double y) {
    _data.write('L');
    _point(x, y);
  }

  void cubicTo(double x1, double y1, double x2, double y2, double x, double y) {
    _data.write('C');
    _point(x1, y1);
    _data.write(' ');
    _point(x2, y2);
    _data.write(' ');
    _point(x, y);
  }

  void close() => _data.write('Z');

  void rect(ui.Rect r) {
    moveTo(r.left, r.top);
    lineTo(r.right, r.top);
    lineTo(r.right, r.bottom);
    lineTo(r.left, r.bottom);
    close();
  }

  /// How far the control points of a quarter circle sit from its ends, as a part of the radius.
  static const double _kappa = 0.5522847498307936;

  void oval(ui.Rect r) {
    final double cx = r.center.dx;
    final double cy = r.center.dy;
    final double rx = r.width / 2;
    final double ry = r.height / 2;
    final double ox = rx * _kappa;
    final double oy = ry * _kappa;
    moveTo(cx + rx, cy);
    cubicTo(cx + rx, cy + oy, cx + ox, cy + ry, cx, cy + ry);
    cubicTo(cx - ox, cy + ry, cx - rx, cy + oy, cx - rx, cy);
    cubicTo(cx - rx, cy - oy, cx - ox, cy - ry, cx, cy - ry);
    cubicTo(cx + ox, cy - ry, cx + rx, cy - oy, cx + rx, cy);
    close();
  }

  void rrect(ui.RRect r) {
    if (r.isRect) {
      rect(r.outerRect);
      return;
    }
    // Radii that do not fit their side are made smaller together, as Flutter draws them.
    final ui.RRect s = r.scaleRadii();
    moveTo(s.left + s.tlRadiusX, s.top);
    lineTo(s.right - s.trRadiusX, s.top);
    if (s.trRadiusX > 0 || s.trRadiusY > 0) {
      cubicTo(
        s.right - s.trRadiusX * (1 - _kappa),
        s.top,
        s.right,
        s.top + s.trRadiusY * (1 - _kappa),
        s.right,
        s.top + s.trRadiusY,
      );
    }
    lineTo(s.right, s.bottom - s.brRadiusY);
    if (s.brRadiusX > 0 || s.brRadiusY > 0) {
      cubicTo(
        s.right,
        s.bottom - s.brRadiusY * (1 - _kappa),
        s.right - s.brRadiusX * (1 - _kappa),
        s.bottom,
        s.right - s.brRadiusX,
        s.bottom,
      );
    }
    lineTo(s.left + s.blRadiusX, s.bottom);
    if (s.blRadiusX > 0 || s.blRadiusY > 0) {
      cubicTo(
        s.left + s.blRadiusX * (1 - _kappa),
        s.bottom,
        s.left,
        s.bottom - s.blRadiusY * (1 - _kappa),
        s.left,
        s.bottom - s.blRadiusY,
      );
    }
    lineTo(s.left, s.top + s.tlRadiusY);
    if (s.tlRadiusX > 0 || s.tlRadiusY > 0) {
      cubicTo(
        s.left,
        s.top + s.tlRadiusY * (1 - _kappa),
        s.left + s.tlRadiusX * (1 - _kappa),
        s.top,
        s.left + s.tlRadiusX,
        s.top,
      );
    }
    close();
  }

  /// A part of an oval's edge, from [start] over [sweep] radians, clockwise for a sweep above 0.
  /// With [fromCenter] the two ends are joined to the middle, as a slice of a pie is.
  void arc(ui.Rect r, double start, double sweep, {required bool fromCenter}) {
    if (sweep.abs() >= 2 * math.pi - 1e-6 && !fromCenter) {
      oval(r);
      return;
    }
    final double cx = r.center.dx;
    final double cy = r.center.dy;
    final double rx = r.width / 2;
    final double ry = r.height / 2;
    final int pieces = math.max(1, (sweep.abs() / (math.pi / 2)).ceil());
    final double step = sweep / pieces;
    final double k = 4 / 3 * math.tan(step / 4);
    double angle = start;
    final double x0 = cx + rx * math.cos(angle);
    final double y0 = cy + ry * math.sin(angle);
    if (fromCenter) {
      moveTo(cx, cy);
      lineTo(x0, y0);
    } else {
      moveTo(x0, y0);
    }
    for (int i = 0; i < pieces; i++) {
      final double next = angle + step;
      final double cos0 = math.cos(angle);
      final double sin0 = math.sin(angle);
      final double cos1 = math.cos(next);
      final double sin1 = math.sin(next);
      cubicTo(
        cx + rx * (cos0 - k * sin0),
        cy + ry * (sin0 + k * cos0),
        cx + rx * (cos1 + k * sin1),
        cy + ry * (sin1 - k * cos1),
        cx + rx * cos1,
        cy + ry * sin1,
      );
      angle = next;
    }
    if (fromCenter) {
      close();
    }
  }

  /// The most points one path may take. A path that needs more is left out (feature spec 011,
  /// rule 50).
  static const int maxPathPoints = 2000;

  /// Follows the contours of [path] and writes points along them: a straight part as its two
  /// ends, a curve as points no further than a quarter of a point from it. Flutter does not
  /// give a path's segments, so its outline is all there is to read. False when the path needs
  /// more than [maxPathPoints] points; what was written is then not to be used.
  bool path(ui.Path path) {
    // How far a recorded line may be from the curve, in the path's own units, so that it is a
    // quarter of a point after the transform.
    final double grow = math.max(to.scale, 1e-3);
    final double tolerance = 0.25 / grow;
    final double smallest = 0.02 / grow;
    int budget = maxPathPoints;
    for (final ui.PathMetric metric in path.computeMetrics()) {
      final double length = metric.length;
      if (!(length > 0) || !length.isFinite) {
        continue;
      }
      final ui.Tangent? first = metric.getTangentForOffset(0);
      if (first == null) {
        continue;
      }
      moveTo(first.position.dx, first.position.dy);
      budget--;
      // A first cut into pieces, so that a small bend in a long line is not stepped over.
      final int pieces = (length * grow / 6).ceil().clamp(1, 96);
      ui.Tangent from = first;
      double fromAt = 0;
      for (int i = 1; i <= pieces; i++) {
        final double toAt = i == pieces ? length : length * i / pieces;
        final ui.Tangent? end = metric.getTangentForOffset(toAt);
        if (end == null) {
          continue;
        }
        budget = _follow(
          metric,
          fromAt,
          from,
          toAt,
          end,
          tolerance,
          smallest,
          budget,
          0,
        );
        if (budget < 0) {
          return false;
        }
        from = end;
        fromAt = toAt;
      }
      if (metric.isClosed) {
        close();
      }
    }
    return true;
  }

  /// Writes the part of a contour between two places as lines, cutting it in two wherever it
  /// bends more than a line can show. Returns the points still allowed, below 0 when too many.
  int _follow(
    ui.PathMetric metric,
    double fromAt,
    ui.Tangent from,
    double toAt,
    ui.Tangent end,
    double tolerance,
    double smallest,
    int budget,
    int depth,
  ) {
    if (budget <= 0) {
      return -1;
    }
    final double span = toAt - fromAt;
    bool flat = span <= smallest || depth >= 14;
    if (!flat) {
      // The two ends point the same way, and the middle lies on the line between them.
      final double turn =
          from.vector.dx * end.vector.dx + from.vector.dy * end.vector.dy;
      if (turn > 0.985) {
        final ui.Tangent? middle = metric.getTangentForOffset(
          fromAt + span / 2,
        );
        if (middle != null) {
          final double dx = end.position.dx - from.position.dx;
          final double dy = end.position.dy - from.position.dy;
          final double chord = math.sqrt(dx * dx + dy * dy);
          final double away = chord < 1e-9
              ? (middle.position - from.position).distance
              : ((middle.position.dx - from.position.dx) * dy -
                            (middle.position.dy - from.position.dy) * dx)
                        .abs() /
                    chord;
          final double along =
              middle.vector.dx * from.vector.dx +
              middle.vector.dy * from.vector.dy;
          flat = away <= tolerance && along > 0.985;
        }
      }
    }
    if (flat) {
      lineTo(end.position.dx, end.position.dy);
      return budget - 1;
    }
    final double middleAt = fromAt + span / 2;
    final ui.Tangent? middle = metric.getTangentForOffset(middleAt);
    if (middle == null) {
      lineTo(end.position.dx, end.position.dy);
      return budget - 1;
    }
    final int left = _follow(
      metric,
      fromAt,
      from,
      middleAt,
      middle,
      tolerance,
      smallest,
      budget,
      depth + 1,
    );
    if (left < 0) {
      return -1;
    }
    return _follow(
      metric,
      middleAt,
      middle,
      toAt,
      end,
      tolerance,
      smallest,
      left,
      depth + 1,
    );
  }
}
