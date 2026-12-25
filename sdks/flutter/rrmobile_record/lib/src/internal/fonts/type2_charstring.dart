import 'cff_index.dart';
import 'font_bytes.dart';
import 'glyph_outline.dart';

/// The most nested subroutine calls in a charstring.
const int _maxCallDepth = 10;

/// The most operands on the charstring stack. Type 2 allows 48; some fonts push more, so up to 513 are taken.
const int _maxStack = 513;

/// The most operators and operands a glyph may run, so that hostile data cannot hang the reader.
const int _maxOperations = 200000;

/// Runs one Type 2 charstring into an outline.
class Type2Charstring {
  Type2Charstring(this._r, this._global, this._local);

  final FontBytes _r;
  final CffIndex _global;
  final CffIndex? _local;
  final OutlineBuilder _b = OutlineBuilder();
  final List<double> _s = [];
  double _x = 0, _y = 0;
  int _stems = 0;
  bool _widthSeen = false;
  bool _ended = false;
  int _budget = _maxOperations;

  GlyphOutline run(int start, int end) {
    _exec(start, end, 0);
    return _b.build();
  }

  double _arg(int i) {
    if (i >= _s.length) {
      throw const FormatException('Charstring stack underflow');
    }
    return _s[i];
  }

  /// The index of the first operand after an optional width, which is there when the operator gets one more operand
  /// than it takes (or, with [even], an odd count). Only the first such operator of a charstring can carry it.
  int _afterWidth({int? expected, bool even = false}) {
    if (_widthSeen) return 0;
    _widthSeen = true;
    if (even) return _s.length.isOdd ? 1 : 0;
    return _s.length > (expected ?? 0) ? 1 : 0;
  }

  void _moveTo(double dx, double dy) {
    _x += dx;
    _y += dy;
    _b.moveTo(_x, _y);
  }

  void _ensureOpen() {
    if (!_b.isOpen) _b.moveTo(_x, _y);
  }

  void _lineTo(double dx, double dy) {
    _ensureOpen();
    _x += dx;
    _y += dy;
    _b.lineTo(_x, _y);
  }

  void _curveTo(
    double dx1,
    double dy1,
    double dx2,
    double dy2,
    double dx3,
    double dy3,
  ) {
    _ensureOpen();
    final c1x = _x + dx1, c1y = _y + dy1;
    final c2x = c1x + dx2, c2y = c1y + dy2;
    _x = c2x + dx3;
    _y = c2y + dy3;
    _b.cubicTo(c1x, c1y, c2x, c2y, _x, _y);
  }

  void _exec(int start, int end, int depth) {
    if (depth > _maxCallDepth) {
      throw const FormatException('Subroutines nested too deep');
    }
    final r = _r;
    final s = _s;
    var p = start;
    while (p < end) {
      if (--_budget < 0) throw const FormatException('Charstring too long');
      final b0 = r.u8(p);
      // Numbers.
      if (b0 >= 32 || b0 == 28) {
        if (s.length >= _maxStack) {
          throw const FormatException('Charstring stack overflow');
        }
        if (b0 == 28) {
          s.add(r.i16(p + 1).toDouble());
          p += 3;
        } else if (b0 <= 246) {
          s.add((b0 - 139).toDouble());
          p += 1;
        } else if (b0 <= 250) {
          s.add(((b0 - 247) * 256 + r.u8(p + 1) + 108).toDouble());
          p += 2;
        } else if (b0 <= 254) {
          s.add((-(b0 - 251) * 256 - r.u8(p + 1) - 108).toDouble());
          p += 2;
        } else {
          s.add(r.i32(p + 1) / 65536.0);
          p += 5;
        }
        continue;
      }
      p++;
      switch (b0) {
        case 1 || 3 || 18 || 23: // hstem, vstem, hstemhm, vstemhm
          final first = _afterWidth(even: true);
          _stems += (s.length - first) >> 1;
          s.clear();
        case 19 ||
            20: // hintmask, cntrmask: any operands are an implied vstemhm
          final first = _afterWidth(even: true);
          _stems += (s.length - first) >> 1;
          s.clear();
          p += (_stems + 7) >> 3;
        case 21: // rmoveto
          final i = _afterWidth(expected: 2);
          _moveTo(_arg(i), _arg(i + 1));
          s.clear();
        case 22: // hmoveto
          final i = _afterWidth(expected: 1);
          _moveTo(_arg(i), 0);
          s.clear();
        case 4: // vmoveto
          final i = _afterWidth(expected: 1);
          _moveTo(0, _arg(i));
          s.clear();
        case 5: // rlineto
          if (s.length < 2) {
            throw const FormatException('rlineto needs operands');
          }
          for (var i = 0; i + 1 < s.length; i += 2) {
            _lineTo(s[i], s[i + 1]);
          }
          s.clear();
        case 6 || 7: // hlineto, vlineto
          if (s.isEmpty) throw const FormatException('Line needs operands');
          var horizontal = b0 == 6;
          for (var i = 0; i < s.length; i++) {
            horizontal ? _lineTo(s[i], 0) : _lineTo(0, s[i]);
            horizontal = !horizontal;
          }
          s.clear();
        case 8: // rrcurveto
          if (s.length < 6) {
            throw const FormatException('rrcurveto needs operands');
          }
          for (var i = 0; i + 5 < s.length; i += 6) {
            _curveTo(s[i], s[i + 1], s[i + 2], s[i + 3], s[i + 4], s[i + 5]);
          }
          s.clear();
        case 27: // hhcurveto
          var i = 0;
          var dy1 = 0.0;
          if (s.length.isOdd) dy1 = s[i++];
          if (s.length - i < 4) {
            throw const FormatException('hhcurveto needs operands');
          }
          for (; i + 3 < s.length; i += 4) {
            _curveTo(s[i], dy1, s[i + 1], s[i + 2], s[i + 3], 0);
            dy1 = 0;
          }
          s.clear();
        case 26: // vvcurveto
          var i = 0;
          var dx1 = 0.0;
          if (s.length.isOdd) dx1 = s[i++];
          if (s.length - i < 4) {
            throw const FormatException('vvcurveto needs operands');
          }
          for (; i + 3 < s.length; i += 4) {
            _curveTo(dx1, s[i], s[i + 1], s[i + 2], 0, s[i + 3]);
            dx1 = 0;
          }
          s.clear();
        case 31 || 30: // hvcurveto, vhcurveto
          if (s.length < 4) throw const FormatException('Curve needs operands');
          var horizontal = b0 == 31;
          for (var i = 0; i + 3 < s.length;) {
            final last = s.length - i == 5;
            if (horizontal) {
              _curveTo(
                s[i],
                0,
                s[i + 1],
                s[i + 2],
                last ? s[i + 4] : 0,
                s[i + 3],
              );
            } else {
              _curveTo(
                0,
                s[i],
                s[i + 1],
                s[i + 2],
                s[i + 3],
                last ? s[i + 4] : 0,
              );
            }
            i += last ? 5 : 4;
            horizontal = !horizontal;
          }
          s.clear();
        case 24: // rcurveline
          if (s.length < 8) {
            throw const FormatException('rcurveline needs operands');
          }
          var i = 0;
          for (; i + 7 < s.length; i += 6) {
            _curveTo(s[i], s[i + 1], s[i + 2], s[i + 3], s[i + 4], s[i + 5]);
          }
          _lineTo(_arg(i), _arg(i + 1));
          s.clear();
        case 25: // rlinecurve
          if (s.length < 8) {
            throw const FormatException('rlinecurve needs operands');
          }
          var i = 0;
          for (; i + 7 < s.length; i += 2) {
            _lineTo(s[i], s[i + 1]);
          }
          _curveTo(
            _arg(i),
            _arg(i + 1),
            _arg(i + 2),
            _arg(i + 3),
            _arg(i + 4),
            _arg(i + 5),
          );
          s.clear();
        case 10 || 29: // callsubr, callgsubr
          if (s.isEmpty) {
            throw const FormatException('Call needs a subroutine number');
          }
          final subrs = b0 == 10 ? _local : _global;
          if (subrs == null) {
            throw const FormatException('No local subroutines');
          }
          final number = s.removeLast();
          if (!number.isFinite) {
            throw const FormatException('Bad subroutine number');
          }
          final (subStart, subEnd) = subrs.item(r, number.toInt() + subrs.bias);
          _exec(subStart, subEnd, depth + 1);
          if (_ended) return;
        case 11: // return
          return;
        case 14: // endchar
          final i = _afterWidth(
            expected: s.length == 5 || s.length == 4 ? 4 : 0,
          );
          // endchar with four operands is seac, an accented letter built from the standard encoding; not read.
          if (s.length - i >= 4) {
            throw const FormatException('seac is not read');
          }
          _b.close();
          _ended = true;
          s.clear();
          return;
        case 12:
          final b1 = r.u8(p++);
          switch (b1) {
            case 35: // flex
              if (s.length < 13) {
                throw const FormatException('flex needs operands');
              }
              _curveTo(s[0], s[1], s[2], s[3], s[4], s[5]);
              _curveTo(s[6], s[7], s[8], s[9], s[10], s[11]);
            case 34: // hflex
              if (s.length < 7) {
                throw const FormatException('hflex needs operands');
              }
              final startY = _y;
              _curveTo(s[0], 0, s[1], s[2], s[3], 0);
              _curveTo(s[4], 0, s[5], startY - _y, s[6], 0);
            case 36: // hflex1
              if (s.length < 9) {
                throw const FormatException('hflex1 needs operands');
              }
              final startY = _y;
              _curveTo(s[0], s[1], s[2], s[3], s[4], 0);
              _curveTo(s[5], 0, s[6], s[7], s[8], startY - (_y + s[7]));
            case 37: // flex1
              if (s.length < 11) {
                throw const FormatException('flex1 needs operands');
              }
              final dx = s[0] + s[2] + s[4] + s[6] + s[8];
              final dy = s[1] + s[3] + s[5] + s[7] + s[9];
              _curveTo(s[0], s[1], s[2], s[3], s[4], s[5]);
              if (dx.abs() > dy.abs()) {
                _curveTo(s[6], s[7], s[8], s[9], s[10], -dy);
              } else {
                _curveTo(s[6], s[7], s[8], s[9], -dx, s[10]);
              }
            case 0: // dotsection, deprecated and without effect
              break;
            default:
              // The arithmetic and storage operators are not read.
              throw const FormatException('Charstring operator not read');
          }
          s.clear();
        default:
          throw const FormatException('Reserved charstring operator');
      }
    }
  }
}
