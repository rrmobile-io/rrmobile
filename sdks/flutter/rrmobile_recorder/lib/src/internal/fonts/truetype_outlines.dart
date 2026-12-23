import 'dart:typed_data';

import 'font_bytes.dart';
import 'glyph_outline.dart';

/// The most levels of composite glyphs inside composite glyphs.
const int _maxDepth = 8;

/// The most commands a composite glyph may make, so that hostile data cannot multiply its components without end.
const int _maxCompositeVerbs = 200000;

/// Reads TrueType outlines from the `glyf` and `loca` tables.
class TrueTypeOutlines {
  /// Reads `glyf` at [glyfOffset] ([glyfLength] bytes) through `loca` at [locaOffset] ([locaSize] bytes).
  TrueTypeOutlines(
    this._r, {
    required int glyfOffset,
    required int glyfLength,
    required int locaOffset,
    required int locaSize,
    required bool longOffsets,
    required this.glyphCount,
  }) : _glyf = glyfOffset,
       _glyfEnd = glyfOffset + glyfLength,
       _loca = locaOffset,
       _locaLength = locaSize,
       _long = longOffsets;

  final FontBytes _r;
  final int _glyf, _glyfEnd, _loca, _locaLength;
  final bool _long;

  /// The number of glyphs, from `maxp`.
  final int glyphCount;

  final Map<int, GlyphOutline?> _cache = {};

  /// The bytes of [glyph] in `glyf`, as a start and an end offset; equal when the glyph is empty.
  (int, int) _range(int glyph) {
    if (glyph < 0 || glyph >= glyphCount) {
      throw const FormatException('No such glyph');
    }
    final int start, end;
    if (_long) {
      if ((glyph + 2) * 4 > _locaLength) {
        throw const FormatException('loca too short');
      }
      start = _r.u32(_loca + glyph * 4);
      end = _r.u32(_loca + glyph * 4 + 4);
    } else {
      if ((glyph + 2) * 2 > _locaLength) {
        throw const FormatException('loca too short');
      }
      start = _r.u16(_loca + glyph * 2) * 2;
      end = _r.u16(_loca + glyph * 2 + 2) * 2;
    }
    if (end < start || _glyf + end > _glyfEnd) {
      throw const FormatException('Bad loca entry');
    }
    return (_glyf + start, _glyf + end);
  }

  /// The box in the glyph's header, or null when the glyph is empty.
  ({int xMin, int yMin, int xMax, int yMax})? boxOf(int glyph) {
    final (start, end) = _range(glyph);
    if (end - start < 10) return null;
    return (
      xMin: _r.i16(start + 2),
      yMin: _r.i16(start + 4),
      xMax: _r.i16(start + 6),
      yMax: _r.i16(start + 8),
    );
  }

  /// The outline of [glyph]. Throws a [FormatException] when it cannot be read.
  GlyphOutline outlineOf(int glyph) => _outline(glyph, 0);

  GlyphOutline _outline(int glyph, int depth) {
    if (depth > _maxDepth) {
      throw const FormatException('Composite glyphs nested too deep');
    }
    if (_cache.containsKey(glyph)) {
      final cached = _cache[glyph];
      if (cached == null) throw const FormatException('Glyph cannot be read');
      return cached;
    }
    try {
      final outline = _read(glyph, depth);
      _cache[glyph] = outline;
      return outline;
    } on FormatException {
      // A glyph that failed only by depth may read when reached at a shallower level, so only a top-level failure is
      // kept.
      if (depth == 0) _cache[glyph] = null;
      rethrow;
    }
  }

  GlyphOutline _read(int glyph, int depth) {
    final (start, end) = _range(glyph);
    if (start == end) return GlyphOutline.empty();
    if (end - start < 10) throw const FormatException('Glyph too short');
    final contours = _r.i16(start);
    if (contours >= 0) return _simple(start, end, contours);
    return _composite(start, end, depth);
  }

  GlyphOutline _simple(int start, int end, int contourCount) {
    final r = _r;
    if (contourCount == 0) return GlyphOutline.empty();
    var p = start + 10;
    final ends = Int32List(contourCount);
    var previous = -1;
    for (var i = 0; i < contourCount; i++) {
      final value = r.u16(p + i * 2);
      if (value <= previous) {
        throw const FormatException('Contour ends out of order');
      }
      ends[i] = previous = value;
    }
    final pointCount = previous + 1;
    p += contourCount * 2;
    final instructions = r.u16(p);
    p += 2 + instructions;
    if (p > end) throw const FormatException('Glyph too short');

    final flags = Uint8List(pointCount);
    for (var i = 0; i < pointCount;) {
      final flag = r.u8(p++);
      flags[i++] = flag;
      if (flag & 0x08 != 0) {
        final repeat = r.u8(p++);
        for (var k = 0; k < repeat && i < pointCount; k++) {
          flags[i++] = flag;
        }
      }
    }
    final xs = Int32List(pointCount);
    var x = 0;
    for (var i = 0; i < pointCount; i++) {
      final flag = flags[i];
      if (flag & 0x02 != 0) {
        final delta = r.u8(p++);
        x += flag & 0x10 != 0 ? delta : -delta;
      } else if (flag & 0x10 == 0) {
        x += r.i16(p);
        p += 2;
      }
      xs[i] = x;
    }
    final ys = Int32List(pointCount);
    var y = 0;
    for (var i = 0; i < pointCount; i++) {
      final flag = flags[i];
      if (flag & 0x04 != 0) {
        final delta = r.u8(p++);
        y += flag & 0x20 != 0 ? delta : -delta;
      } else if (flag & 0x20 == 0) {
        y += r.i16(p);
        p += 2;
      }
      ys[i] = y;
    }
    if (p > end) throw const FormatException('Glyph too short');

    final b = OutlineBuilder();
    var first = 0;
    for (final last in ends) {
      _contour(b, xs, ys, flags, first, last);
      first = last + 1;
    }
    return b.build();
  }

  /// Adds the contour of points [first] to [last], whose on-curve points are joined by lines and whose off-curve points
  /// are quadratic control points, with an on-curve point implied midway between two off-curve points.
  static void _contour(
    OutlineBuilder b,
    Int32List xs,
    Int32List ys,
    Uint8List flags,
    int first,
    int last,
  ) {
    final count = last - first + 1;
    var onIndex = -1;
    for (var i = first; i <= last; i++) {
      if (flags[i] & 0x01 != 0) {
        onIndex = i;
        break;
      }
    }
    double startX, startY;
    int from;
    if (onIndex >= 0) {
      startX = xs[onIndex].toDouble();
      startY = ys[onIndex].toDouble();
      from = onIndex - first;
    } else {
      // Every point is off the curve: start midway between the last point and the first.
      startX = (xs[last] + xs[first]) / 2;
      startY = (ys[last] + ys[first]) / 2;
      from = -1;
    }
    b.moveTo(startX, startY);
    double? controlX, controlY;
    // Walk the points after the start, once round the contour, and end back at the start.
    final steps = onIndex >= 0 ? count : count + 1;
    for (var j = 1; j <= steps; j++) {
      final double px, py;
      final bool on;
      if (onIndex < 0 && j == steps) {
        px = startX;
        py = startY;
        on = true;
      } else {
        final index = first + (from + j) % count;
        px = xs[index].toDouble();
        py = ys[index].toDouble();
        on = flags[index] & 0x01 != 0;
      }
      if (on) {
        if (controlX != null && controlY != null) {
          b.quadraticTo(controlX, controlY, px, py);
        } else {
          b.lineTo(px, py);
        }
        controlX = controlY = null;
      } else {
        if (controlX != null && controlY != null) {
          b.quadraticTo(
            controlX,
            controlY,
            (controlX + px) / 2,
            (controlY + py) / 2,
          );
        }
        controlX = px;
        controlY = py;
      }
    }
    b.close();
  }

  GlyphOutline _composite(int start, int end, int depth) {
    final r = _r;
    var p = start + 10;
    final parts = <(GlyphOutline, Float64List)>[];
    var verbs = 0;
    while (true) {
      final flags = r.u16(p);
      final component = r.u16(p + 2);
      p += 4;
      int arg1, arg2;
      final xy = flags & 0x0002 != 0;
      if (flags & 0x0001 != 0) {
        arg1 = xy ? r.i16(p) : r.u16(p);
        arg2 = xy ? r.i16(p + 2) : r.u16(p + 2);
        p += 4;
      } else {
        arg1 = xy ? r.i8(p) : r.u8(p);
        arg2 = xy ? r.i8(p + 1) : r.u8(p + 1);
        p += 2;
      }
      var a = 1.0, b = 0.0, c = 0.0, d = 1.0;
      if (flags & 0x0008 != 0) {
        a = d = r.f2dot14(p);
        p += 2;
      } else if (flags & 0x0040 != 0) {
        a = r.f2dot14(p);
        d = r.f2dot14(p + 2);
        p += 4;
      } else if (flags & 0x0080 != 0) {
        a = r.f2dot14(p);
        b = r.f2dot14(p + 2);
        c = r.f2dot14(p + 4);
        d = r.f2dot14(p + 6);
        p += 8;
      }
      if (p > end) throw const FormatException('Composite glyph too short');
      // Matched points are taken as no offset.
      var e = xy ? arg1.toDouble() : 0.0;
      var f = xy ? arg2.toDouble() : 0.0;
      if (flags & 0x0800 != 0 && flags & 0x1000 == 0) {
        final ex = a * e + c * f;
        final fy = b * e + d * f;
        e = ex;
        f = fy;
      }
      final outline = _outline(component, depth + 1);
      verbs += outline.verbCount;
      if (verbs > _maxCompositeVerbs) {
        throw const FormatException('Composite glyph too large');
      }
      parts.add((outline, Float64List.fromList([a, b, c, d, e, f])));
      if (flags & 0x0020 == 0) break;
    }
    return GlyphOutline.combine(parts);
  }
}
