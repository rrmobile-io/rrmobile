import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show TextInputAction, TextInputType;
import 'package:flutter/widgets.dart' show EditableTextState;

import '../../options.dart';
import '../tree/wireframe.dart';
import 'field_keys.dart';
import 'icon_text.dart';
import 'letters.dart';
import 'text_look.dart';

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
    final Letters letters = Letters(span, paragraph.textScaler);
    final String text = letters.text;
    final IconText? icon = iconOf(paragraph, letters, text, span);
    if (icon != null) {
      return ParagraphReading.icon(icon);
    }
    final List<LetterRun> runs = letters.runs;
    final TextLook base = runs.isEmpty
        ? TextLook(span.style, paragraph.textScaler)
        : runs.first.look;
    bool lines = true;
    for (final LetterRun run in runs) {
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
    for (final LetterRun run in runs) {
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
    for (final LetterRun run in runs) {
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
    if (!password) {
      final Map<String, Object?>? keys = FieldKeys.of(
        keyboard,
        state?.widget.textInputAction,
      );
      if (keys != null && keys.isNotEmpty) {
        wireframe.props = <String, Object?>{...?wireframe.props, ...keys};
      }
    }
    wireframe.focused = editable.hasFocus;
    final TextLook look = TextLook(editable.text?.style, editable.textScaler);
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
