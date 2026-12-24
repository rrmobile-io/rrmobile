import 'dart:typed_data';

import 'font_bytes.dart';
import 'glyph_outline.dart';

/// The most nested subroutine calls in a charstring.
const int _maxCallDepth = 10;

/// The most operands on the charstring stack. Type 2 allows 48; some fonts push more, so up to 513 are taken.
const int _maxStack = 513;

/// The most operators and operands a glyph may run, so that hostile data cannot hang the reader.
const int _maxOperations = 200000;

/// The most operands of a DICT operator.
const int _maxDictOperands = 48;

/// An INDEX of a CFF table: a count of items and the offsets of their bytes.
class _Index {
  _Index._(this.count, this._offSize, this._offsets, this._data, this.end);

  /// Reads the INDEX at [position] of [r].
  factory _Index.read(FontBytes r, int position) {
    final count = r.u16(position);
    if (count == 0) return _Index._(0, 0, 0, 0, position + 2);
    final offSize = r.u8(position + 2);
    if (offSize < 1 || offSize > 4) {
      throw const FormatException('Bad INDEX offset size');
    }
    final offsets = position + 3;
    final data = offsets + (count + 1) * offSize - 1;
    final last = r.uN(offsets + count * offSize, offSize);
    final end = data + last;
    if (last < 1 || end > r.length) {
      throw const FormatException('INDEX out of range');
    }
    return _Index._(count, offSize, offsets, data, end);
  }

  final int count;
  final int _offSize, _offsets, _data;

  /// The offset just past the INDEX.
  final int end;

  /// The start and end offsets of item [i].
  (int, int) item(FontBytes r, int i) {
    if (i < 0 || i >= count) throw const FormatException('No such INDEX item');
    final start = _data + r.uN(_offsets + i * _offSize, _offSize);
    final stop = _data + r.uN(_offsets + (i + 1) * _offSize, _offSize);
    if (start <= _data || stop < start || stop > end) {
      throw const FormatException('Bad INDEX offsets');
    }
    return (start, stop);
  }

  /// The bias added to a subroutine number, by the number of subroutines.
  int get bias => count < 1240 ? 107 : (count < 33900 ? 1131 : 32768);
}

/// A DICT: operands by operator. Two-byte operators are 1200 plus their second byte.
Map<int, List<double>> _readDict(FontBytes r, int start, int end) {
  final dict = <int, List<double>>{};
  var operands = <double>[];
  var p = start;
  while (p < end) {
    final b0 = r.u8(p);
    if (b0 <= 21) {
      var op = b0;
      p++;
      if (b0 == 12) op = 1200 + r.u8(p++);
      dict[op] = operands;
      operands = <double>[];
      continue;
    }
    if (operands.length >= _maxDictOperands) {
      throw const FormatException('Too many DICT operands');
    }
    if (b0 == 28) {
      operands.add(r.i16(p + 1).toDouble());
      p += 3;
    } else if (b0 == 29) {
      operands.add(r.i32(p + 1).toDouble());
      p += 5;
    } else if (b0 == 30) {
      p++;
      final text = StringBuffer();
      var done = false;
      while (!done) {
        final byte = r.u8(p++);
        for (final nibble in [byte >> 4, byte & 0x0F]) {
          if (nibble <= 9) {
            text.write(nibble);
          } else if (nibble == 0xA) {
            text.write('.');
          } else if (nibble == 0xB) {
            text.write('E');
          } else if (nibble == 0xC) {
            text.write('E-');
          } else if (nibble == 0xE) {
            text.write('-');
          } else if (nibble == 0xF) {
            done = true;
            break;
          }
        }
        if (text.length > 64) {
          throw const FormatException('Real number too long');
        }
      }
      operands.add(double.tryParse(text.toString()) ?? 0);
    } else if (b0 >= 32 && b0 <= 246) {
      operands.add((b0 - 139).toDouble());
      p++;
    } else if (b0 >= 247 && b0 <= 250) {
      operands.add(((b0 - 247) * 256 + r.u8(p + 1) + 108).toDouble());
      p += 2;
    } else if (b0 >= 251 && b0 <= 254) {
      operands.add((-(b0 - 251) * 256 - r.u8(p + 1) - 108).toDouble());
      p += 2;
    } else {
      throw const FormatException('Reserved DICT byte');
    }
  }
  return dict;
}

int _intOperand(Map<int, List<double>> dict, int op, [int index = 0]) {
  final operands = dict[op];
  if (operands == null || operands.length <= index) {
    throw const FormatException('Missing DICT operand');
  }
  final value = operands[index];
  if (!value.isFinite || value < 0 || value > 0x7FFFFFFF) {
    throw const FormatException('Bad DICT operand');
  }
  return value.toInt();
}

/// Reads CFF (version 1) outlines from a `CFF ` table: Type 2 charstrings, with their subroutines, for name-keyed and
/// CID-keyed fonts.
class CffOutlines {
  CffOutlines._(
    this._r,
    this._charStrings,
    this._globalSubrs,
    this._localSubrs,
    this._fdSubrs,
    this._fdSelect,
  );

  /// Reads the CFF table that is all of [bytes]. Throws a [FormatException] when it cannot be read.
  factory CffOutlines.parse(Uint8List bytes) {
    final r = FontBytes(bytes);
    final major = r.u8(0);
    if (major != 1) throw const FormatException('Not CFF version 1');
    final headerSize = r.u8(2);
    final names = _Index.read(r, headerSize);
    final topDicts = _Index.read(r, names.end);
    final strings = _Index.read(r, topDicts.end);
    final globalSubrs = _Index.read(r, strings.end);
    final (topStart, topEnd) = topDicts.item(r, 0);
    final top = _readDict(r, topStart, topEnd);
    if (top.containsKey(1206) && _intOperand(top, 1206) != 2) {
      throw const FormatException('Not Type 2 charstrings');
    }
    final charStrings = _Index.read(r, _intOperand(top, 17));

    _Index? privateSubrs(Map<int, List<double>> dict) {
      if (!dict.containsKey(18)) return null;
      final size = _intOperand(dict, 18, 0);
      final offset = _intOperand(dict, 18, 1);
      if (offset + size > r.length) {
        throw const FormatException('Private DICT out of range');
      }
      final private = _readDict(r, offset, offset + size);
      if (!private.containsKey(19)) return null;
      return _Index.read(r, offset + _intOperand(private, 19));
    }

    if (top.containsKey(1230)) {
      // A CID-keyed font: each glyph's subroutines are in the Private DICT of its Font DICT.
      final fdArray = _Index.read(r, _intOperand(top, 1236));
      final fdSubrs = <_Index?>[];
      for (var i = 0; i < fdArray.count && i < 256; i++) {
        final (start, end) = fdArray.item(r, i);
        fdSubrs.add(privateSubrs(_readDict(r, start, end)));
      }
      final fdSelect = top.containsKey(1237) ? _intOperand(top, 1237) : -1;
      return CffOutlines._(
        r,
        charStrings,
        globalSubrs,
        null,
        fdSubrs,
        fdSelect,
      );
    }
    return CffOutlines._(
      r,
      charStrings,
      globalSubrs,
      privateSubrs(top),
      null,
      -1,
    );
  }

  final FontBytes _r;
  final _Index _charStrings, _globalSubrs;
  final _Index? _localSubrs;
  final List<_Index?>? _fdSubrs;
  final int _fdSelect;

  final Map<int, GlyphOutline?> _cache = {};

  /// The number of charstrings.
  int get glyphCount => _charStrings.count;

  /// The outline of [glyph]. Throws a [FormatException] when it cannot be read.
  GlyphOutline outlineOf(int glyph) {
    if (_cache.containsKey(glyph)) {
      final cached = _cache[glyph];
      if (cached == null) throw const FormatException('Glyph cannot be read');
      return cached;
    }
    try {
      final (start, end) = _charStrings.item(_r, glyph);
      final runner = _Type2(_r, _globalSubrs, _subrsOf(glyph));
      final outline = runner.run(start, end);
      _cache[glyph] = outline;
      return outline;
    } on FormatException {
      _cache[glyph] = null;
      rethrow;
    }
  }

  _Index? _subrsOf(int glyph) {
    final fdSubrs = _fdSubrs;
    if (fdSubrs == null) return _localSubrs;
    var fd = 0;
    if (_fdSelect >= 0) {
      final r = _r;
      final format = r.u8(_fdSelect);
      if (format == 0) {
        fd = r.u8(_fdSelect + 1 + glyph);
      } else if (format == 3) {
        final ranges = r.u16(_fdSelect + 1);
        var low = 0, high = ranges - 1;
        fd = -1;
        while (low <= high) {
          final mid = (low + high) >> 1;
          final at = _fdSelect + 3 + mid * 3;
          final first = r.u16(at);
          final next = r.u16(at + 3);
          if (glyph < first) {
            high = mid - 1;
          } else if (glyph >= next) {
            low = mid + 1;
          } else {
            fd = r.u8(at + 2);
            break;
          }
        }
      } else {
        throw const FormatException('Unknown FDSelect format');
      }
    }
    if (fd < 0 || fd >= fdSubrs.length) {
      throw const FormatException('Bad Font DICT index');
    }
    return fdSubrs[fd];
  }
}

/// Runs one Type 2 charstring into an outline.
class _Type2 {
  _Type2(this._r, this._global, this._local);

  final FontBytes _r;
  final _Index _global;
  final _Index? _local;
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
