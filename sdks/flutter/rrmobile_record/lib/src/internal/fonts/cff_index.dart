import 'font_bytes.dart';

/// The most operands of a DICT operator.
const int _maxDictOperands = 48;

/// An INDEX of a CFF table: a count of items and the offsets of their bytes.
class CffIndex {
  CffIndex._(this.count, this._offSize, this._offsets, this._data, this.end);

  /// Reads the INDEX at [position] of [r].
  factory CffIndex.read(FontBytes r, int position) {
    final count = r.u16(position);
    if (count == 0) return CffIndex._(0, 0, 0, 0, position + 2);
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
    return CffIndex._(count, offSize, offsets, data, end);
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
Map<int, List<double>> readDict(FontBytes r, int start, int end) {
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

/// The operand [index] of the operator [op], as a whole number that is not negative.
int intOperand(Map<int, List<double>> dict, int op, [int index = 0]) {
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
