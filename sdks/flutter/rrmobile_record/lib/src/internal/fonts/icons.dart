import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../drawing/affine.dart';
import '../../options.dart';
import 'font_file.dart';
import '../text/icon_text.dart';

/// Loads an asset of the app by its key. Null when there is none.
typedef AssetLoader = Future<ByteData?> Function(String key);

/// What is known about one font family.
class _Family {
  /// The font files of the family that could be read. Empty when none could.
  List<FontFile> files = const <FontFile>[];
  bool loaded = false;
}

/// What an icon is recorded with.
class IconPicture {
  const IconPicture({this.vector, this.src, this.waiting = false});

  /// The outlines of its letters (feature spec 011, rule 34).
  final Map<String, Object?>? vector;

  /// Its pixels in a `data:` URL (feature spec 011, rule 36).
  final String? src;

  /// True while its font or its picture is still being loaded: the icon is read again when
  /// that is done.
  final bool waiting;

  static const IconPicture none = IconPicture();
  static const IconPicture later = IconPicture(waiting: true);
}

/// Turns the letters of an icon font into a picture: their outlines, read from the font file,
/// or their pixels where the outline cannot be read (decision 0035).
///
/// Fonts are read once in a process (feature spec 011, rule 33), so what is known about them
/// is kept in static state.
class IconFonts {
  IconFonts({AssetLoader? loadAsset}) : _loadAsset = loadAsset ?? _fromBundle;

  final AssetLoader _loadAsset;

  /// Called when a font or a picture that a reading asked for is there.
  void Function()? onReady;

  static final Map<String, _Family> _families = <String, _Family>{};
  static Future<Map<String, List<String>>>? _manifest;

  /// The pictures of icons whose outline could not be read, by their look. An empty string
  /// stands for one that cannot be made.
  static final Map<String, String> _pixels = <String, String>{};
  static final Set<String> _drawing = <String>{};

  /// Forgets every font and picture. For tests.
  static void reset() {
    _families.clear();
    _manifest = null;
    _pixels.clear();
    _drawing.clear();
  }

  static Future<ByteData?> _fromBundle(String key) async {
    try {
      return await rootBundle.load(key);
    } catch (_) {
      return null;
    }
  }

  /// The picture of [icon], whose paragraph has the size [box]. [pixelsAllowed] is false for an
  /// icon that is masked. [options] holds the limits of both, and [density] is the pixel
  /// fallback's.
  IconPicture picture(
    IconText icon,
    ui.Size box, {
    required bool pixelsAllowed,
    required RecordOptions options,
    required double density,
  }) {
    final int inlineIconSize = options.inlineIconSize;
    bool waiting = false;
    bool readable = true;
    final List<Object?> paths = <Object?>[];
    int length = 0;
    for (final IconLetter letter in icon.letters) {
      final String? family = letter.family;
      if (family == null) {
        readable = false;
        break;
      }
      final _Family? known = _families[family];
      if (known == null || !known.loaded) {
        if (known == null) {
          _load(family);
        }
        waiting = true;
        continue;
      }
      String? data;
      for (final FontFile file in known.files) {
        final int? glyph = file.glyphOf(letter.codePoint);
        if (glyph == null) {
          continue;
        }
        // A variable font drawn away from its default has another outline than the file's.
        if (file.isVariable && icon.variations) {
          break;
        }
        final GlyphOutline? outline = file.outlineOf(glyph);
        if (outline != null) {
          data = outline.isEmpty
              ? ''
              : outline.toPathData(
                  scale: letter.fontSize / file.unitsPerEm,
                  dx: letter.x,
                  dy: letter.baseline,
                );
        }
        break;
      }
      if (data == null) {
        readable = false;
        break;
      }
      if (data.isNotEmpty) {
        length += data.length;
        paths.add(<String, Object?>{
          'type': 'path',
          'd': data,
          'fill': letter.color,
        });
      }
    }
    if (waiting) {
      return IconPicture.later;
    }
    if (readable && length <= options.maxDrawingLength) {
      final String color = icon.letters.first.color;
      final bool oneColor = icon.letters.every(
        (IconLetter letter) => letter.color == color,
      );
      return IconPicture(
        vector: <String, Object?>{
          'width': tidy2(box.width),
          'height': tidy2(box.height),
          if (oneColor) 'tint': color,
          'children': paths,
        },
      );
    }
    if (!pixelsAllowed || inlineIconSize <= 0 || !icon.plain) {
      return IconPicture.none;
    }
    if (box.width > inlineIconSize || box.height > inlineIconSize) {
      return IconPicture.none;
    }
    final String key = '${icon.key}@$density';
    final String? made = _pixels[key];
    if (made != null) {
      return made.isEmpty ? IconPicture.none : IconPicture(src: made);
    }
    if (_drawing.add(key)) {
      unawaited(_draw(icon, key, options, density));
    }
    return IconPicture.later;
  }

  void _ready() {
    final void Function()? callback = onReady;
    if (callback != null) {
      callback();
    }
  }

  Future<void> _load(String family) async {
    final _Family state = _families[family] = _Family();
    try {
      final Map<String, List<String>> manifest = await (_manifest ??=
          _readManifest());
      final List<FontFile> files = <FontFile>[];
      for (final String asset in manifest[family] ?? const <String>[]) {
        final ByteData? data = await _loadAsset(asset);
        if (data == null) {
          continue;
        }
        final FontFile? file = FontFile.parse(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        if (file != null) {
          files.add(file);
        }
      }
      state.files = files;
    } catch (_) {
      // A font that cannot be loaded is one whose outline cannot be read.
    }
    state.loaded = true;
    _ready();
  }

  /// The font files of each family, as the app's font manifest lists them.
  Future<Map<String, List<String>>> _readManifest() async {
    final Map<String, List<String>> families = <String, List<String>>{};
    try {
      final ByteData? data = await _loadAsset('FontManifest.json');
      if (data == null) {
        return families;
      }
      final Object? json = jsonDecode(
        utf8.decode(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        ),
      );
      if (json is List<Object?>) {
        for (final Object? entry in json) {
          if (entry is! Map<String, Object?>) {
            continue;
          }
          final Object? family = entry['family'];
          final Object? fonts = entry['fonts'];
          if (family is! String || fonts is! List<Object?>) {
            continue;
          }
          final List<String> assets = families[family] ??= <String>[];
          for (final Object? font in fonts) {
            if (font is Map<String, Object?>) {
              final Object? asset = font['asset'];
              if (asset is String) {
                assets.add(asset);
              }
            }
          }
        }
      }
    } catch (_) {
      // No manifest: no font can be read.
    }
    return families;
  }

  /// Draws the letters of one icon, and nothing else, into a picture of its own (feature spec
  /// 011, rule 36).
  Future<void> _draw(
    IconText icon,
    String key,
    RecordOptions options,
    double density,
  ) async {
    String url = '';
    try {
      final TextPainter painter = TextPainter(
        text: icon.span,
        textDirection: icon.direction,
        textScaler: icon.scaler,
      )..layout();
      final double width = painter.width;
      final double height = painter.height;
      if (width > 0 &&
          height > 0 &&
          width <= options.inlineIconSize &&
          height <= options.inlineIconSize) {
        final ui.PictureRecorder recorder = ui.PictureRecorder();
        final ui.Canvas canvas = ui.Canvas(recorder);
        canvas.scale(density);
        painter.paint(canvas, ui.Offset.zero);
        final ui.Picture picture = recorder.endRecording();
        final ui.Image image = await picture.toImage(
          (width * density).ceil(),
          (height * density).ceil(),
        );
        picture.dispose();
        final ByteData? png = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        image.dispose();
        if (png != null) {
          final String made =
              'data:image/png;base64,${base64Encode(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes))}';
          // A larger picture is left out (feature spec 011, rule 36).
          if (made.length <= options.maxInlineIconLength) {
            url = made;
          }
        }
      }
      painter.dispose();
    } catch (_) {
      // An icon that cannot be drawn is recorded with no picture.
    }
    _pixels[key] = url;
    _drawing.remove(key);
    _ready();
  }
}
