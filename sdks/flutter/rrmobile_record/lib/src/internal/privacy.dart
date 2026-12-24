import '../options.dart';
import 'wireframe.dart';

/// The built-in list of `maskTextKeywords` (specs/api/privacy.md, Built-in keywords).
const List<String> builtInMaskTextKeywords = <String>[
  'password',
  'passwd',
  'pwd',
  'passcode',
  'pin',
  'secret',
  'token',
  'otp',
  'cvv',
  'cvc',
  'card',
  'iban',
  'ssn',
  'email',
  'phone',
  'address',
  'birth',
  'dob',
  'account',
  'balance',
];

final RegExp _emailPattern = RegExp(
  r'[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+',
);
final RegExp _emailDomain = RegExp(r'[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+');

/// Whether [pattern] finds something in [text].
///
/// The built-in email pattern is answered without running it: on a long text with no address
/// in it, such as a token or a line of data, it tries every start against every end, and a
/// text of 20,000 characters holds the app for seconds on every reading. The answer is the
/// same: an `@` with a character of the name before it and a domain after it.
bool patternMatches(RegExp pattern, String text) {
  if (!identical(pattern, _emailPattern)) {
    return pattern.hasMatch(text);
  }
  int at = text.indexOf('@');
  while (at >= 0) {
    if (at > 0 &&
        _inEmailName(text.codeUnitAt(at - 1)) &&
        _emailDomain.matchAsPrefix(text, at + 1) != null) {
      return true;
    }
    at = text.indexOf('@', at + 1);
  }
  return false;
}

/// One of `A-Z a-z 0-9 . _ % + -`.
bool _inEmailName(int unit) =>
    (unit >= 0x41 && unit <= 0x5a) ||
    (unit >= 0x61 && unit <= 0x7a) ||
    (unit >= 0x30 && unit <= 0x39) ||
    unit == 0x2e ||
    unit == 0x5f ||
    unit == 0x25 ||
    unit == 0x2b ||
    unit == 0x2d;

/// The built-in list of `maskTextPatterns`: email addresses, payment card numbers and phone
/// numbers (specs/api/privacy.md, Built-in patterns).
final List<RegExp> builtInMaskTextPatterns = List<RegExp>.unmodifiable(<RegExp>[
  _emailPattern,
  RegExp(r'\b\d(?:[ -]?\d){12,18}\b'),
  RegExp(r'\+?\(?\d(?:[ ()-]{0,2}\d){6,14}(?!\d)'),
]);

/// The keywords the options give. A list that is not set, where the options allow that, is the
/// built-in list; an empty list turns keywords off (specs/api/privacy.md, Keywords and
/// patterns, rule 4).
List<String> maskTextKeywordsOf(RecordOptions options) {
  final Object? given = _given(options.maskTextKeywords);
  return given is List<String> ? given : builtInMaskTextKeywords;
}

/// The patterns the options give, with the same rule as [maskTextKeywordsOf].
List<RegExp> maskTextPatternsOf(RecordOptions options) {
  final Object? given = _given(options.maskTextPatterns);
  return given is List<RegExp> ? given : builtInMaskTextPatterns;
}

/// An option as a value that may be missing, so a property that may be null and one that may
/// not are read the same way.
Object? _given(Object? value) => value;

/// The privacy rules that depend on a widget's identifier: the three selectors and the keywords.
/// The answer for an identifier never changes during a recording, so it is worked out once.
///
/// The methods [blocks], [ownScope], [scopeOf], [textScope] and [inputScope] are the order of
/// specs/api/privacy.md, Which control wins, for the reader that walks the UI and sets
/// [Wireframe.mask]. [Masker] then applies what the reader decided.
class PrivacyRules {
  PrivacyRules(RecordOptions options, void Function(Object error) report)
    : _block = _matchers(options.blockSelector, 'blockSelector', report),
      _ignore = _matchers(options.ignoreSelector, 'ignoreSelector', report),
      _mask = _matchers(options.maskTextSelector, 'maskTextSelector', report),
      _keywords = <String>{
        for (final String keyword in maskTextKeywordsOf(options))
          keyword.toLowerCase(),
      },
      _maskAllInputs = options.maskAllInputs,
      _maskedKinds = <InputKind>{
        for (final MapEntry<InputKind, bool> entry
            in options.maskInputOptions.entries)
          if (entry.value) entry.key,
      };

  /// The identifier matches `blockSelector`.
  static const int block = 1;

  /// The identifier matches `ignoreSelector`.
  static const int ignore = 2;

  /// The identifier matches `maskTextSelector`.
  static const int mask = 4;

  /// A word of the identifier is one of `maskTextKeywords`.
  static const int keyword = 8;

  final List<Object> _block;
  final List<Object> _ignore;
  final List<Object> _mask;
  final Set<String> _keywords;
  final bool _maskAllInputs;
  final Set<InputKind> _maskedKinds;
  final Map<String, int> _known = <String, int>{};

  /// Which of [block], [ignore], [mask] and [keyword] hold for a widget with this identifier.
  /// A widget with no identifier matches no selector (specs/api/privacy.md, Selectors, rule 3).
  int flags(String? identifier) {
    if (identifier == null) {
      return 0;
    }
    return _known.putIfAbsent(identifier, () {
      int flags = 0;
      if (_matches(_block, identifier)) {
        flags |= block;
      }
      if (_matches(_ignore, identifier)) {
        flags |= ignore;
      }
      if (_matches(_mask, identifier)) {
        flags |= mask;
      }
      if (_keywords.isNotEmpty && words(identifier).any(_keywords.contains)) {
        flags |= keyword;
      }
      return flags;
    });
  }

  /// Whether the options mask an input of this kind that no marker or selector decides for
  /// (specs/api/privacy.md, Which control wins, rule 6).
  bool masksInput(InputKind? kind) =>
      _maskAllInputs || (kind != null && _maskedKinds.contains(kind));

  /// Whether a widget is blocked by its own marker or by `blockSelector`. Block wins over every
  /// other control (specs/api/privacy.md, Which control wins, rule 1); a widget inside a blocked
  /// one is never read.
  static bool blocks(int flags, {bool marker = false}) =>
      marker || flags & block != 0;

  /// Whether changes to an input are not recorded, by its own marker or by `ignoreSelector`.
  /// Ignore has no effect on a widget that is no input (specs/api/privacy.md, Ignore, rule 1).
  static bool ignores(
    int flags, {
    required bool isInput,
    bool marker = false,
  }) => isInput && (marker || flags & ignore != 0);

  /// What a widget itself says about masking: its marker first, then `maskTextSelector` or a
  /// mark of the toolkit (specs/api/privacy.md, Which control wins, rules 3 and 4).
  static MaskScope ownScope({
    bool maskMarker = false,
    bool unmaskMarker = false,
    int flags = 0,
    bool sensitive = false,
  }) {
    if (maskMarker) {
      return MaskScope.always;
    }
    if (unmaskMarker) {
      return MaskScope.never;
    }
    if (flags & mask != 0 || sensitive) {
      return MaskScope.always;
    }
    return MaskScope.byDefault;
  }

  /// What holds for a widget and the widgets inside it: its own scope, or else the nearest one
  /// around it (specs/api/privacy.md, Which control wins, rule 5).
  static MaskScope scopeOf(MaskScope own, MaskScope around) =>
      own != MaskScope.byDefault ? own : around;

  /// The mask of a text outside inputs whose widget has [flags] and stands in [scope]: the
  /// scope, or else a keyword. A pattern is matched by [Masker], against the text itself
  /// (specs/api/privacy.md, Which control wins, rule 7).
  static MaskScope textScope(MaskScope scope, int flags) {
    if (scope != MaskScope.byDefault) {
      return scope;
    }
    return flags & keyword != 0 ? MaskScope.always : MaskScope.byDefault;
  }

  /// The mask of an input. A password input is masked unless an unmask marker is on the input
  /// itself (specs/api/privacy.md, Password inputs, and Which control wins, rule 2); then the
  /// scope decides (rules 3 to 5), and then `maskAllInputs` and `maskInputOptions` (rule 6).
  /// An input is never left at [MaskScope.byDefault].
  MaskScope inputScope({
    required InputKind? kind,
    required bool password,
    required MaskScope scope,
    bool maskMarker = false,
    bool unmaskMarker = false,
  }) {
    if (password) {
      return unmaskMarker && !maskMarker ? MaskScope.never : MaskScope.always;
    }
    if (scope != MaskScope.byDefault) {
      return scope;
    }
    return masksInput(kind) ? MaskScope.always : MaskScope.never;
  }

  static bool _matches(List<Object> matchers, String identifier) {
    for (final Object matcher in matchers) {
      if (matcher is String && matcher == identifier) {
        return true;
      }
      if (matcher is RegExp && matcher.hasMatch(identifier)) {
        return true;
      }
    }
    return false;
  }

  /// The strings and regular expressions of a selector. Any other value is reported once and
  /// left out (specs/platforms/flutter.md, Options in Dart).
  static List<Object> _matchers(
    List<Object> list,
    String option,
    void Function(Object error) report,
  ) {
    final List<Object> valid = <Object>[];
    for (final Object matcher in list) {
      if (matcher is String || matcher is RegExp) {
        valid.add(matcher);
      } else {
        report(
          RRMobileError(
            '$option takes String and RegExp values, not ${matcher.runtimeType}',
          ),
        );
      }
    }
    return valid;
  }

  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\p{Nd}', unicode: true);
  static final RegExp _upper = RegExp(r'\p{Lu}', unicode: true);
  static final RegExp _lower = RegExp(r'\p{Ll}', unicode: true);

  /// The words of an identifier, in lower case. A word is a run of letters or a run of digits,
  /// and inside a run of letters a capital after a small letter starts a new word
  /// (specs/api/privacy.md, Words of an identifier).
  static List<String> words(String identifier) {
    final List<String> words = <String>[];
    final StringBuffer word = StringBuffer();
    String previous = ' ';
    void end() {
      if (word.isNotEmpty) {
        words.add(word.toString().toLowerCase());
        word.clear();
      }
    }

    for (final int rune in identifier.runes) {
      final String char = String.fromCharCode(rune);
      if (_letter.hasMatch(char)) {
        if (_digit.hasMatch(previous) ||
            (_upper.hasMatch(char) && _lower.hasMatch(previous))) {
          end();
        }
        word.write(char);
      } else if (_digit.hasMatch(char)) {
        if (_letter.hasMatch(previous)) {
          end();
        }
        word.write(char);
      } else {
        end();
      }
      previous = char;
    }
    end();
    return words;
  }
}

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

/// [value] with every whole `double` in it written as an `int`, so `jsonEncode` writes `12` and
/// not `12.0`, as the other SDKs do. A number that is not finite becomes 0: JSON has no NaN.
/// Maps and lists are copied only when something in them changed.
Object? wholeNumbers(Object? value) {
  if (value is double) {
    if (!value.isFinite) {
      return 0;
    }
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toInt();
    }
    return value;
  }
  if (value is Map<String, Object?>) {
    Map<String, Object?>? copy;
    for (final MapEntry<String, Object?> entry in value.entries) {
      final Object? item = wholeNumbers(entry.value);
      if (!identical(item, entry.value)) {
        (copy ??= Map<String, Object?>.of(value))[entry.key] = item;
      }
    }
    return copy ?? value;
  }
  if (value is List<Object?>) {
    List<Object?>? copy;
    for (int i = 0; i < value.length; i++) {
      final Object? item = wholeNumbers(value[i]);
      if (!identical(item, value[i])) {
        (copy ??= List<Object?>.of(value))[i] = item;
      }
    }
    return copy ?? value;
  }
  return value;
}
