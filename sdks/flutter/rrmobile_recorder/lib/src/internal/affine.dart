import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect;

/// A move, turn, scale and slant in the plane: a point `(x, y)` goes to
/// `(a·x + c·y + e, b·x + d·y + f)`. This is the transform of a drawing's group in the
/// wireframe format, and all the recorder needs of Flutter's 4 by 4 matrices.
class Affine {
  const Affine(this.a, this.b, this.c, this.d, this.e, this.f);

  /// The first two rows and columns, and the move, of a 4 by 4 matrix in column order, as
  /// `Matrix4.storage` and `Canvas.transform` give it. What turns a view in depth is dropped.
  factory Affine.fromMatrix4(Float64List m) =>
      Affine(m[0], m[1], m[4], m[5], m[12], m[13]);

  static const Affine identity = Affine(1, 0, 0, 1, 0, 0);

  final double a;
  final double b;
  final double c;
  final double d;
  final double e;
  final double f;

  /// This transform applied after [first].
  Affine after(Affine first) => Affine(
    a * first.a + c * first.b,
    b * first.a + d * first.b,
    a * first.c + c * first.d,
    b * first.c + d * first.d,
    a * first.e + c * first.f + e,
    b * first.e + d * first.f + f,
  );

  /// This transform with a move by [dx] and [dy] applied first.
  Affine translated(double dx, double dy) {
    if (dx == 0 && dy == 0) {
      return this;
    }
    return Affine(a, b, c, d, a * dx + c * dy + e, b * dx + d * dy + f);
  }

  Affine scaled(double sx, double sy) =>
      Affine(a * sx, b * sx, c * sy, d * sy, e, f);

  Affine rotated(double radians) => after(
    Affine(
      math.cos(radians),
      math.sin(radians),
      -math.sin(radians),
      math.cos(radians),
      0,
      0,
    ),
  );

  double get determinant => a * d - b * c;

  /// The transform that undoes this one, or null when it flattens the plane to a line.
  Affine? get inverse {
    final double det = determinant;
    if (det.abs() < 1e-12 || !det.isFinite) {
      return null;
    }
    final double ia = d / det;
    final double ib = -b / det;
    final double ic = -c / det;
    final double id = a / det;
    return Affine(ia, ib, ic, id, -(ia * e + ic * f), -(ib * e + id * f));
  }

  double x(double px, double py) => a * px + c * py + e;

  double y(double px, double py) => b * px + d * py + f;

  Offset point(Offset p) => Offset(x(p.dx, p.dy), y(p.dx, p.dy));

  /// True when the transform only moves.
  bool get isTranslation =>
      (a - 1).abs() < 1e-6 &&
      (d - 1).abs() < 1e-6 &&
      b.abs() < 1e-6 &&
      c.abs() < 1e-6;

  /// How much a length grows, as the square root of how much an area does.
  double get scale => math.sqrt(determinant.abs());

  /// The smallest upright rectangle that holds [rect] after the transform.
  Rect bounds(Rect rect) {
    if (isTranslation) {
      return rect.shift(Offset(e, f));
    }
    final double x1 = x(rect.left, rect.top);
    final double y1 = y(rect.left, rect.top);
    final double x2 = x(rect.right, rect.top);
    final double y2 = y(rect.right, rect.top);
    final double x3 = x(rect.right, rect.bottom);
    final double y3 = y(rect.right, rect.bottom);
    final double x4 = x(rect.left, rect.bottom);
    final double y4 = y(rect.left, rect.bottom);
    return Rect.fromLTRB(
      math.min(math.min(x1, x2), math.min(x3, x4)),
      math.min(math.min(y1, y2), math.min(y3, y4)),
      math.max(math.max(x1, x2), math.max(x3, x4)),
      math.max(math.max(y1, y2), math.max(y3, y4)),
    );
  }
}

/// Rounds to one decimal place, as positions and sizes are recorded.
double round1(double value) => (value * 10).roundToDouble() / 10;

/// Rounds to two decimal places, as the numbers of a drawing are recorded.
double round2(double value) => (value * 100).roundToDouble() / 100;

/// A number of a wireframe: a whole number is written without a decimal point.
num tidy(double value) {
  if (!value.isFinite) {
    return 0;
  }
  final double rounded = round1(value);
  return rounded == rounded.truncateToDouble() ? rounded.toInt() : rounded;
}

/// A number of a drawing or a style, with two decimal places at most.
num tidy2(double value) {
  if (!value.isFinite) {
    return 0;
  }
  final double rounded = round2(value);
  return rounded == rounded.truncateToDouble() ? rounded.toInt() : rounded;
}
