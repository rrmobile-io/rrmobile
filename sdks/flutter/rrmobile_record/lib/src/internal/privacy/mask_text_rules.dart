import '../../options.dart';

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
