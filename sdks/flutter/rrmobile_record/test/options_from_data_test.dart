// The cases are read from a file, which a browser cannot do.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_record/rrmobile_record.dart';

import 'support/settings_cases.dart';

/// `RecordOptions.from` (specs/api/options.md, "Options from data").
void main() {
  runSettingsCases<RecordOptions>(
    'record',
    own: (void Function(Object error) report) =>
        RecordOptions(errorHandler: report),
    from: RecordOptions.from,
    describe: _describe,
  );

  test('without a base the defaults are changed', () {
    expect(RecordOptions.from('{"includePii": true}').includePii, isTrue);
    expect(RecordOptions.from(const <String, Object?>{}).inlineIconSize, 36);
  });

  test('the code of the base stays, and the base is not changed', () {
    String mask(String text, ViewInfo view) => 'x';
    final RecordOptions base = RecordOptions(maskTextFn: mask);
    final RecordOptions options = RecordOptions.from(
      '{"includePii": true}',
      base,
    );
    expect(options.maskTextFn, same(mask));
    expect(base.includePii, isFalse);
  });

  test('an error handler that throws does not reach the app', () {
    final RecordOptions base = RecordOptions(
      errorHandler: (Object error) => throw StateError('no'),
    );
    expect(
      RecordOptions.from('{"unknown": 1, "includePii": true}', base).includePii,
      isTrue,
    );
    expect(RecordOptions.from('no JSON', base), same(base));
    expect(RecordOptions.from(5, base), same(base));
  });
}

Map<String, Object?> _describe(RecordOptions options) => <String, Object?>{
  'checkoutEveryNth': options.checkoutEveryNth,
  'checkoutEveryNms': options.checkoutEveryNms,
  'maskAllInputs': options.maskAllInputs,
  'maskInputOptions': options.maskInputOptions.map(
    (InputKind kind, bool on) => MapEntry<String, bool>(kind.key, on),
  ),
  'maskTextKeywords': options.maskTextKeywords,
  'maskTextPatterns': options.maskTextPatterns?.map(_written).toList(),
  'blockSelector': options.blockSelector.map(_written).toList(),
  'ignoreSelector': options.ignoreSelector.map(_written).toList(),
  'maskTextSelector': options.maskTextSelector.map(_written).toList(),
  'includePii': options.includePii,
  'inlineIconSize': options.inlineIconSize,
  'maxInlineIconLength': options.maxInlineIconLength,
  'maxDrawingLength': options.maxDrawingLength,
  'sampling': _sampling(options.sampling),
};

Map<String, Object?> _sampling(Sampling sampling) => <String, Object?>{
  'touchMove': sampling.touchMove ?? false,
  'touchMoveCallback': sampling.touchMoveCallback,
  'touchInteraction':
      sampling.touchInteraction && sampling.touchInteractions.isNotEmpty
      ? sampling.touchInteractions.map(
          (TouchInteraction one, bool on) => MapEntry<String, bool>(
            one.name[0].toUpperCase() + one.name.substring(1),
            on,
          ),
        )
      : sampling.touchInteraction,
  'scroll': sampling.scroll,
  'input': sampling.input.name,
  'mutation': sampling.mutation,
};

/// A pattern as the file writes it.
Object _written(Object entry) => entry is RegExp
    ? <String, String>{
        'pattern': entry.pattern,
        'flags':
            (entry.isCaseSensitive ? '' : 'i') +
            (entry.isMultiLine ? 'm' : '') +
            (entry.isDotAll ? 's' : ''),
      }
    : entry;
