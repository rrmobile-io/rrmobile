import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'letters.dart';
import 'text_look.dart';

/// True for a code point of one of Unicode's private use areas, where icon fonts keep their
/// pictures (feature spec 011, rule 32).
bool isPrivateUse(int codePoint) =>
    (codePoint >= 0xE000 && codePoint <= 0xF8FF) ||
    (codePoint >= 0xF0000 && codePoint <= 0xFFFFD) ||
    (codePoint >= 0x100000 && codePoint <= 0x10FFFD);

/// One letter of an icon: which glyph of which font, and where the paragraph drew it.
class IconLetter {
  IconLetter({
    required this.codePoint,
    required this.family,
    required this.fontSize,
    required this.color,
    required this.x,
    required this.baseline,
  });

  final int codePoint;

  /// The family as the style names it, which is how the font manifest names it.
  final String? family;
  final double fontSize;
  final String color;

  /// Where the letter's origin is in the paragraph's box.
  final double x;
  final double baseline;
}

/// A paragraph that is an icon: every letter is a picture of an icon font.
class IconText {
  IconText({
    required this.letters,
    required this.text,
    required this.plain,
    required this.variations,
    required this.span,
    required this.direction,
    required this.scaler,
  });

  final List<IconLetter> letters;
  final String text;

  /// True when every letter has one color and no shadow, line or paint of its own, which the
  /// pixel fallback needs (feature spec 011, rule 36).
  final bool plain;

  /// True when a letter is drawn with a font variation, which the outline cannot show.
  final bool variations;

  /// What the paragraph draws, for the pixel fallback.
  final InlineSpan span;
  final ui.TextDirection direction;
  final TextScaler scaler;

  /// One name for everything that decides how the icon looks.
  String get key {
    final StringBuffer buffer = StringBuffer(text);
    for (final IconLetter letter in letters) {
      buffer
        ..write('|')
        ..write(letter.family)
        ..write('|')
        ..write(letter.fontSize)
        ..write('|')
        ..write(letter.color);
    }
    return buffer.toString();
  }
}

/// The icon [paragraph] is, when all its letters are pictures of an icon font.
IconText? iconOf(
  RenderParagraph paragraph,
  Letters letters,
  String text,
  InlineSpan span,
) {
  if (text.isEmpty || text.length > 16 || letters.placeholders.isNotEmpty) {
    return null;
  }
  // The first unit decides for nearly every text, without looking at the rest.
  final int first = text.codeUnitAt(0);
  if (first < 0xD800 || (first > 0xF8FF)) {
    return null;
  }
  for (final int rune in text.runes) {
    if (!isPrivateUse(rune)) {
      return null;
    }
  }
  double baseline;
  try {
    // ignore: invalid_use_of_protected_member
    baseline = paragraph.computeDistanceToActualBaseline(
      ui.TextBaseline.alphabetic,
    );
  } catch (_) {
    return null;
  }
  final List<IconLetter> found = <IconLetter>[];
  bool plain = true;
  bool variations = false;
  int offset = 0;
  for (final int rune in text.runes) {
    final int length = rune > 0xFFFF ? 2 : 1;
    TextLook? look;
    for (final LetterRun run in letters.runs) {
      if (offset >= run.start && offset < run.end) {
        look = run.look;
        break;
      }
    }
    if (look == null) {
      return null;
    }
    double x = 0;
    try {
      final List<ui.TextBox> boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: offset, extentOffset: offset + length),
      );
      if (boxes.isNotEmpty) {
        x = boxes.first.left;
      }
    } catch (_) {
      return null;
    }
    plain =
        plain &&
        look.plain &&
        (found.isEmpty || found.first.color == look.color);
    variations = variations || look.variations;
    found.add(
      IconLetter(
        codePoint: rune,
        family: look.rawFamily,
        fontSize: look.fontSize,
        color: look.color,
        x: x,
        baseline: baseline,
      ),
    );
    offset += length;
  }
  return IconText(
    letters: found,
    text: text,
    plain: plain,
    variations: variations,
    span: span,
    direction: paragraph.textDirection,
    scaler: paragraph.textScaler,
  );
}
