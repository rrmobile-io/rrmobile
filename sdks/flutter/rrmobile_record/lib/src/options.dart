import 'package:flutter/foundation.dart';

import 'event.dart';
import 'internal/settings/record_settings.dart';
import 'internal/settings/settings_reader.dart';
import 'web_options.dart';

export 'web_options.dart';

/// Receives every event of a recording, in order. [isCheckout] is true for the meta event that
/// begins a checkout, and for the full snapshot after it.
typedef RecordEmit = void Function(RREvent event, bool isCheckout);

/// Receives what goes wrong while recording. The recorder never throws into the app.
typedef RecordErrorHandler = void Function(Object error);

/// The kind of an input, as `specs/api/options.md` lists them.
enum InputKind {
  text('text'),
  textarea('textarea'),
  email('email'),
  number('number'),
  tel('tel'),
  url('url'),
  search('search'),
  select('select');

  const InputKind(this.key);

  /// The name the wireframe format uses for this kind.
  final String key;
}

/// What a mask function or `transformImageUrlFn` is asked about.
enum ViewKind { input, text, image }

/// What the three functions of the options receive where rrweb passes the DOM element. It
/// gives no access to the widget.
@immutable
class ViewInfo {
  const ViewInfo({
    required this.kind,
    this.inputKind,
    this.isPassword = false,
    this.identifier,
  });

  final ViewKind kind;

  /// The kind of an input. Null for a text and an image.
  final InputKind? inputKind;
  final bool isPassword;

  /// The identifier of the widget, or of the widget it is a part of.
  final String? identifier;
}

/// When the value of an input is recorded.
enum InputSampling {
  /// Every change.
  all,

  /// The value an input has when the user leaves it.
  last,
}

/// The interactions `sampling.touchInteractions` can turn off, with rrweb's names and numbers.
enum TouchInteraction {
  focus(5),
  blur(6),
  touchStart(7),
  touchEnd(9),
  touchCancel(10);

  const TouchInteraction(this.number);

  final int number;
}

/// How often things are recorded. Times are in milliseconds.
@immutable
class Sampling {
  const Sampling({
    this.touchMove = 50,
    this.touchMoveCallback = 500,
    this.touchInteraction = true,
    this.touchInteractions = const <TouchInteraction, bool>{},
    this.scroll = 100,
    this.input = InputSampling.all,
    this.mutation = 100,
  });

  /// The least time between two recorded positions of a moving pointer. Null records none.
  final int? touchMove;

  /// How long positions are collected before they are emitted as one event.
  final int touchMoveCallback;

  /// False records no touch interactions.
  final bool touchInteraction;

  /// Single interactions turned off, such as `{TouchInteraction.focus: false}`.
  final Map<TouchInteraction, bool> touchInteractions;

  /// The least time between two scroll events of one view.
  final int scroll;
  final InputSampling input;

  /// The least time between two readings of the UI.
  final int mutation;
}

/// A record plugin, as `specs/api/plugins.md` defines it.
@immutable
class RecordPlugin {
  const RecordPlugin({
    required this.name,
    this.options,
    this.observer,
    this.eventProcessor,
  });

  /// The name that the plugin's events carry. Names that begin with `rrmobile/` are reserved.
  final String name;
  final Object? options;

  /// Started with the recording. It gets a callback that emits a plugin event with the payload
  /// it is given, and the plugin's [options], and returns the function that stops it.
  final void Function() Function(
    void Function(Object? payload) callback,
    Object? options,
  )?
  observer;

  /// Sees every event before `emit`, and returns the event to emit in its place.
  final RREvent Function(RREvent event)? eventProcessor;
}

/// The options of a recording, as `specs/api/options.md` defines them. `emit` is a parameter of
/// `RRMobile.record` and not an option.
@immutable
class RecordOptions {
  const RecordOptions({
    this.plugins = const <RecordPlugin>[],
    this.errorHandler,
    this.checkoutEveryNth,
    this.checkoutEveryNms,
    this.maskAllInputs = true,
    this.maskInputOptions = const <InputKind, bool>{},
    this.maskInputFn,
    this.maskTextFn,
    this.maskTextKeywords,
    this.maskTextPatterns,
    this.blockSelector = const <Object>[],
    this.ignoreSelector = const <Object>[],
    this.maskTextSelector = const <Object>[],
    this.transformImageUrlFn,
    this.includePii = false,
    this.sampling = const Sampling(),
    this.inlineIconSize = 36,
    this.maxInlineIconLength = 10000,
    this.maxDrawingLength = 10000,
    this.appVersion,
    this.appBuild,
    this.webScripts = const WebScripts(),
  });

  /// [base] with the options that [settings] hold, which an app can load from somewhere and so
  /// change without a release: the text of a JSON object, or a map, with the names and values of
  /// `specs/api/options.md`. What the settings do not hold stays as it is in [base]. Options that
  /// are code, such as `errorHandler`, are set in [base] only. It never throws: a setting that
  /// cannot be used is left out and reported to the `errorHandler` of [base].
  ///
  /// Do not share patterns between platforms, in `maskTextPatterns` or in a selector. Dart reads them for
  /// Flutter's own screens, and Android and iOS read them again for native content, each with an engine of
  /// its own, so one that works on one can fail on another, or match something else. Load settings with
  /// patterns for each platform, by `defaultTargetPlatform`, and test them there.
  static RecordOptions from(
    Object settings, [
    RecordOptions base = const RecordOptions(),
  ]) => SettingsReader.apply(
    settings,
    base,
    base.errorHandler,
    (SettingsReader reader) => recordSettings(reader, base),
  );

  final List<RecordPlugin> plugins;
  final RecordErrorHandler? errorHandler;

  /// A checkout after this many events.
  final int? checkoutEveryNth;

  /// A checkout after this many milliseconds.
  final int? checkoutEveryNms;
  final bool maskAllInputs;
  final Map<InputKind, bool> maskInputOptions;
  final String Function(String text, ViewInfo view)? maskInputFn;
  final String Function(String text, ViewInfo view)? maskTextFn;

  /// Null, the default, is the built-in list. An empty list turns keywords off.
  final List<String>? maskTextKeywords;

  /// Null, the default, is the built-in list. An empty list turns patterns off.
  final List<RegExp>? maskTextPatterns;

  /// Identifiers to block: each a `String`, matched whole, or a `RegExp`.
  final List<Object> blockSelector;

  /// Identifiers of inputs whose changes are not recorded.
  final List<Object> ignoreSelector;

  /// Identifiers whose texts are masked.
  final List<Object> maskTextSelector;

  /// Sees the address of every network image. Null records the image with no address.
  final String? Function(String url, ViewInfo view)? transformImageUrlFn;

  /// Records personal data of the device, such as its model, where the SDK can read it.
  final bool includePii;
  final Sampling sampling;

  /// The largest side, in logical pixels, of an icon that may be recorded with its pixels when
  /// its outline cannot be read. 0 records none.
  final int inlineIconSize;

  /// The most characters of such a picture's `data:` address. A longer one is left out.
  final int maxInlineIconLength;

  /// The most characters of path data in one drawing. A longer one is recorded without its
  /// paths. 0 records none.
  final int maxDrawingLength;

  /// The app's version, for the meta event. Dart cannot ask the platform for it.
  final String? appVersion;

  /// The app's build number, for the meta event.
  final String? appBuild;

  /// On the web: another version of rrweb or of the converter than the package's own.
  final WebScripts webScripts;

  static const Object _unset = Object();

  /// These options with some properties changed. Pass null to clear a property that may be
  /// null.
  RecordOptions copyWith({
    List<RecordPlugin>? plugins,
    Object? errorHandler = _unset,
    Object? checkoutEveryNth = _unset,
    Object? checkoutEveryNms = _unset,
    bool? maskAllInputs,
    Map<InputKind, bool>? maskInputOptions,
    Object? maskInputFn = _unset,
    Object? maskTextFn = _unset,
    List<String>? maskTextKeywords,
    List<RegExp>? maskTextPatterns,
    List<Object>? blockSelector,
    List<Object>? ignoreSelector,
    List<Object>? maskTextSelector,
    Object? transformImageUrlFn = _unset,
    bool? includePii,
    Sampling? sampling,
    int? inlineIconSize,
    int? maxInlineIconLength,
    int? maxDrawingLength,
    Object? appVersion = _unset,
    Object? appBuild = _unset,
    WebScripts? webScripts,
  }) {
    return RecordOptions(
      plugins: plugins ?? this.plugins,
      errorHandler: identical(errorHandler, _unset)
          ? this.errorHandler
          : errorHandler as RecordErrorHandler?,
      checkoutEveryNth: identical(checkoutEveryNth, _unset)
          ? this.checkoutEveryNth
          : checkoutEveryNth as int?,
      checkoutEveryNms: identical(checkoutEveryNms, _unset)
          ? this.checkoutEveryNms
          : checkoutEveryNms as int?,
      maskAllInputs: maskAllInputs ?? this.maskAllInputs,
      maskInputOptions: maskInputOptions ?? this.maskInputOptions,
      maskInputFn: identical(maskInputFn, _unset)
          ? this.maskInputFn
          : maskInputFn as String Function(String, ViewInfo)?,
      maskTextFn: identical(maskTextFn, _unset)
          ? this.maskTextFn
          : maskTextFn as String Function(String, ViewInfo)?,
      maskTextKeywords: maskTextKeywords ?? this.maskTextKeywords,
      maskTextPatterns: maskTextPatterns ?? this.maskTextPatterns,
      blockSelector: blockSelector ?? this.blockSelector,
      ignoreSelector: ignoreSelector ?? this.ignoreSelector,
      maskTextSelector: maskTextSelector ?? this.maskTextSelector,
      transformImageUrlFn: identical(transformImageUrlFn, _unset)
          ? this.transformImageUrlFn
          : transformImageUrlFn as String? Function(String, ViewInfo)?,
      includePii: includePii ?? this.includePii,
      sampling: sampling ?? this.sampling,
      inlineIconSize: inlineIconSize ?? this.inlineIconSize,
      maxInlineIconLength: maxInlineIconLength ?? this.maxInlineIconLength,
      maxDrawingLength: maxDrawingLength ?? this.maxDrawingLength,
      appVersion: identical(appVersion, _unset)
          ? this.appVersion
          : appVersion as String?,
      appBuild: identical(appBuild, _unset)
          ? this.appBuild
          : appBuild as String?,
      webScripts: webScripts ?? this.webScripts,
    );
  }
}

/// The options of `RRMobile.attach`: the ones that are Dart code. Every other option is the
/// native recording's (`specs/platforms/flutter.md`, Android and iOS).
@immutable
class AttachOptions {
  const AttachOptions({
    this.plugins = const <RecordPlugin>[],
    this.errorHandler,
    this.maskInputFn,
    this.maskTextFn,
    this.transformImageUrlFn,
    this.webScripts = const WebScripts(),
  });

  /// Record plugins whose `observer` runs in Dart. An `eventProcessor` is not called: the
  /// events are made by the native SDK.
  final List<RecordPlugin> plugins;
  final RecordErrorHandler? errorHandler;
  final String Function(String text, ViewInfo view)? maskInputFn;
  final String Function(String text, ViewInfo view)? maskTextFn;
  final String? Function(String url, ViewInfo view)? transformImageUrlFn;

  /// On the web: another address for the converter than the package's default.
  final WebScripts webScripts;
}

/// What the recorder reports to `errorHandler`.
class RRMobileError implements Exception {
  const RRMobileError(this.message, [this.cause]);

  final String message;

  /// What was thrown, when the error wraps one.
  final Object? cause;

  @override
  String toString() => cause == null
      ? 'RRMobileError: $message'
      : 'RRMobileError: $message ($cause)';
}
