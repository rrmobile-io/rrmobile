import 'package:flutter/rendering.dart';

import 'text_look.dart';

/// One run of letters of a paragraph that share a style.
class LetterRun {
  LetterRun(this.start, this.end, this.look, this.link);

  final int start;
  int end;
  final TextLook look;
  final bool link;
}

/// The letters of a paragraph and how each part of them looks.
class Letters {
  Letters(InlineSpan span, this.scaler) {
    _walk(span, null);
  }

  final TextScaler scaler;
  final StringBuffer _text = StringBuffer();
  final List<LetterRun> runs = <LetterRun>[];
  final List<PlaceholderSpan> placeholders = <PlaceholderSpan>[];
  final List<int> placeholderOffsets = <int>[];
  final Map<TextStyle?, TextLook> _looks = <TextStyle?, TextLook>{};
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
    final TextLook look = _looks[style] ??= TextLook(style, scaler);
    final int start = _length;
    _text.write(text);
    _length += text.length;
    final LetterRun? last = runs.isEmpty ? null : runs.last;
    if (last != null && identical(last.look, look) && last.link == link) {
      last.end = _length;
    } else {
      runs.add(LetterRun(start, _length, look, link));
    }
  }
}
