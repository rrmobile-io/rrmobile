import '../../options.dart';
import '../tree/wireframe.dart';
import 'mask_text_rules.dart';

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
