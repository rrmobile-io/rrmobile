import '../../options.dart';
import 'settings_reader.dart';

/// What only the app sets, on any platform: code, and what says which app it is.
const Set<String> _appOnly = <String>{
  'emit',
  'plugins',
  'errorHandler',
  'maskInputFn',
  'maskTextFn',
  'transformImageUrlFn',
  'emitExecutor',
  'emitQueue',
  'appVersion',
  'appBuild',
  'webScripts',
};

/// The record options that settings hold, over the app's own (specs/api/options.md, "Options from
/// data"). A new option that is data gets its line here.
RecordOptions recordSettings(SettingsReader settings, RecordOptions base) {
  final SettingsReader? kinds = settings.inner('maskInputOptions');
  final SettingsReader? sampling = settings.inner('sampling');
  final RecordOptions options = base.copyWith(
    checkoutEveryNth:
        settings.integer('checkoutEveryNth') ?? base.checkoutEveryNth,
    checkoutEveryNms:
        settings.integer('checkoutEveryNms') ?? base.checkoutEveryNms,
    maskAllInputs: settings.boolean('maskAllInputs'),
    maskInputOptions: kinds == null
        ? null
        : <InputKind, bool>{
            ...base.maskInputOptions,
            ...kinds.switches(<String, InputKind>{
              for (final InputKind kind in InputKind.values) kind.key: kind,
            }),
          },
    maskTextKeywords: settings.texts('maskTextKeywords'),
    maskTextPatterns: settings.patterns('maskTextPatterns'),
    blockSelector: settings.matchers('blockSelector'),
    ignoreSelector: settings.matchers('ignoreSelector'),
    maskTextSelector: settings.matchers('maskTextSelector'),
    includePii: settings.boolean('includePii'),
    sampling: sampling == null ? null : _sampling(sampling, base.sampling),
    inlineIconSize: settings.integer('inlineIconSize'),
    maxInlineIconLength: settings.integer('maxInlineIconLength'),
    maxDrawingLength: settings.integer('maxDrawingLength'),
  );
  settings.reportOthers(_appOnly);
  return options;
}

Sampling _sampling(SettingsReader settings, Sampling base) {
  final Object? move = settings.read(
    'touchMove',
    'false or a whole number',
    (Object value) => value == false ? value : SettingsReader.whole(value),
  );
  final Object? touches = settings.read(
    'touchInteraction',
    'true, false or a map',
    (Object value) =>
        value is bool || value is Map<Object?, Object?> ? value : null,
  );
  final Sampling sampling = Sampling(
    touchMove: switch (move) {
      null => base.touchMove,
      final int milliseconds => milliseconds,
      _ => null,
    },
    touchMoveCallback:
        settings.integer('touchMoveCallback') ?? base.touchMoveCallback,
    // A map turns single interactions off, so the others are recorded.
    touchInteraction: touches == null
        ? base.touchInteraction
        : touches != false,
    touchInteractions: switch (touches) {
      null => base.touchInteractions,
      bool() => const <TouchInteraction, bool>{},
      _ => <TouchInteraction, bool>{
        ...base.touchInteractions,
        ...?settings
            .inner('touchInteraction')
            ?.switches(const <String, TouchInteraction>{
              'Focus': TouchInteraction.focus,
              'Blur': TouchInteraction.blur,
              'TouchStart': TouchInteraction.touchStart,
              'TouchEnd': TouchInteraction.touchEnd,
              'TouchCancel': TouchInteraction.touchCancel,
            }),
      },
    },
    scroll: settings.integer('scroll') ?? base.scroll,
    input:
        settings.word('input', const <String, InputSampling>{
          'all': InputSampling.all,
          'last': InputSampling.last,
        }) ??
        base.input,
    mutation: settings.integer('mutation') ?? base.mutation,
  );
  settings.reportOthers();
  return sampling;
}
