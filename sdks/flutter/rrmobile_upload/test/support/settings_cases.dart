import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs the cases of specs/conformance/options-from-data.md for one [call], `record` or
/// `upload`. Each one is read as a map and as text. [describe] writes options with the names and
/// values of the file.
void runSettingsCases<T>(
  String call, {
  required T Function(void Function(Object error) report) own,
  required T Function(Object settings, T base) from,
  required Map<String, Object?> Function(T options) describe,
}) {
  final File list = File('../../../specs/conformance/options-from-data.md');
  final String json = list
      .readAsStringSync()
      .split('```json')[1]
      .split('\n```')[0];
  final Map<String, Object?> file = jsonDecode(json) as Map<String, Object?>;
  final Iterable<Map<String, Object?>> cases = (file['cases']! as List<Object?>)
      .cast<Map<String, Object?>>()
      .where((Map<String, Object?> one) => one['call'] == call);
  test('the list has cases', () => expect(cases, isNotEmpty));
  for (final Map<String, Object?> one in cases) {
    test('settings: ${one['name']}', () {
      final List<String> reports = <String>[];
      final T base = from(
        one['base'] ?? <String, Object?>{},
        own((Object error) => reports.add('$error')),
      );
      expect(reports, isEmpty);
      final Object? settings = one['settings'];
      for (final Object given in <Object>[
        ?settings,
        if (settings == null) one['text']! else jsonEncode(settings),
      ]) {
        reports.clear();
        final T options = from(given, base);
        expect(
          describe(options),
          _over(describe(base), one['options']! as Map<String, Object?>),
        );
        expect(
          reports.map(_nameIn),
          unorderedEquals(one['reports']! as List<Object?>),
        );
        expect(reports.join(), isNot(contains('secret')));
      }
    });
  }
}

/// A report says "The setting", then the name, or "The settings" when none of them can be read.
String _nameIn(String report) =>
    RegExp(r'The setting (\S+)').firstMatch(report)?[1] ?? 'settings';

/// [change] over [base]: the maps `sampling` and `record` key by key, and every other value whole.
Map<String, Object?> _over(
  Map<String, Object?> base,
  Map<String, Object?> change,
) => <String, Object?>{
  ...base,
  for (final MapEntry<String, Object?>(:String key, :Object? value)
      in change.entries)
    key: key == 'sampling' || key == 'record'
        ? _over(
            base[key]! as Map<String, Object?>,
            value! as Map<String, Object?>,
          )
        : value,
};
