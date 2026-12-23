import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_recorder/src/internal/fonts/font_file.dart';

String get _home => Platform.environment['HOME'] ?? '';

String? get _flutterFonts {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return null;
  return '$root/bin/cache/artifacts/material_fonts';
}

Uint8List? _load(String? path) {
  if (path == null) return null;
  final file = File(path);
  return file.existsSync() ? file.readAsBytesSync() : null;
}

Uint8List? _materialIcons() => _load(
  _flutterFonts == null ? null : '$_flutterFonts/MaterialIcons-Regular.otf',
);

Uint8List? _roboto() =>
    _load(_flutterFonts == null ? null : '$_flutterFonts/Roboto-Regular.ttf');

/// Cupertino Icons, found through the package config, then in the pub cache.
Uint8List? _cupertinoIcons() {
  final config = File('.dart_tool/package_config.json');
  if (config.existsSync()) {
    final packages =
        (jsonDecode(config.readAsStringSync())
                as Map<String, Object?>)['packages']
            as List<Object?>;
    for (final package in packages.cast<Map<String, Object?>>()) {
      if (package['name'] == 'cupertino_icons') {
        final root = Uri.parse(package['rootUri']! as String);
        final bytes = _load(
          root.resolve('assets/CupertinoIcons.ttf').toFilePath(),
        );
        if (bytes != null) return bytes;
      }
    }
  }
  return _load(
    _firstMatch(
      '$_home/.pub-cache/hosted/pub.dev',
      'cupertino_icons-',
      'assets/CupertinoIcons.ttf',
    ),
  );
}

/// The Font Awesome fonts, when the package is in the pub cache.
List<(String, Uint8List)> _fontAwesome() {
  final hosted = Directory('$_home/.pub-cache/hosted/pub.dev');
  if (!hosted.existsSync()) return [];
  final fonts = <(String, Uint8List)>[];
  for (final package in hosted.listSync().whereType<Directory>()) {
    if (!package.path.split('/').last.startsWith('font_awesome_flutter-')) {
      continue;
    }
    final folder = Directory('${package.path}/lib/fonts');
    if (!folder.existsSync()) continue;
    for (final file in folder.listSync().whereType<File>()) {
      if (file.path.endsWith('.otf')) {
        fonts.add((file.path.split('/').last, file.readAsBytesSync()));
      }
    }
    if (fonts.isNotEmpty) break;
  }
  return fonts;
}

String? _firstMatch(String folder, String prefix, String child) {
  final directory = Directory(folder);
  if (!directory.existsSync()) return null;
  for (final entry in directory.listSync().whereType<Directory>()) {
    if (entry.path.split('/').last.startsWith(prefix)) {
      final file = File('${entry.path}/$child');
      if (file.existsSync()) return file.path;
    }
  }
  return null;
}

/// Checks that path data is well formed: starts with M, every contour ends with Z, and only absolute commands appear.
void _expectWellFormed(String path) {
  expect(path, startsWith('M'));
  expect(path, endsWith('Z'));
  expect(RegExp(r'[^MLQCZ0-9 .\-]').hasMatch(path), isFalse, reason: path);
  expect('M'.allMatches(path).length, 'Z'.allMatches(path).length);
  // No number has more than two decimals.
  expect(RegExp(r'\.\d{3}').hasMatch(path), isFalse);
}

/// Reads every glyph and returns the number that could not be read.
int _unreadable(FontFile font) {
  var nulls = 0;
  for (var glyph = 0; glyph < font.glyphCount; glyph++) {
    final outline = font.outlineOf(glyph);
    if (outline == null) {
      nulls++;
    } else if (!outline.isEmpty) {
      _expectWellFormed(outline.toPathData(scale: 1));
    }
  }
  return nulls;
}

/// For a TrueType font, checks every simple glyph's bounds against its header, and every other glyph's bounds against
/// its header within a few units. Returns the number of glyphs checked.
int _checkBoxes(FontFile font) {
  var checked = 0;
  for (var glyph = 0; glyph < font.glyphCount; glyph++) {
    final outline = font.outlineOf(glyph)!;
    final box = font.headerBoxOf(glyph);
    if (outline.isEmpty || box == null) continue;
    final b = outline.bounds;
    expect(
      [b.xMin, b.yMin, b.xMax, b.yMax],
      [
        closeTo(box.xMin, 2),
        closeTo(box.yMin, 2),
        closeTo(box.xMax, 2),
        closeTo(box.yMax, 2),
      ],
      reason: 'glyph $glyph',
    );
    checked++;
  }
  return checked;
}

void main() {
  group('Material Icons (CFF)', () {
    final bytes = _materialIcons();
    final font = bytes == null ? null : FontFile.parse(bytes);

    test('parses', () {
      if (bytes == null) {
        return markTestSkipped('MaterialIcons-Regular.otf not found');
      }
      expect(font, isNotNull);
      expect(font!.outlineFormat, OutlineFormat.cff);
      expect(font.unitsPerEm, 512);
      expect(font.glyphCount, greaterThan(1000));
      expect(font.isVariable, isFalse);
    });

    test('maps the icons to glyphs', () {
      if (font == null) {
        return markTestSkipped('MaterialIcons-Regular.otf not found');
      }
      for (final codePoint in [0xE047, 0xE318, 0xE567, 0xE25B]) {
        expect(
          font.glyphOf(codePoint),
          isNotNull,
          reason: codePoint.toRadixString(16),
        );
        expect(font.advanceOf(font.glyphOf(codePoint)!), font.unitsPerEm);
      }
      expect(font.glyphOf(0x41), isNull);
      expect(font.glyphOf(0x10FFFF), isNull);
    });

    test('the plus of Icons.add is twelve lines', () {
      if (font == null) {
        return markTestSkipped('MaterialIcons-Regular.otf not found');
      }
      final outline = font.outlineOf(font.glyphOf(0xE047)!)!;
      expect(outline.contourCount, 1);
      // Twelve corners: eleven lines and the close, which draws the twelfth.
      expect(outline.countOf(PathVerb.line), 11);
      expect(outline.countOf(PathVerb.cubic), 0);
      expect(outline.toPathData(scale: 24 / 512, dy: 24 * 0.875), isNotEmpty);
      final b = outline.bounds;
      // The plus spans 14 of 24 units, centred, in a 512-unit em.
      expect(b.xMax - b.xMin, closeTo(512 * 14 / 24, 1));
      expect(b.yMax - b.yMin, closeTo(512 * 14 / 24, 1));
    });

    test('outlines lie within the em', () {
      if (font == null) {
        return markTestSkipped('MaterialIcons-Regular.otf not found');
      }
      final em = font.unitsPerEm.toDouble();
      for (final codePoint in [0xE047, 0xE318, 0xE567, 0xE25B]) {
        final outline = font.outlineOf(font.glyphOf(codePoint)!)!;
        expect(outline.isEmpty, isFalse);
        _expectWellFormed(outline.toPathData(scale: 24 / em, dy: 24));
        final b = outline.bounds;
        // Material Icons sit on a baseline at the bottom of the em (descender 0).
        for (final value in [b.xMin, b.xMax]) {
          expect(value, inInclusiveRange(-0.1 * em, 1.1 * em));
        }
        for (final value in [b.yMin, b.yMax]) {
          expect(
            value,
            inInclusiveRange(
              font.descender - 0.1 * em,
              font.ascender + 0.1 * em,
            ),
          );
        }
      }
    });

    test('every glyph reads', () {
      if (font == null) {
        return markTestSkipped('MaterialIcons-Regular.otf not found');
      }
      expect(_unreadable(font), 0);
    });
  });

  group('Roboto (glyf)', () {
    final bytes = _roboto();
    final font = bytes == null ? null : FontFile.parse(bytes);

    test('parses', () {
      if (bytes == null) return markTestSkipped('Roboto-Regular.ttf not found');
      expect(font, isNotNull);
      expect(font!.outlineFormat, OutlineFormat.trueType);
      expect(font.unitsPerEm, 2048);
      expect(font.ascender, greaterThan(0));
      expect(font.descender, lessThan(0));
    });

    test('a space is empty, a letter is not', () {
      if (font == null) return markTestSkipped('Roboto-Regular.ttf not found');
      final space = font.outlineOf(font.glyphOf(0x20)!)!;
      expect(space.isEmpty, isTrue);
      expect(font.advanceOf(font.glyphOf(0x20)!), greaterThan(0));
      final o = font.outlineOf(font.glyphOf(0x6F)!)!;
      expect(o.contourCount, 2);
      _expectWellFormed(o.toPathData(scale: 0.01));
    });

    test('a composite glyph has more contours than its base letter', () {
      if (font == null) return markTestSkipped('Roboto-Regular.ttf not found');
      final e = font.outlineOf(font.glyphOf(0x65)!)!;
      final eAcute = font.outlineOf(font.glyphOf(0xE9)!)!;
      expect(eAcute.contourCount, greaterThan(e.contourCount));
      expect(eAcute.bounds.yMax, greaterThan(e.bounds.yMax));
    });

    test('bounds match the glyph headers', () {
      if (font == null) return markTestSkipped('Roboto-Regular.ttf not found');
      expect(_checkBoxes(font), greaterThan(1000));
    });

    test('every glyph reads', () {
      if (font == null) return markTestSkipped('Roboto-Regular.ttf not found');
      expect(_unreadable(font), 0);
    });
  });

  group('Cupertino Icons (glyf)', () {
    final bytes = _cupertinoIcons();
    final font = bytes == null ? null : FontFile.parse(bytes);

    test('parses and maps the heart', () {
      if (bytes == null) return markTestSkipped('CupertinoIcons.ttf not found');
      expect(font, isNotNull);
      expect(font!.outlineFormat, OutlineFormat.trueType);
      final heart = font.glyphOf(0xF442);
      expect(heart, isNotNull);
      final outline = font.outlineOf(heart!)!;
      expect(outline.isEmpty, isFalse);
      _expectWellFormed(
        outline.toPathData(scale: 24 / font.unitsPerEm, dy: 24),
      );
    });

    test('bounds match the glyph headers', () {
      if (font == null) return markTestSkipped('CupertinoIcons.ttf not found');
      expect(_checkBoxes(font), greaterThan(500));
    });

    test('every glyph reads', () {
      if (font == null) return markTestSkipped('CupertinoIcons.ttf not found');
      expect(_unreadable(font), 0);
    });
  });

  group('Font Awesome (CFF)', () {
    final fonts = _fontAwesome();
    test('every glyph of every font reads', () {
      if (fonts.isEmpty) {
        return markTestSkipped('font_awesome_flutter not in the pub cache');
      }
      for (final (name, bytes) in fonts) {
        final font = FontFile.parse(bytes);
        expect(font, isNotNull, reason: name);
        expect(_unreadable(font!), 0, reason: name);
      }
    });
  });

  group('path data', () {
    test('rounds to two decimals, flips y and drops trailing zeros', () {
      final bytes = _materialIcons();
      if (bytes == null) {
        return markTestSkipped('MaterialIcons-Regular.otf not found');
      }
      final font = FontFile.parse(bytes)!;
      final outline = font.outlineOf(font.glyphOf(0xE047)!)!;
      final path = outline.toPathData(scale: 1, dx: 0, dy: 0);
      // With scale 1 every number is a whole font unit, y negated.
      expect(RegExp(r'\.').hasMatch(path), isFalse, reason: path);
      final first = RegExp(r'^M(-?\d+) (-?\d+)').firstMatch(path)!;
      expect(double.parse(first.group(1)!), outline.coordinates[0]);
      expect(double.parse(first.group(2)!), -outline.coordinates[1]);
      final scaled = outline.toPathData(scale: 1 / 3, dx: 0.5, dy: 10);
      expect(RegExp(r'\.\d{3}').hasMatch(scaled), isFalse);
      expect(RegExp(r'\.\d*0[ A-Z]').hasMatch(scaled), isFalse);
    });
  });

  group('hostile bytes', () {
    final sources = <Uint8List>[
      ?_materialIcons(),
      ?_roboto(),
      ?_cupertinoIcons(),
    ];

    void readEverything(Uint8List bytes) {
      final font = FontFile.parse(bytes);
      if (font == null) return;
      font.glyphOf(0xE047);
      font.glyphOf(0x41);
      font.glyphOf(0xF442);
      final count = min(font.glyphCount, 300);
      for (var glyph = 0; glyph < count; glyph++) {
        font.advanceOf(glyph);
        font.outlineOf(glyph)?.toPathData(scale: 0.1);
      }
    }

    test('random bytes give null', () {
      final random = Random(7);
      for (var i = 0; i < 200; i++) {
        final bytes = Uint8List.fromList(
          List.generate(random.nextInt(4096), (_) => random.nextInt(256)),
        );
        expect(() => readEverything(bytes), returnsNormally);
      }
      expect(FontFile.parse(Uint8List(0)), isNull);
      expect(FontFile.parse(Uint8List.fromList([0, 1, 0, 0])), isNull);
      expect(
        FontFile.parse(Uint8List.fromList(utf8.encode('wOFF0000'))),
        isNull,
      );
    });

    test('truncated fonts never throw', () {
      if (sources.isEmpty) return markTestSkipped('no fonts found');
      final random = Random(42);
      for (final source in sources) {
        for (var i = 0; i < 50; i++) {
          final cut = Uint8List.sublistView(
            source,
            0,
            random.nextInt(source.length),
          );
          expect(() => readEverything(cut), returnsNormally);
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('flipped bytes never throw', () {
      if (sources.isEmpty) return markTestSkipped('no fonts found');
      final random = Random(1234);
      for (final source in sources) {
        for (var i = 0; i < 30; i++) {
          final copy = Uint8List.fromList(source);
          for (var k = 0; k < 200; k++) {
            copy[random.nextInt(copy.length)] = random.nextInt(256);
          }
          // Flip some bytes in the first kilobyte too, where the table directory and headers are.
          for (var k = 0; k < 4; k++) {
            copy[random.nextInt(min(1024, copy.length))] ^=
                1 << random.nextInt(8);
          }
          expect(() => readEverything(copy), returnsNormally);
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  test('cost of parsing Material Icons and reading 200 glyphs', () {
    final bytes = _materialIcons();
    if (bytes == null) {
      return markTestSkipped('MaterialIcons-Regular.otf not found');
    }
    // Warm up once, then measure a fresh font.
    FontFile.parse(bytes)!.outlineOf(1);
    final parse = Stopwatch()..start();
    final font = FontFile.parse(bytes)!;
    parse.stop();
    final read = Stopwatch()..start();
    var verbs = 0;
    for (var glyph = 1; glyph <= 200; glyph++) {
      final outline = font.outlineOf(glyph)!;
      verbs += outline.toPathData(scale: 24 / 512, dy: 24).length;
    }
    read.stop();
    // ignore: avoid_print
    print(
      'Material Icons: parse ${parse.elapsedMicroseconds} µs, '
      '200 outlines with path data ${read.elapsedMicroseconds} µs ($verbs characters)',
    );
  });
}
