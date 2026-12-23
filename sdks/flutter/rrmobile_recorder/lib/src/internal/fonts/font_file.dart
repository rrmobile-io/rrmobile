import 'dart:typed_data';

import 'cff_outlines.dart';
import 'character_map.dart';
import 'font_bytes.dart';
import 'glyph_outline.dart';
import 'truetype_outlines.dart';

export 'glyph_outline.dart' show GlyphOutline, PathVerb;

/// How a font stores its outlines.
enum OutlineFormat {
  /// TrueType outlines, in `glyf` and `loca`.
  trueType,

  /// CFF outlines, in `CFF `.
  cff,

  /// CFF2 outlines, in `CFF2`, which are not read.
  cff2,

  /// No outlines this reader knows.
  none,
}

/// A parsed font file. Reads only what an outline needs.
///
/// It takes TrueType and OpenType (CFF) fonts, and the first font of a TrueType Collection. It does not take WOFF or
/// WOFF2. Every read is checked: bytes that are truncated or hostile give null, never an exception.
class FontFile {
  FontFile._({
    required this.unitsPerEm,
    required this.ascender,
    required this.descender,
    required this.isVariable,
    required this.glyphCount,
    required this.outlineFormat,
    required FontBytes bytes,
    required CharacterMap? characterMap,
    required int hmtxOffset,
    required int hmtxSize,
    required int metricCount,
    required TrueTypeOutlines? trueTypeOutlines,
    required CffOutlines? cffOutlines,
  }) : _r = bytes,
       _cmap = characterMap,
       _hmtx = hmtxOffset,
       _hmtxLength = hmtxSize,
       _horizontalMetrics = metricCount,
       _trueType = trueTypeOutlines,
       _cff = cffOutlines;

  /// Font units per em, from `head`.
  final int unitsPerEm;

  /// The ascender from `hhea`, in font units.
  final int ascender;

  /// The descender from `hhea`, in font units; negative below the baseline.
  final int descender;

  /// True when the font has an `fvar` table (a variable font). Outlines are then those of the default instance.
  final bool isVariable;

  /// The number of glyphs, from `maxp`.
  final int glyphCount;

  /// How the font stores its outlines.
  final OutlineFormat outlineFormat;

  final FontBytes _r;
  final CharacterMap? _cmap;
  final int _hmtx, _hmtxLength, _horizontalMetrics;
  final TrueTypeOutlines? _trueType;
  final CffOutlines? _cff;

  /// The font in [bytes], or null when the bytes are not a font this reader takes. Never throws, whatever the bytes.
  static FontFile? parse(Uint8List bytes) {
    try {
      return _parse(FontBytes(bytes));
    } catch (_) {
      return null;
    }
  }

  static FontFile? _parse(FontBytes r) {
    var base = 0;
    var version = r.u32(0);
    if (version == fontTag('ttcf')) {
      if (r.u32(8) < 1) return null;
      base = r.u32(12);
      version = r.u32(base);
    }
    if (version != 0x00010000 &&
        version != fontTag('true') &&
        version != fontTag('OTTO')) {
      return null;
    }

    final tables = <int, (int, int)>{};
    final tableCount = r.u16(base + 4);
    for (var i = 0; i < tableCount; i++) {
      final record = base + 12 + i * 16;
      final tag = r.u32(record);
      final offset = r.u32(record + 8);
      final length = r.u32(record + 12);
      if (offset >= r.length) continue;
      final available = r.length - offset;
      tables.putIfAbsent(
        tag,
        () => (offset, length < available ? length : available),
      );
    }

    final head = tables[fontTag('head')];
    final hhea = tables[fontTag('hhea')];
    final maxp = tables[fontTag('maxp')];
    if (head == null || hhea == null || maxp == null) return null;
    final unitsPerEm = r.u16(head.$1 + 18);
    if (unitsPerEm < 16 || unitsPerEm > 16384) return null;
    final longOffsets = r.i16(head.$1 + 50) == 1;
    final ascender = r.i16(hhea.$1 + 4);
    final descender = r.i16(hhea.$1 + 6);
    final horizontalMetrics = r.u16(hhea.$1 + 34);
    final glyphCount = r.u16(maxp.$1 + 4);

    CharacterMap? characterMap;
    final cmap = tables[fontTag('cmap')];
    if (cmap != null) {
      try {
        characterMap = CharacterMap.parse(r, cmap.$1);
      } on FormatException {
        characterMap = null;
      }
    }

    final hmtx = tables[fontTag('hmtx')];
    var format = OutlineFormat.none;
    TrueTypeOutlines? trueType;
    CffOutlines? cff;
    final glyf = tables[fontTag('glyf')];
    final loca = tables[fontTag('loca')];
    final cffTable = tables[fontTag('CFF ')];
    if (glyf != null && loca != null) {
      format = OutlineFormat.trueType;
      trueType = TrueTypeOutlines(
        r,
        glyfOffset: glyf.$1,
        glyfLength: glyf.$2,
        locaOffset: loca.$1,
        locaSize: loca.$2,
        longOffsets: longOffsets,
        glyphCount: glyphCount,
      );
    } else if (cffTable != null) {
      format = OutlineFormat.cff;
      try {
        cff = CffOutlines.parse(
          Uint8List.sublistView(
            r.bytes,
            cffTable.$1,
            cffTable.$1 + cffTable.$2,
          ),
        );
      } on FormatException {
        cff = null;
      }
    } else if (tables.containsKey(fontTag('CFF2'))) {
      format = OutlineFormat.cff2;
    }

    return FontFile._(
      unitsPerEm: unitsPerEm,
      ascender: ascender,
      descender: descender,
      isVariable: tables.containsKey(fontTag('fvar')),
      glyphCount: glyphCount,
      outlineFormat: format,
      bytes: r,
      characterMap: characterMap,
      hmtxOffset: hmtx?.$1 ?? 0,
      hmtxSize: hmtx?.$2 ?? 0,
      metricCount: horizontalMetrics,
      trueTypeOutlines: trueType,
      cffOutlines: cff,
    );
  }

  /// The glyph a Unicode code point maps to, or null when the font has none (glyph 0 counts as none).
  int? glyphOf(int codePoint) {
    final cmap = _cmap;
    if (cmap == null || codePoint < 0 || codePoint > 0x10FFFF) return null;
    try {
      final glyph = cmap.glyphOf(codePoint);
      return glyph <= 0 || glyph >= glyphCount ? null : glyph;
    } catch (_) {
      return null;
    }
  }

  /// Advance width of [glyph] in font units, from `hmtx`; 0 when unknown.
  int advanceOf(int glyph) {
    if (glyph < 0 || glyph >= glyphCount || _horizontalMetrics == 0) return 0;
    final index = glyph < _horizontalMetrics ? glyph : _horizontalMetrics - 1;
    if (index * 4 + 2 > _hmtxLength) return 0;
    try {
      return _r.u16(_hmtx + index * 4);
    } catch (_) {
      return 0;
    }
  }

  /// The outline of [glyph], or null when it cannot be read. An empty glyph (a space) gives an outline whose `isEmpty`
  /// is true. Never throws. Outlines are kept once read.
  GlyphOutline? outlineOf(int glyph) {
    if (glyph < 0 || glyph >= glyphCount) return null;
    try {
      final trueType = _trueType;
      if (trueType != null) return trueType.outlineOf(glyph);
      final cff = _cff;
      if (cff != null) return cff.outlineOf(glyph);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// The box in a TrueType glyph's header, in font units, or null for an empty glyph, a CFF font, or a glyph that cannot
  /// be read.
  ({int xMin, int yMin, int xMax, int yMax})? headerBoxOf(int glyph) {
    try {
      return _trueType?.boxOf(glyph);
    } catch (_) {
      return null;
    }
  }
}
