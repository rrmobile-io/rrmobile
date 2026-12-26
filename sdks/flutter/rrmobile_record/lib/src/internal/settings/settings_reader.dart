import 'dart:convert';

import '../../options.dart';

/// Reads one map of settings, which an app loaded from somewhere (specs/api/options.md, "Options
/// from data"). A value of the wrong kind is reported and read as missing. A report names the
/// option and never says what its value was.
class SettingsReader {
  SettingsReader._(this._settings, this._prefix, this._report);

  final Map<Object?, Object?> _settings;

  /// What stands before the name of an option in a report, such as `sampling.`.
  final String _prefix;
  final void Function(String message) _report;
  final Set<Object?> _asked = <Object?>{};

  /// [base] as [change] makes it with [settings], which are a map or the text of a JSON object. It
  /// never throws: what goes wrong is told to [errorHandler].
  static T apply<T>(
    Object settings,
    T base,
    RecordErrorHandler? errorHandler,
    T Function(SettingsReader settings) change,
  ) {
    void report(String message) {
      try {
        errorHandler?.call(RRMobileError(message));
      } on Object {
        // An error handler that throws must not reach the app.
      }
    }

    try {
      final Object? map = settings is String ? jsonDecode(settings) : settings;
      if (map is Map<Object?, Object?>) {
        return change(SettingsReader._(map, '', report));
      }
    } on Object {
      // Reported below.
    }
    report('The settings cannot be read as a JSON object, and are not used.');
    return base;
  }

  /// What [take] makes of the value under [name], which is reported when that is nothing.
  T? read<T extends Object>(
    String name,
    String expected,
    T? Function(Object value) take,
  ) {
    _asked.add(name);
    final Object? value = _settings[name];
    if (value == null) {
      return null;
    }
    final T? taken = take(value);
    if (taken == null) {
      _tell(name, 'is not $expected, and is not used');
    }
    return taken;
  }

  bool? boolean(String name) => read(
    name,
    'true or false',
    (Object value) => value is bool ? value : null,
  );

  int? integer(String name) => read(name, 'a whole number', whole);

  /// One of a few words, each with what it stands for.
  T? word<T extends Object>(String name, Map<String, T> words) => read(
    name,
    'one of ${words.keys.join(', ')}',
    (Object value) => words[value],
  );

  /// The settings under [name], for a reader of their own.
  SettingsReader? inner(String name) => read(
    name,
    'a map',
    (Object value) => value is Map<Object?, Object?>
        ? SettingsReader._(value, '$_prefix$name.', _report)
        : null,
  );

  /// Every value under a name of [keys] that is true or false. The others are reported.
  Map<K, bool> switches<K>(Map<String, K> keys) {
    final Map<K, bool> out = <K, bool>{};
    keys.forEach((String name, K key) {
      final bool? on = boolean(name);
      if (on != null) {
        out[key] = on;
      }
    });
    reportOthers();
    return out;
  }

  /// Every value that metadata can hold. The others are reported.
  Map<String, Object> metadata() {
    final Map<String, Object> out = <String, Object>{};
    for (final String name in _settings.keys.whereType<String>()) {
      final Object? value = read(
        name,
        'a text, a number, true or false',
        (Object value) =>
            value is String || value is bool || (value is num && value.isFinite)
            ? value
            : null,
      );
      if (value != null) {
        out[name] = value;
      }
    }
    return out;
  }

  /// Reports every name that was not asked for: one of [appOnly], or one that is not known.
  void reportOthers([Set<String> appOnly = const <String>{}]) {
    _settings.forEach((Object? name, Object? value) {
      if (value != null && !_asked.contains(name)) {
        final String why = appOnly.contains(name)
            ? 'can only be set by the app'
            : 'is not known';
        _tell('$name', '$why, and is not used');
      }
    });
  }

  List<String>? texts(String name) => _list(
    name,
    'a list of texts',
    (Object value, _) => value is String ? value : null,
  );

  /// Each entry is the text of a pattern, or a map with `pattern` and `flags`.
  List<RegExp>? patterns(String name) => _list(
    name,
    'a list of patterns',
    (Object value, String at) =>
        value is String ? _regExp(value, '', at) : _pattern(value, at),
  );

  /// Each entry is an identifier, or a map with `pattern` and `flags`.
  List<Object>? matchers(String name) => _list(
    name,
    'a list of identifiers and patterns',
    (Object value, String at) => value is String ? value : _pattern(value, at),
  );

  /// A list of which every entry is of the right kind. One with a wrong entry is not used at all:
  /// with the rest of it alone, it could hide less than either the settings or the app asked for.
  List<T>? _list<T extends Object>(
    String name,
    String expected,
    T? Function(Object value, String at) take,
  ) => read(name, expected, (Object value) {
    if (value is! List<Object?>) {
      return null;
    }
    final List<T> taken = <T>[
      for (final (int index, Object? entry) in value.indexed)
        if (entry != null) ?take(entry, '$name[$index]'),
    ];
    return taken.length == value.length ? taken : null;
  });

  RegExp? _pattern(Object value, String at) {
    if (value is! Map<Object?, Object?>) {
      return null;
    }
    final Object? pattern = value['pattern'];
    final Object flags = value['flags'] ?? '';
    return pattern is String && flags is String
        ? _regExp(pattern, flags, at)
        : null;
  }

  /// A pattern that cannot be read cannot say what is safe to record: one that matches everything
  /// takes its place.
  RegExp _regExp(String pattern, String flags, String at) {
    try {
      return RegExp(
        pattern,
        caseSensitive: !flags.contains('i'),
        multiLine: flags.contains('m'),
        dotAll: flags.contains('s'),
      );
    } on FormatException {
      _tell(
        at,
        'is not a pattern that can be read here, and matches everything',
      );
      return RegExp(r'[\s\S]*');
    }
  }

  /// Reports the option [name]. [problem] says what is wrong with its value, and never what the
  /// value is.
  void _tell(String name, String problem) =>
      _report('The setting $_prefix$name $problem.');

  /// A number without a fraction, whatever its type is.
  static int? whole(Object value) =>
      value is num &&
          value.isFinite &&
          value.abs() < 9007199254740992 &&
          value == value.truncate()
      ? value.toInt()
      : null;
}
