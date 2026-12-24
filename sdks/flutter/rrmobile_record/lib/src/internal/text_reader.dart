import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show TextInputAction, TextInputType;
import 'package:flutter/widgets.dart' show EditableTextState;

import '../options.dart';
import 'affine.dart';
import 'drawing.dart';
import 'wireframe.dart';

/// The blur of a shadow as the wireframe format wants it, twice the standard deviation, from
/// the blur radius Flutter has (specs/format/wireframes.md, Shadows, rule 4).
double shadowBlur(double blurRadius) =>
    blurRadius > 0 ? 2 * (blurRadius * 0.57735 + 0.5) : 0;

/// How one run of letters looks, with every property worked out.
class _Look {
  _Look(TextStyle? style, TextScaler scaler) {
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
  bool sameLines(_Look other) =>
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
  Map<String, Object?> differences(_Look base, {required bool lines}) {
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

/// One run of letters of a paragraph that share a style.
class _Run {
  _Run(this.start, this.end, this.look, this.link);

  final int start;
  int end;
  final _Look look;
  final bool link;
}

/// The letters of a paragraph and how each part of them looks.
class _Letters {
  _Letters(InlineSpan span, this.scaler) {
    _walk(span, null);
  }

  final TextScaler scaler;
  final StringBuffer _text = StringBuffer();
  final List<_Run> runs = <_Run>[];
  final List<PlaceholderSpan> placeholders = <PlaceholderSpan>[];
  final List<int> placeholderOffsets = <int>[];
  final Map<TextStyle?, _Look> _looks = <TextStyle?, _Look>{};
  int _length = 0;

  String get text => _text.toString();

  void _walk(InlineSpan span, TextStyle? inherited) {
    if (span is TextSpan) {
      final TextStyle? own = span.style;
      final TextStyle? style = own == null
          ? inherited
          : (inherited?.merge(own) ?? own);
      final String? text = span.text;
      if (text != null && text.isNotEmpty) {
        _add(text, style, span.recognizer != null);
      }
      final List<InlineSpan>? children = span.children;
      if (children != null) {
        for (final InlineSpan child in children) {
          _walk(child, style);
        }
      }
    } else if (span is PlaceholderSpan) {
      placeholders.add(span);
      placeholderOffsets.add(_length);
      _add(
        '￼',
        span.style == null
            ? inherited
            : (inherited?.merge(span.style) ?? span.style),
        false,
      );
    }
  }

  void _add(String text, TextStyle? style, bool link) {
    final _Look look = _looks[style] ??= _Look(style, scaler);
    final int start = _length;
    _text.write(text);
    _length += text.length;
    final _Run? last = runs.isEmpty ? null : runs.last;
    if (last != null && identical(last.look, look) && last.link == link) {
      last.end = _length;
    } else {
      runs.add(_Run(start, _length, look, link));
    }
  }
}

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

/// What reading a paragraph gives: a text, or an icon.
class ParagraphReading {
  ParagraphReading.text(
    this.style,
    this.text,
    this.lineBreaks,
    this.spans,
    this.placeholders,
    this.offsets,
  ) : icon = null;

  ParagraphReading.icon(IconText this.icon)
    : style = const <String, Object?>{},
      text = '',
      lineBreaks = null,
      spans = null,
      placeholders = const <PlaceholderSpan>[],
      offsets = const <int>[];

  final Map<String, Object?> style;
  final String text;
  final List<int>? lineBreaks;
  final List<Map<String, Object?>>? spans;
  final List<PlaceholderSpan> placeholders;

  /// Where each placeholder's character is in [text].
  final List<int> offsets;
  final IconText? icon;
}

/// What is kept of a paragraph between readings: finding its lines asks the engine several
/// times, and a paragraph that did not change has the lines it had.
class _Kept {
  _Kept(this.span, this.size, this.scaler, this.reading);

  final InlineSpan span;
  final ui.Size size;
  final TextScaler scaler;
  final ParagraphReading reading;
}

/// Reads paragraphs and text fields from their render objects (feature spec 011, rules 25 to
/// 40).
class TextReader {
  final Expando<_Kept> _kept = Expando<_Kept>('rrmobile paragraph');

  /// What [paragraph] shows.
  ParagraphReading read(RenderParagraph paragraph) {
    final InlineSpan span = paragraph.text;
    final _Kept? kept = _kept[paragraph];
    if (kept != null &&
        identical(kept.span, span) &&
        kept.size == paragraph.size &&
        kept.scaler == paragraph.textScaler) {
      return kept.reading;
    }
    final ParagraphReading reading = _read(paragraph, span);
    _kept[paragraph] = _Kept(
      span,
      paragraph.size,
      paragraph.textScaler,
      reading,
    );
    return reading;
  }

  ParagraphReading _read(RenderParagraph paragraph, InlineSpan span) {
    final _Letters letters = _Letters(span, paragraph.textScaler);
    final String text = letters.text;
    final IconText? icon = _icon(paragraph, letters, text, span);
    if (icon != null) {
      return ParagraphReading.icon(icon);
    }
    final List<_Run> runs = letters.runs;
    final _Look base = runs.isEmpty
        ? _Look(span.style, paragraph.textScaler)
        : runs.first.look;
    bool lines = true;
    for (final _Run run in runs) {
      if (!identical(run.look, base) && !run.look.sameLines(base)) {
        lines = false;
        break;
      }
    }
    final Map<String, Object?> style = base.style(lines: lines);
    final String? align = _align(paragraph.textAlign, paragraph.textDirection);
    if (align != null) {
      style['textAlign'] = align;
    }
    // A text that is cut, with an ellipsis or at the edge of its box, is recorded whole and
    // cut by the replay (feature spec 011, rule 28).
    if (paragraph.overflow != TextOverflow.visible) {
      final ui.Size laid = paragraph.textSize;
      if (paragraph.didExceedMaxLines ||
          laid.width > paragraph.size.width + 0.5 ||
          laid.height > paragraph.size.height + 0.5) {
        style['clip'] = true;
      }
    }
    List<Map<String, Object?>>? spans;
    for (final _Run run in runs) {
      final Map<String, Object?> differs = run.look.differences(
        base,
        lines: lines,
      );
      if (differs.isEmpty && !run.link) {
        continue;
      }
      (spans ??= <Map<String, Object?>>[]).add(<String, Object?>{
        'start': run.start,
        'end': run.end,
        if (differs.isNotEmpty) 'style': differs,
        if (run.link) 'link': true,
      });
    }
    double smallest = base.fontSize;
    for (final _Run run in runs) {
      smallest = math.min(smallest, run.look.fontSize);
    }
    return ParagraphReading.text(
      style,
      text,
      _lineBreaks(paragraph, text, smallest),
      spans,
      letters.placeholders,
      letters.placeholderOffsets,
    );
  }

  /// The side the lines are on (feature spec 011, rule 26). Null is the left.
  static String? _align(ui.TextAlign align, ui.TextDirection direction) {
    final bool ltr = direction == ui.TextDirection.ltr;
    switch (align) {
      case ui.TextAlign.left:
        return null;
      case ui.TextAlign.right:
        return 'right';
      case ui.TextAlign.center:
        return 'center';
      case ui.TextAlign.justify:
        return 'justify';
      case ui.TextAlign.start:
        return ltr ? null : 'right';
      case ui.TextAlign.end:
        return ltr ? 'right' : null;
    }
  }

  /// Where each line after the first begins (feature spec 011, rule 27). Flutter does not give
  /// a paragraph's lines, so the paragraph is asked which letter is at the start of each row
  /// of points down its height. Null when the lines cannot be found.
  static List<int>? _lineBreaks(
    RenderParagraph paragraph,
    String text,
    double smallest,
  ) {
    if (text.isEmpty) {
      return const <int>[];
    }
    try {
      final double height = math.min(
        paragraph.textSize.height,
        paragraph.size.height + 1,
      );
      final double width = math.max(
        paragraph.textSize.width,
        paragraph.size.width,
      );
      // No line is lower than half its smallest letters, so no line is stepped over.
      final double step = math.max(2, smallest * 0.5);
      if (height / step > 600) {
        return null;
      }
      final List<int> breaks = <int>[];
      int last = 0;
      for (double y = step / 2; y < height; y += step) {
        final int left = paragraph.getPositionForOffset(ui.Offset(0, y)).offset;
        final int right = paragraph
            .getPositionForOffset(ui.Offset(width, y))
            .offset;
        // A line begins at its left in a text written left to right, and at its right in one
        // written right to left.
        final int start = math.min(left, right);
        if (start > last && start < text.length) {
          breaks.add(start);
          last = start;
        }
      }
      return breaks;
    } catch (_) {
      return null;
    }
  }

  /// The icon [paragraph] is, when all its letters are pictures of an icon font.
  static IconText? _icon(
    RenderParagraph paragraph,
    _Letters letters,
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
      _Look? look;
      for (final _Run run in letters.runs) {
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

  /// Where an inline box sits in its line (specs/format/wireframes.md, Inline content, rule
  /// 3). Null is the baseline.
  static String? verticalAlign(PlaceholderSpan span) {
    switch (span.alignment) {
      case ui.PlaceholderAlignment.baseline:
      case ui.PlaceholderAlignment.aboveBaseline:
        return null;
      case ui.PlaceholderAlignment.belowBaseline:
      case ui.PlaceholderAlignment.top:
        return 'top';
      case ui.PlaceholderAlignment.bottom:
        return 'bottom';
      case ui.PlaceholderAlignment.middle:
        return 'center';
    }
  }

  /// Fills [wireframe] with what a text field shows (feature spec 011, rule 38).
  void editable(
    RenderEditable editable,
    EditableTextState? state,
    Wireframe wireframe,
  ) {
    wireframe.type = WireframeType.input;
    // What was typed, not the dots a password field draws.
    wireframe.value = state?.textEditingValue.text ?? editable.plainText;
    final TextInputType? keyboard = state?.widget.keyboardType;
    final bool password =
        editable.obscureText ||
        (keyboard != null &&
            keyboard.index == TextInputType.visiblePassword.index);
    wireframe.password = password;
    wireframe.inputKind = _kind(
      keyboard,
      state?.widget.textInputAction,
      editable.maxLines,
    );
    wireframe.focused = editable.hasFocus;
    final _Look look = _Look(editable.text?.style, editable.textScaler);
    final Map<String, Object?> style = look.style(lines: true);
    final String? align = _align(editable.textAlign, editable.textDirection);
    if (align != null) {
      style['textAlign'] = align;
    }
    wireframe.style = <String, Object?>{...?wireframe.style, ...style};
  }

  /// The kind of a text field (specs/platforms/flutter.md, Inputs).
  static InputKind _kind(
    TextInputType? keyboard,
    TextInputAction? action,
    int? maxLines,
  ) {
    if (keyboard != null) {
      final int index = keyboard.index;
      if (index == TextInputType.emailAddress.index) {
        return InputKind.email;
      }
      if (index == TextInputType.number.index) {
        return InputKind.number;
      }
      if (index == TextInputType.phone.index) {
        return InputKind.tel;
      }
      if (index == TextInputType.url.index ||
          index == TextInputType.webSearch.index) {
        return InputKind.url;
      }
    }
    if (action == TextInputAction.search) {
      return InputKind.search;
    }
    return maxLines == 1 ? InputKind.text : InputKind.textarea;
  }
}
