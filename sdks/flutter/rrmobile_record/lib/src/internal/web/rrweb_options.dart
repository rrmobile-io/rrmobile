import '../../options.dart';

/// The options that mean the same for the page, for a recording Dart starts (rule 29). A
/// selector, a keyword and a pattern of rrmobile's are not among them: rrweb's selectors are
/// CSS and name HTML elements.
Map<String, Object?> rrwebOptions(RecordOptions options) => <String, Object?>{
  'checkoutEveryNth': ?options.checkoutEveryNth,
  'checkoutEveryNms': ?options.checkoutEveryNms,
  'maskAllInputs': options.maskAllInputs,
  if (options.maskInputOptions.isNotEmpty)
    'maskInputOptions': <String, Object?>{
      for (final MapEntry<InputKind, bool> entry
          in options.maskInputOptions.entries)
        entry.key.key: entry.value,
    },
  'sampling': <String, Object?>{
    'scroll': options.sampling.scroll,
    'input': options.sampling.input == InputSampling.last ? 'last' : 'all',
  },
};
