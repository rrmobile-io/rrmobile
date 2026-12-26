import '../../options.dart';

/// The options of the guest's part of a recording that native code started: what is data
/// comes from the host, and what is a Dart function from `attach` (rules 28 and 30).
RecordOptions optionsFromHost(
  Map<Object?, Object?> host,
  AttachOptions attach,
  void Function(Object error) report,
) {
  RegExp? expression(Object? pattern, String option) {
    if (pattern is! String) {
      return null;
    }
    try {
      return RegExp(pattern);
    } catch (error) {
      // An expression that Dart does not take is left out for what the guest reads.
      report(
        RRMobileError('$option holds an expression Dart cannot read', error),
      );
      return null;
    }
  }

  List<Object> selectors(String option) => <Object>[
    for (final Object? matcher
        in host[option] is List
            ? host[option]! as List<Object?>
            : const <Object?>[])
      if (matcher is String)
        matcher
      else if (matcher is Map)
        ?expression(matcher['pattern'], option),
  ];

  final Object? keywords = host['maskTextKeywords'];
  final Object? patterns = host['maskTextPatterns'];
  final Object? kinds = host['maskInputOptions'];
  final Object? sampling = host['sampling'];
  const Sampling standard = Sampling();
  Sampling sampled = standard;
  if (sampling is Map) {
    final Object? single = sampling['touchInteractions'];
    int number(String key, int otherwise) {
      final Object? value = sampling[key];
      return value is int && value >= 0 ? value : otherwise;
    }

    final Object? touchMove = sampling['touchMove'];
    sampled = Sampling(
      touchMove: touchMove is int ? touchMove : null,
      touchMoveCallback: number(
        'touchMoveCallback',
        standard.touchMoveCallback,
      ),
      touchInteraction: sampling['touchInteraction'] != false,
      touchInteractions: <TouchInteraction, bool>{
        if (single is Map)
          for (final TouchInteraction interaction in TouchInteraction.values)
            if (single[interaction.number] is bool)
              interaction: single[interaction.number]! as bool,
      },
      scroll: number('scroll', standard.scroll),
      input: sampling['input'] == 'last'
          ? InputSampling.last
          : InputSampling.all,
      mutation: number('mutation', standard.mutation),
    );
  }
  int limit(String option, int standard) {
    final Object? value = host[option];
    return value is int ? value : standard;
  }

  const RecordOptions defaults = RecordOptions();
  return RecordOptions(
    plugins: attach.plugins,
    errorHandler: attach.errorHandler,
    maskAllInputs: host['maskAllInputs'] != false,
    maskInputOptions: <InputKind, bool>{
      if (kinds is Map)
        for (final InputKind kind in InputKind.values)
          if (kinds[kind.key] is bool) kind: kinds[kind.key]! as bool,
    },
    maskInputFn: attach.maskInputFn,
    maskTextFn: attach.maskTextFn,
    maskTextKeywords: keywords is List
        ? <String>[
            for (final Object? word in keywords)
              if (word is String) word,
          ]
        : null,
    maskTextPatterns: patterns is List
        ? <RegExp>[
            for (final Object? pattern in patterns)
              ?expression(pattern, 'maskTextPatterns'),
          ]
        : null,
    blockSelector: selectors('blockSelector'),
    ignoreSelector: selectors('ignoreSelector'),
    maskTextSelector: selectors('maskTextSelector'),
    transformImageUrlFn: attach.transformImageUrlFn,
    includePii: host['includePii'] == true,
    sampling: sampled,
    inlineIconSize: limit('inlineIconSize', defaults.inlineIconSize),
    maxInlineIconLength: limit(
      'maxInlineIconLength',
      defaults.maxInlineIconLength,
    ),
    maxDrawingLength: limit('maxDrawingLength', defaults.maxDrawingLength),
  );
}
