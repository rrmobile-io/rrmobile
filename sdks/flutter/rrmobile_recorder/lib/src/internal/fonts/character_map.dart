import 'font_bytes.dart';

/// The best Unicode subtable of a font's `cmap` table, read on each lookup.
class CharacterMap {
  CharacterMap._(this._r, this._offset, this._format, this._symbol);

  final FontBytes _r;
  final int _offset;
  final int _format;

  /// True for a Windows symbol subtable, whose code points may be moved to U+F000–U+F0FF.
  final bool _symbol;

  /// The best subtable of the `cmap` table at [offset], or null when it has no subtable this reader takes.
  ///
  /// The order: format 12 for Unicode, then format 4 for Unicode, then format 6, then a format 4 symbol subtable, then
  /// format 13.
  static CharacterMap? parse(FontBytes r, int offset) {
    final count = r.u16(offset + 2);
    int? bestOffset, bestFormat, bestRank;
    var bestSymbol = false;
    for (var i = 0; i < count; i++) {
      final record = offset + 4 + i * 8;
      final platform = r.u16(record);
      final encoding = r.u16(record + 2);
      final subtable = offset + r.u32(record + 4);
      if (subtable + 2 > r.length) continue;
      final format = r.u16(subtable);
      final unicode =
          platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
      final symbol = platform == 3 && encoding == 0;
      final rank = switch (format) {
        12 when unicode => 0,
        4 when unicode => 1,
        6 when unicode => 2,
        4 when symbol => 3,
        13 when unicode => 4,
        _ => null,
      };
      if (rank != null && (bestRank == null || rank < bestRank)) {
        bestRank = rank;
        bestOffset = subtable;
        bestFormat = format;
        bestSymbol = symbol;
      }
    }
    if (bestOffset == null || bestFormat == null) return null;
    return CharacterMap._(r, bestOffset, bestFormat, bestSymbol);
  }

  /// The glyph of [codePoint], 0 when the subtable has none.
  int glyphOf(int codePoint) {
    final glyph = _lookup(codePoint);
    if (glyph == 0 && _symbol && codePoint < 0x100) {
      return _lookup(0xF000 + codePoint);
    }
    return glyph;
  }

  int _lookup(int codePoint) => switch (_format) {
    4 => _format4(codePoint),
    6 => _format6(codePoint),
    12 => _groups(codePoint, constant: false),
    13 => _groups(codePoint, constant: true),
    _ => 0,
  };

  int _format4(int c) {
    if (c > 0xFFFF) return 0;
    final r = _r;
    final segments = r.u16(_offset + 6) >> 1;
    final ends = _offset + 14;
    final starts = ends + segments * 2 + 2;
    final deltas = starts + segments * 2;
    final rangeOffsets = deltas + segments * 2;
    // Binary search for the first segment whose end is at least c.
    var low = 0, high = segments - 1;
    var found = -1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (r.u16(ends + mid * 2) >= c) {
        found = mid;
        high = mid - 1;
      } else {
        low = mid + 1;
      }
    }
    if (found < 0) return 0;
    final start = r.u16(starts + found * 2);
    if (c < start) return 0;
    final delta = r.u16(deltas + found * 2);
    final rangeOffsetAt = rangeOffsets + found * 2;
    final rangeOffset = r.u16(rangeOffsetAt);
    if (rangeOffset == 0) return (c + delta) & 0xFFFF;
    final glyph = r.u16(rangeOffsetAt + rangeOffset + (c - start) * 2);
    return glyph == 0 ? 0 : (glyph + delta) & 0xFFFF;
  }

  int _format6(int c) {
    final first = _r.u16(_offset + 6);
    final count = _r.u16(_offset + 8);
    if (c < first || c >= first + count) return 0;
    return _r.u16(_offset + 10 + (c - first) * 2);
  }

  int _groups(int c, {required bool constant}) {
    final r = _r;
    final count = r.u32(_offset + 12);
    final groups = _offset + 16;
    if (count > (r.length - groups) ~/ 12 + 1) {
      throw const FormatException('Too many cmap groups');
    }
    var low = 0, high = count - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final group = groups + mid * 12;
      final start = r.u32(group);
      final end = r.u32(group + 4);
      if (c < start) {
        high = mid - 1;
      } else if (c > end) {
        low = mid + 1;
      } else {
        final glyph = r.u32(group + 8);
        return constant ? glyph : glyph + (c - start);
      }
    }
    return 0;
  }
}
