import '../../options.dart';
import '../tree/values.dart';
import '../tree/wireframe.dart';
import 'mask_text_rules.dart';

/// The U+FFFC character that stands for an inline box in a text.
const String objectReplacement = '￼';

/// Turns what a reading found into what goes into an event. This is where text and input values
/// are masked and image addresses are changed, so nothing unmasked gets past it
/// (specs/api/privacy.md, Mask and unmask, rule 2). The app's functions are called here.
///
/// A blocked widget never reaches the masker: the reader records it as a placeholder labelled
/// `blocked` and reads nothing inside it (specs/api/privacy.md, Block, rule 1).
class Masker {
  Masker(this._options, this._report)
    : _patterns = maskTextPatternsOf(_options);

  final RecordOptions _options;
  final void Function(Object error) _report;
  final List<RegExp> _patterns;

  /// The node of [wireframe] and of everything inside it.
  Node node(Wireframe wireframe) {
    String type = wireframe.type;
    final Map<String, Object?> props = <String, Object?>{};
    if (type != WireframeType.root) {
      props['x'] = wholeNumbers(wireframe.x);
      props['y'] = wholeNumbers(wireframe.y);
    }
    props['width'] = wholeNumbers(wireframe.width);
    props['height'] = wholeNumbers(wireframe.height);
    final String? identifier = wireframe.identifier;
    if (identifier != null) {
      props['identifier'] = identifier;
    }
    final Map<String, Object?>? style = wireframe.style;
    if (style != null && style.isNotEmpty) {
      props['style'] = wholeNumbers(style);
    }

    final String? text = wireframe.text;
    final String? src = wireframe.src;
    if (type == WireframeType.text && text != null) {
      // Flutter records the whole text of one cut short (feature spec 011, rule 28), so the
      // pattern sees all of it (specs/api/privacy.md, Keywords and patterns, rule 2).
      final bool masked =
          wireframe.mask == MaskScope.always ||
          (wireframe.mask == MaskScope.byDefault &&
              _patterns.any((RegExp pattern) => patternMatches(pattern, text)));
      final String shown = masked ? _maskText(text, wireframe) : text;
      props['text'] = shown;
      if (masked) {
        props['masked'] = true;
      }
      // Offsets into the text mean something only while the masked text has the same length
      // (specs/format/wireframes.md, Masked text, rule 2).
      if (shown.length == text.length) {
        // An empty list is written too: it says the text is on one line.
        final List<int>? lineBreaks = wireframe.lineBreaks;
        if (lineBreaks != null) {
          props['lineBreaks'] = lineBreaks;
        }
        final List<Map<String, Object?>>? spans = wireframe.spans;
        if (spans != null && spans.isNotEmpty) {
          props['spans'] = wholeNumbers(spans);
        }
        // Each box stands on a U+FFFC character, which the built-in mask leaves in place
        // (specs/format/wireframes.md, Masked text, rule 1).
        final List<InlineBox>? boxes = wireframe.inline;
        if (boxes != null &&
            boxes.isNotEmpty &&
            boxes.every(
              (InlineBox box) =>
                  box.offset >= 0 &&
                  box.offset < shown.length &&
                  shown[box.offset] == objectReplacement,
            )) {
          props['inline'] = <Object?>[
            for (final InlineBox box in boxes) _box(box),
          ];
        }
      }
    } else if (type == WireframeType.input) {
      props['inputType'] =
          wireframe.props?['inputType'] ??
          (wireframe.password
              ? 'password'
              : (wireframe.inputKind ?? InputKind.text).key);
      final String value = wireframe.value ?? '';
      // An input is masked unless something said it is not (specs/api/privacy.md, Which
      // control wins, rules 2 and 6): the reader sets the mask of every input.
      final bool masked = wireframe.mask != MaskScope.never;
      props['value'] = masked ? _maskInput(value, wireframe) : value;
      if (masked) {
        props['masked'] = true;
      }
    } else if (type == WireframeType.image && src != null) {
      final String? url;
      final String? Function(String, ViewInfo)? transform =
          _options.transformImageUrlFn;
      if (src.startsWith('data:') || transform == null) {
        // A picture of an icon in a `data:` URL is written as it is, and the function is not
        // called for it (feature spec 011, rule 36).
        url = src;
      } else {
        url = _call<String?>(
          () => transform(src, _info(wireframe, ViewKind.image)),
        );
      }
      if (url != null) {
        props['src'] = url;
      } else {
        // The function kept the address back: a placeholder, and nothing about the image
        // (specs/api/privacy.md, Image URLs, rule 3).
        type = WireframeType.placeholder;
        props['label'] = 'image';
      }
    }
    final Map<String, Object?>? extra = wireframe.props;
    if (extra != null) {
      for (final MapEntry<String, Object?> entry in extra.entries) {
        if (entry.key == 'inputType') {
          continue;
        }
        if (type == WireframeType.placeholder && entry.key == 'fit') {
          continue;
        }
        props[entry.key] = wholeNumbers(entry.value);
      }
    }
    final List<Wireframe>? children = wireframe.children;
    return Node(
      id: wireframe.id,
      type: type,
      props: props,
      children: children == null
          ? const <Node>[]
          : <Node>[for (final Wireframe child in children) node(child)],
      ignored: wireframe.ignored,
      focused: wireframe.focused,
    );
  }

  Map<String, Object?> _box(InlineBox box) => <String, Object?>{
    'offset': box.offset,
    'width': wholeNumbers(box.width),
    'height': wholeNumbers(box.height),
    if (box.verticalAlign != null) 'verticalAlign': box.verticalAlign,
    if (box.children.isNotEmpty)
      'children': <Object?>[
        for (final Wireframe child in box.children) node(child).toMap(),
      ],
  };

  /// `maskTextFn`, or the built-in mask: `*` for every character that is not white space or
  /// the character of an inline box. A function that throws is reported, and the built-in mask
  /// is used: the text must still not get out unmasked.
  String _maskText(String text, Wireframe wireframe) {
    final String Function(String, ViewInfo)? custom = _options.maskTextFn;
    if (custom != null) {
      final String? masked = _call<String>(
        () => custom(text, _info(wireframe, ViewKind.text)),
      );
      if (masked != null) {
        return masked;
      }
    }
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final int unit = text.codeUnitAt(i);
      out.writeCharCode(_isWhitespace(unit) || unit == 0xFFFC ? unit : 0x2A);
    }
    return out.toString();
  }

  /// `maskInputFn`, or the built-in mask: one `*` per character.
  String _maskInput(String value, Wireframe wireframe) {
    final String Function(String, ViewInfo)? custom = _options.maskInputFn;
    if (custom != null) {
      final String? masked = _call<String>(
        () => custom(value, _info(wireframe, ViewKind.input)),
      );
      if (masked != null) {
        return masked;
      }
    }
    return '*' * value.length;
  }

  /// Calls one of the app's functions. One that throws is reported, and gives null.
  T? _call<T>(T Function() function) {
    try {
      return function();
    } catch (error) {
      _report(error);
      return null;
    }
  }

  /// What the app's functions are told about the widget (specs/api/privacy.md, The node passed
  /// to functions).
  ViewInfo _info(Wireframe wireframe, ViewKind kind) => ViewInfo(
    kind: kind,
    inputKind: kind == ViewKind.input && !wireframe.password
        ? wireframe.inputKind
        : null,
    isPassword: wireframe.password,
    identifier: wireframe.identifier ?? wireframe.ownerIdentifier,
  );

  static bool _isWhitespace(int unit) =>
      (unit >= 0x09 && unit <= 0x0D) ||
      (unit >= 0x1C && unit <= 0x20) ||
      unit == 0x85 ||
      unit == 0xA0 ||
      unit == 0x1680 ||
      (unit >= 0x2000 && unit <= 0x200A) ||
      unit == 0x2028 ||
      unit == 0x2029 ||
      unit == 0x202F ||
      unit == 0x205F ||
      unit == 0x3000;
}
