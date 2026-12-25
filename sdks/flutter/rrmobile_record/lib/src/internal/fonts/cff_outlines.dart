import 'dart:typed_data';

import 'cff_index.dart';
import 'font_bytes.dart';
import 'glyph_outline.dart';
import 'type2_charstring.dart';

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
    final names = CffIndex.read(r, headerSize);
    final topDicts = CffIndex.read(r, names.end);
    final strings = CffIndex.read(r, topDicts.end);
    final globalSubrs = CffIndex.read(r, strings.end);
    final (topStart, topEnd) = topDicts.item(r, 0);
    final top = readDict(r, topStart, topEnd);
    if (top.containsKey(1206) && intOperand(top, 1206) != 2) {
      throw const FormatException('Not Type 2 charstrings');
    }
    final charStrings = CffIndex.read(r, intOperand(top, 17));

    CffIndex? privateSubrs(Map<int, List<double>> dict) {
      if (!dict.containsKey(18)) return null;
      final size = intOperand(dict, 18, 0);
      final offset = intOperand(dict, 18, 1);
      if (offset + size > r.length) {
        throw const FormatException('Private DICT out of range');
      }
      final private = readDict(r, offset, offset + size);
      if (!private.containsKey(19)) return null;
      return CffIndex.read(r, offset + intOperand(private, 19));
    }

    if (top.containsKey(1230)) {
      // A CID-keyed font: each glyph's subroutines are in the Private DICT of its Font DICT.
      final fdArray = CffIndex.read(r, intOperand(top, 1236));
      final fdSubrs = <CffIndex?>[];
      for (var i = 0; i < fdArray.count && i < 256; i++) {
        final (start, end) = fdArray.item(r, i);
        fdSubrs.add(privateSubrs(readDict(r, start, end)));
      }
      final fdSelect = top.containsKey(1237) ? intOperand(top, 1237) : -1;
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
  final CffIndex _charStrings, _globalSubrs;
  final CffIndex? _localSubrs;
  final List<CffIndex?>? _fdSubrs;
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
      final runner = Type2Charstring(_r, _globalSubrs, _subrsOf(glyph));
      final outline = runner.run(start, end);
      _cache[glyph] = outline;
      return outline;
    } on FormatException {
      _cache[glyph] = null;
      rethrow;
    }
  }

  CffIndex? _subrsOf(int glyph) {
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
