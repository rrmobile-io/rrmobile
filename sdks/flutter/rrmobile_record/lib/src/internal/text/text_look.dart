import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../drawing/affine.dart';
import '../drawing/blur.dart';
import '../drawing/colors.dart';

/// How one run of letters looks, with every property worked out.
class TextLook {
  TextLook(TextStyle? style, TextScaler scaler) {
    final TextStyle s = style ?? const TextStyle();
    final ui.Paint? foreground = s.foreground;
    // Flutter draws a text with no color in white.
    color = colorText(
      foreground?.color ?? s.color ?? const ui.Color(0xffffffff),
    );
    fontSize = scaler.scale(s.fontSize ?? 14);
    weight = _weight(s);
    italic = s.fontStyle == ui.FontStyle.italic;
    family = _family(s.fontFamily);
    rawFamily = s.fontFamily;
    final double? height = s.height;
    lineHeight = height != null && height > 0 ? height * fontSize : null;
    letterSpacing = s.letterSpacing ?? 0;
    final ui.TextDecoration? decoration = s.decoration;
    if (decoration != null) {
      final List<String> lines = <String>[
        if (decoration.contains(ui.TextDecoration.underline)) 'underline',
        if (decoration.contains(ui.TextDecoration.lineThrough)) 'line-through',
      ];
      if (lines.isNotEmpty) {
        this.decoration = lines.join(' ');
        final ui.TextDecorationStyle? how = s.decorationStyle;
        if (how != null && how != ui.TextDecorationStyle.solid) {
          decorationStyle = how.name;
        }
        final ui.Color? decorationColor = s.decorationColor;
        if (decorationColor != null) {
          this.decorationColor = colorText(decorationColor);
        }
        final double? thickness = s.decorationThickness;
        if (thickness != null && thickness != 1) {
          // Flutter has the thickness as a multiple of the font's own, which it does not
          // give. Most fonts draw the line about a sixteenth of their size thick.
          decorationThickness = round2(thickness * fontSize / 16);
        }
      }
    }
    final List<ui.Shadow>? shadows = s.shadows;
    if (shadows != null && shadows.isNotEmpty) {
      final ui.Shadow first = shadows.first;
      shadow = <String, Object?>{
        'color': colorText(first.color),
        if (first.offset.dx != 0) 'offsetX': tidy(first.offset.dx),
        if (first.offset.dy != 0) 'offsetY': tidy(first.offset.dy),
        'blur': tidy(shadowBlur(first.blurRadius)),
      };
      shadowKey = shadow.toString();
    }
    final ui.Color? background = s.background?.color ?? s.backgroundColor;
    if (background != null && !isClear(background)) {
      this.background = colorText(background);
    }
    plain =
        foreground == null &&
        s.background == null &&
        (shadows == null || shadows.isEmpty) &&
        this.decoration == null;
    variations = s.fontVariations != null && s.fontVariations!.isNotEmpty;
  }

  late final String color;
  late final double fontSize;
  late final int weight;
  late final bool italic;

  /// The family as it is recorded. Null is `sans-serif`.
  late final String? family;

  /// The family as the style has it, for finding the font file.
  late final String? rawFamily;
  late final double? lineHeight;
  late final double letterSpacing;
  String? decoration;
  String? decorationStyle;
  String? decorationColor;
  double? decorationThickness;
  Map<String, Object?>? shadow;
  String? shadowKey;
  String? background;

  /// True when the letters have one color and nothing else: no shadow, no line, no paint of
  /// their own.
  late final bool plain;

  /// True when the style sets an axis of a variable font.
  late final bool variations;

  static int _weight(TextStyle style) {
    final List<ui.FontVariation>? variations = style.fontVariations;
    if (variations != null) {
      for (final ui.FontVariation variation in variations) {
        if (variation.axis == 'wght') {
          return variation.value.round().clamp(1, 1000);
        }
      }
    }
    return style.fontWeight?.value ?? 400;
  }

  /// The family of a style as it is recorded (specs/platforms/flutter.md, Fonts, rule 1).
  static String? _family(String? family) {
    if (family == null || family.isEmpty) {
      return null;
    }
    String name = family;
    if (name.startsWith('packages/')) {
      final int slash = name.indexOf('/', 9);
      if (slash > 0 && slash < name.length - 1) {
        name = name.substring(slash + 1);
      }
    }
    if (name.startsWith('.') ||
        name.startsWith('CupertinoSystem') ||
        name == 'sans-serif') {
      return null;
    }
    return name;
  }

  /// The properties a span cannot take away once the whole text has them
  /// (specs/format/wireframes.md, Spans, rule 3).
  bool sameLines(TextLook other) =>
      decoration == other.decoration &&
      decorationStyle == other.decorationStyle &&
      decorationColor == other.decorationColor &&
      decorationThickness == other.decorationThickness &&
      italic == other.italic &&
      letterSpacing == other.letterSpacing &&
      shadowKey == other.shadowKey;

  void _lines(Map<String, Object?> into) {
    if (italic) {
      into['fontStyle'] = 'italic';
    }
    if (letterSpacing != 0) {
      into['letterSpacing'] = tidy2(letterSpacing);
    }
    if (decoration != null) {
      into['textDecoration'] = decoration;
      if (decorationStyle != null) {
        into['textDecorationStyle'] = decorationStyle;
      }
      if (decorationColor != null) {
        into['textDecorationColor'] = decorationColor;
      }
      if (decorationThickness != null) {
        into['textDecorationThickness'] = tidy2(decorationThickness!);
      }
    }
    if (shadow != null) {
      into['textShadow'] = shadow;
    }
  }

  /// The style of a whole text. [lines] is false when some part of the text does not share the
  /// lines, slant, spacing and shadow of this look; each part then gets them in a span.
  Map<String, Object?> style({required bool lines}) {
    final Map<String, Object?> map = <String, Object?>{
      'color': color,
      'fontSize': tidy2(fontSize),
      if (weight != 400) 'fontWeight': weight,
      if (family != null) 'fontFamily': family,
      if (lineHeight != null) 'lineHeight': tidy2(lineHeight!),
    };
    if (lines) {
      _lines(map);
    }
    return map;
  }

  /// What a span must say for letters that look like this inside a text that looks like
  /// [base]. [lines] is whether the whole text's style carries the lines.
  Map<String, Object?> differences(TextLook base, {required bool lines}) {
    final Map<String, Object?> map = <String, Object?>{
      if (color != base.color) 'color': color,
      if (fontSize != base.fontSize) 'fontSize': tidy2(fontSize),
      if (weight != base.weight) 'fontWeight': weight,
      if (family != base.family) 'fontFamily': family ?? 'sans-serif',
      if (lineHeight != base.lineHeight && lineHeight != null)
        'lineHeight': tidy2(lineHeight!),
      if (background != null) 'backgroundColor': background,
    };
    if (!lines) {
      _lines(map);
    }
    return map;
  }
}
