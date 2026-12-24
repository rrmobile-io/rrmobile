import 'dart:typed_data';

/// A command of an outline.
enum PathVerb {
  /// Starts a contour at one point.
  move,

  /// A straight line to one point.
  line,

  /// A quadratic curve: one control point, then the end point.
  quadratic,

  /// A cubic curve: two control points, then the end point.
  cubic,

  /// Closes the contour, back to its first point.
  close,
}

const int _move = 0;
const int _line = 1;
const int _quadratic = 2;
const int _cubic = 3;
const int _close = 4;

/// The number of points each verb carries, by its index.
const List<int> _pointsOf = [1, 1, 2, 3, 0];

/// An outline in font units, y up, as a list of contours of moves, lines, quadratic and cubic curves.
///
/// Every contour starts with a move and ends with a close.
class GlyphOutline {
  GlyphOutline._(this._verbs, this._coordinates) {
    if (_coordinates.isEmpty) {
      _xMin = _yMin = _xMax = _yMax = 0;
      return;
    }
    var xMin = double.infinity, yMin = double.infinity;
    var xMax = double.negativeInfinity, yMax = double.negativeInfinity;
    for (var i = 0; i < _coordinates.length; i += 2) {
      final x = _coordinates[i], y = _coordinates[i + 1];
      if (x < xMin) xMin = x;
      if (x > xMax) xMax = x;
      if (y < yMin) yMin = y;
      if (y > yMax) yMax = y;
    }
    _xMin = xMin;
    _yMin = yMin;
    _xMax = xMax;
    _yMax = yMax;
  }

  /// An outline with no contours, as a space has.
  factory GlyphOutline.empty() => GlyphOutline._(Uint8List(0), Float64List(0));

  /// Concatenates [parts], each moved by its affine transform: x' = a·x + c·y + e, y' = b·x + d·y + f.
  factory GlyphOutline.combine(List<(GlyphOutline, Float64List)> parts) {
    var verbCount = 0, coordinateCount = 0;
    for (final (outline, _) in parts) {
      verbCount += outline._verbs.length;
      coordinateCount += outline._coordinates.length;
    }
    final verbs = Uint8List(verbCount);
    final coordinates = Float64List(coordinateCount);
    var v = 0, c = 0;
    for (final (outline, m) in parts) {
      verbs.setAll(v, outline._verbs);
      v += outline._verbs.length;
      final source = outline._coordinates;
      for (var i = 0; i < source.length; i += 2) {
        final x = source[i], y = source[i + 1];
        coordinates[c++] = m[0] * x + m[2] * y + m[4];
        coordinates[c++] = m[1] * x + m[3] * y + m[5];
      }
    }
    return GlyphOutline._(verbs, coordinates);
  }

  final Uint8List _verbs;
  final Float64List _coordinates;
  late final double _xMin, _yMin, _xMax, _yMax;

  /// True when the outline has no contours.
  bool get isEmpty => _verbs.isEmpty;

  /// The commands of the outline, in order.
  List<PathVerb> get verbs => [
    for (final verb in _verbs) PathVerb.values[verb],
  ];

  /// The points of the commands, as x, y pairs in font units, in the order of [verbs].
  List<double> get coordinates => _coordinates.asUnmodifiableView();

  /// The number of contours.
  int get contourCount => _verbs.where((verb) => verb == _move).length;

  /// The number of commands of each kind.
  int countOf(PathVerb verb) => _verbs.where((v) => v == verb.index).length;

  /// The number of commands.
  int get verbCount => _verbs.length;

  /// Bounds in font units of the outline's points, control points included. All zero when the outline is empty.
  ({double xMin, double yMin, double xMax, double yMax}) get bounds =>
      (xMin: _xMin, yMin: _yMin, xMax: _xMax, yMax: _yMax);

  /// SVG path data for the outline.
  ///
  /// Every point is written as x' = x · [scale] + [dx], y' = [dy] − y · [scale]: y is flipped, so [dy] is the baseline's
  /// y in the target space. Numbers have at most two decimal places and no trailing zeros, the commands are M, L, Q, C
  /// and Z, and the coordinates absolute.
  String toPathData({required double scale, double dx = 0, double dy = 0}) {
    final out = StringBuffer();
    var c = 0;
    for (final verb in _verbs) {
      out.write(const ['M', 'L', 'Q', 'C', 'Z'][verb]);
      for (var p = 0; p < _pointsOf[verb]; p++) {
        if (p > 0) out.write(' ');
        out
          ..write(_number(_coordinates[c] * scale + dx))
          ..write(' ')
          ..write(_number(dy - _coordinates[c + 1] * scale));
        c += 2;
      }
    }
    return out.toString();
  }

  static String _number(double value) {
    if (!value.isFinite) return '0';
    final clamped = value.clamp(-1e12, 1e12);
    final hundredths = (clamped * 100).round();
    if (hundredths == 0) return '0';
    final magnitude = hundredths.abs();
    final whole = magnitude ~/ 100;
    final fraction = magnitude % 100;
    final sign = hundredths < 0 ? '-' : '';
    if (fraction == 0) return '$sign$whole';
    if (fraction % 10 == 0) return '$sign$whole.${fraction ~/ 10}';
    return '$sign$whole.${fraction.toString().padLeft(2, '0')}';
  }
}

/// Builds a [GlyphOutline] contour by contour.
class OutlineBuilder {
  final List<int> _verbs = [];
  final List<double> _coordinates = [];
  bool _open = false;
  bool _hasSegments = false;
  double _startX = 0, _startY = 0;

  /// The number of commands so far, to limit what hostile data can make.
  int get size => _verbs.length;

  /// True while a contour is open.
  bool get isOpen => _open;

  /// Starts a contour. An open contour with segments is closed first; one with only a move is dropped.
  void moveTo(double x, double y) {
    if (_open) {
      if (_hasSegments) {
        close();
      } else {
        _verbs.removeLast();
        _coordinates.length -= 2;
      }
    }
    _verbs.add(_move);
    _coordinates
      ..add(x)
      ..add(y);
    _open = true;
    _hasSegments = false;
    _startX = x;
    _startY = y;
  }

  void _segment(int verb) {
    if (!_open) throw const FormatException('A segment before a move');
    _verbs.add(verb);
    _hasSegments = true;
  }

  /// A line to (x, y).
  void lineTo(double x, double y) {
    _segment(_line);
    _coordinates
      ..add(x)
      ..add(y);
  }

  /// A quadratic curve through the control point (cx, cy) to (x, y).
  void quadraticTo(double cx, double cy, double x, double y) {
    _segment(_quadratic);
    _coordinates.addAll([cx, cy, x, y]);
  }

  /// A cubic curve through the control points (c1x, c1y) and (c2x, c2y) to (x, y).
  void cubicTo(
    double c1x,
    double c1y,
    double c2x,
    double c2y,
    double x,
    double y,
  ) {
    _segment(_cubic);
    _coordinates.addAll([c1x, c1y, c2x, c2y, x, y]);
  }

  /// Closes the open contour. A last line back to the first point is dropped, since the close draws it.
  void close() {
    if (!_open) return;
    if (_verbs.last == _line &&
        _coordinates[_coordinates.length - 2] == _startX &&
        _coordinates[_coordinates.length - 1] == _startY) {
      _verbs.removeLast();
      _coordinates.length -= 2;
    }
    _verbs.add(_close);
    _open = false;
  }

  /// The outline, with the open contour closed.
  GlyphOutline build() {
    close();
    return GlyphOutline._(
      Uint8List.fromList(_verbs),
      Float64List.fromList(_coordinates),
    );
  }
}
