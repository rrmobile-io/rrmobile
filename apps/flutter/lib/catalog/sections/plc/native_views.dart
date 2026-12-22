import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';

// Rows PLC-01, PLC-02 and PLC-F01: native views of the app's own inside a Flutter screen.
// Flutter leaves a hole in its own picture where a platform view shows, and the native SDK
// records what is in the hole.
//
// The native views are written in the app's android/, ios/, macos/ and web/ code, which does
// not register them yet. Until it does, the build leaves RRMOBILE_NATIVE_VIEWS unset and each
// row shows a note in place of the view. Build with
// --dart-define=RRMOBILE_NATIVE_VIEWS=true once the views are registered.

/// Whether the app's native code registers the views below.
const bool nativeViewsBuilt = bool.fromEnvironment('RRMOBILE_NATIVE_VIEWS');

/// A native text view: a TextView on Android, a UILabel on iOS, an NSTextField on macOS and a
/// `<div>` on the web. Its creation parameters are `text` (a string), `textColor` (a color as
/// a 32-bit ARGB integer) and `fontSize` (a number, in logical pixels).
const String nativeLabelType = 'io.rrmobile.demo/native-label';

/// A native view that draws five circles itself, in onDraw, draw(_:) or a canvas. Its creation
/// parameter is `colors` (a list of 32-bit ARGB integers). A tap moves the colors along one
/// place and calls `shift` on the channel [nativeCirclesChannel], with the number of places
/// moved so far as an integer.
const String nativeCirclesType = 'io.rrmobile.demo/native-circles';

/// The method channel of one circles view, by the platform view's ID.
String nativeCirclesChannel(int viewId) =>
    'io.rrmobile.demo/native-circles/$viewId';

/// A small native screen inside a platform view: a ComposeView on Android, a
/// UIHostingController's view on iOS. It shows a text, a field and a button. Its creation
/// parameter is `title` (a string).
const String nativeScreenType = 'io.rrmobile.demo/native-screen';

/// The two ways Flutter shows a native view on Android.
enum AndroidMode {
  /// `AndroidView`: the view is drawn into a texture that Flutter composes.
  texture,

  /// `PlatformViewLink` with `AndroidViewSurface`: the view is composed with the Flutter view
  /// as a view of its own (hybrid composition).
  hybrid,
}

/// Why a native view cannot show here, or null when it can. [platforms] are the platforms
/// whose code registers the view; [web] says whether the web does too.
String? nativeViewProblem({
  required Set<TargetPlatform> platforms,
  bool web = false,
}) {
  final here = kIsWeb ? web : platforms.contains(defaultTargetPlatform);
  if (!here) {
    return 'Flutter shows no native view of the app here, on $platformLabel. '
        '${_where(platforms, web)}';
  }
  if (!nativeViewsBuilt) {
    return "The native part of this row is not built yet: the app's own code registers "
        'no native view for it.';
  }
  return null;
}

String _where(Set<TargetPlatform> platforms, bool web) {
  final names = <String>[
    if (platforms.contains(TargetPlatform.android)) 'Android',
    if (platforms.contains(TargetPlatform.iOS)) 'iOS',
    if (platforms.contains(TargetPlatform.macOS)) 'macOS',
    if (web) 'the web',
  ];
  return 'See it on ${names.join(', ')}.';
}

const Set<TargetPlatform> _labelPlatforms = <TargetPlatform>{
  TargetPlatform.android,
  TargetPlatform.iOS,
  TargetPlatform.macOS,
};

/// A platform view of one of the types above, built the way the platform in force shows one.
class NativeView extends StatelessWidget {
  const NativeView({
    super.key,
    required this.viewType,
    required this.params,
    this.android = AndroidMode.texture,
    this.onCreated,
  });

  final String viewType;
  final Map<String, Object?> params;
  final AndroidMode android;
  final ValueChanged<int>? onCreated;

  @override
  Widget build(BuildContext context) {
    const codec = StandardMessageCodec();
    if (kIsWeb) {
      return HtmlElementView(
        viewType: viewType,
        creationParams: params,
        onPlatformViewCreated: onCreated,
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return switch (android) {
          AndroidMode.texture => AndroidView(
            viewType: viewType,
            creationParams: params,
            creationParamsCodec: codec,
            onPlatformViewCreated: onCreated,
          ),
          AndroidMode.hybrid => _HybridAndroidView(
            viewType: viewType,
            params: params,
            onCreated: onCreated,
          ),
        };
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: viewType,
          creationParams: params,
          creationParamsCodec: codec,
          onPlatformViewCreated: onCreated,
        );
      case TargetPlatform.macOS:
        return AppKitView(
          viewType: viewType,
          creationParams: params,
          creationParamsCodec: codec,
          onPlatformViewCreated: onCreated,
        );
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return PlatformNote('Flutter shows no native view on $platformLabel.');
    }
  }
}

/// A native view on Android composed with the Flutter view (hybrid composition).
class _HybridAndroidView extends StatelessWidget {
  const _HybridAndroidView({
    required this.viewType,
    required this.params,
    this.onCreated,
  });

  final String viewType;
  final Map<String, Object?> params;
  final ValueChanged<int>? onCreated;

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    return PlatformViewLink(
      viewType: viewType,
      surfaceFactory: (context, controller) => AndroidViewSurface(
        controller: controller as AndroidViewController,
        gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
      ),
      onCreatePlatformView: (creation) {
        final controller = PlatformViewsService.initExpensiveAndroidView(
          id: creation.id,
          viewType: viewType,
          layoutDirection: direction,
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => creation.onFocusChanged(true),
        );
        controller.addOnPlatformViewCreatedListener(
          creation.onPlatformViewCreated,
        );
        if (onCreated != null) {
          controller.addOnPlatformViewCreatedListener(onCreated!);
        }
        controller.create();
        return controller;
      },
    );
  }
}

/// The native label of PLC-01, or a note where it cannot show.
class NativeLabel extends StatelessWidget {
  const NativeLabel({
    super.key,
    required this.text,
    this.android = AndroidMode.texture,
    this.height = 48,
  });

  final String text;
  final AndroidMode android;
  final double height;

  @override
  Widget build(BuildContext context) {
    final problem = nativeViewProblem(platforms: _labelPlatforms, web: true);
    if (problem != null) {
      return PlatformNote(problem);
    }
    return SizedBox(
      height: height,
      child: NativeView(
        viewType: nativeLabelType,
        android: android,
        params: <String, Object?>{
          'text': text,
          'textColor': Palette.of(context).onSurface.toARGB32(),
          'fontSize': 16.0,
        },
      ),
    );
  }
}

/// The native view of PLC-01 that draws five circles, with a readout of its taps.
class NativeCircles extends StatefulWidget {
  const NativeCircles({super.key, this.android = AndroidMode.texture});

  final AndroidMode android;

  @override
  State<NativeCircles> createState() => _NativeCirclesState();
}

class _NativeCirclesState extends State<NativeCircles> {
  MethodChannel? _channel;
  int _shift = 0;

  void _created(int viewId) {
    _channel?.setMethodCallHandler(null);
    final channel = MethodChannel(nativeCirclesChannel(viewId));
    channel.setMethodCallHandler((call) async {
      if (call.method == 'shift' && call.arguments is int && mounted) {
        setState(() => _shift = call.arguments as int);
      }
      return null;
    });
    _channel = channel;
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final problem = nativeViewProblem(platforms: _labelPlatforms, web: true);
    if (problem != null) {
      return PlatformNote(problem);
    }
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 64,
          child: NativeView(
            viewType: nativeCirclesType,
            android: widget.android,
            onCreated: _created,
            params: <String, Object?>{
              'colors': <int>[
                palette.accent.toARGB32(),
                palette.primary.toARGB32(),
                palette.outline.toARGB32(),
                palette.accentContainer.toARGB32(),
                palette.secondary.toARGB32(),
              ],
            },
          ),
        ),
        Readout(
          _shift == 0
              ? 'Not tapped yet'
              : 'Colors moved $_shift ${_shift == 1 ? 'place' : 'places'}',
        ),
      ],
    );
  }
}

/// PLC-01: a native label and a native view that draws itself, in each way the platform has.
class Plc01 extends StatelessWidget {
  const Plc01({super.key});

  @override
  Widget build(BuildContext context) {
    final problem = nativeViewProblem(platforms: _labelPlatforms, web: true);
    if (problem != null) {
      return PlatformNote(problem, key: const Key('PLC-01-note'));
    }
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final modes = android
        ? AndroidMode.values
        : const <AndroidMode>[AndroidMode.texture];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final mode in modes) ...<Widget>[
          if (android)
            Caption(
              mode == AndroidMode.texture
                  ? 'As a texture: AndroidView'
                  : 'Composed with the Flutter view: PlatformViewLink',
            ),
          Caption(_labelCaption()),
          NativeLabel(
            key: Key('PLC-01-text-${mode.name}'),
            text: "This text is drawn by a native text view of the app's own.",
            android: mode,
          ),
          Caption(_circlesCaption()),
          NativeCircles(key: Key('PLC-01-canvas-${mode.name}'), android: mode),
        ],
      ],
    );
  }

  String _labelCaption() {
    if (kIsWeb) {
      return 'A <div> in an HtmlElementView';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'A TextView',
      TargetPlatform.iOS => 'A UILabel in a UiKitView',
      TargetPlatform.macOS => 'An NSTextField in an AppKitView',
      _ => 'A native label',
    };
  }

  String _circlesCaption() {
    if (kIsWeb) {
      return 'A <canvas> that draws five circles';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'A View that overrides onDraw',
      TargetPlatform.iOS => 'A UIView that overrides draw(_:)',
      TargetPlatform.macOS => 'An NSView that overrides draw(_:)',
      _ => 'A native view that draws itself',
    };
  }
}

/// PLC-02: a small Compose or SwiftUI screen inside a platform view.
class Plc02 extends StatelessWidget {
  const Plc02({super.key});

  @override
  Widget build(BuildContext context) {
    final problem = nativeViewProblem(
      platforms: const <TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.iOS,
      },
    );
    if (problem != null) {
      return PlatformNote(problem, key: const Key('PLC-02-note'));
    }
    final android = defaultTargetPlatform == TargetPlatform.android;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Caption(
          android
              ? 'A ComposeView in an AndroidView'
              : "A UIHostingController's view in a UiKitView",
        ),
        SizedBox(
          key: const Key('PLC-02-screen'),
          height: 220,
          child: NativeView(
            viewType: nativeScreenType,
            params: <String, Object?>{
              'title': android ? 'A Compose screen' : 'A SwiftUI screen',
            },
          ),
        ),
      ],
    );
  }
}

/// PLC-F01: the native label of PLC-01 among Flutter widgets.
class PlcF01 extends StatelessWidget {
  const PlcF01({super.key});

  @override
  Widget build(BuildContext context) {
    final problem = nativeViewProblem(platforms: _labelPlatforms);
    if (problem != null) {
      return PlatformNote(problem, key: const Key('PLC-F01-note'));
    }
    final palette = Palette.of(context);
    final small = AppType.labelSmall.copyWith(color: palette.onAccentContainer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('In a Stack, with Flutter widgets under it and over it'),
        SizedBox(
          key: const Key('PLC-F01-stack'),
          height: 96,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: ColoredBox(color: palette.surfaceContainerHigh),
              ),
              const PositionedDirectional(
                start: 16,
                end: 16,
                top: 24,
                child: NativeLabel(text: 'A native label between two layers.'),
              ),
              PositionedDirectional(
                end: 12,
                top: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.accentContainer,
                    borderRadius: BorderRadius.circular(AppRadius.extraSmall),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text('Over it: Flutter', style: small),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Caption('In every fifth row of a ListView'),
        SizedBox(
          key: const Key('PLC-F01-list'),
          height: 240,
          child: ListView.builder(
            itemCount: 20,
            itemExtent: 56,
            itemBuilder: (context, index) => index % 5 == 0
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: NativeLabel(text: 'Native row ${index + 1}'),
                  )
                : Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                      vertical: 16,
                    ),
                    child: Text(
                      'Flutter row ${index + 1}',
                      style: AppType.bodyMedium.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
          ),
        ),
        const Caption('Under ClipRRect: rounded corners'),
        ClipRRect(
          key: const Key('PLC-F01-clip'),
          borderRadius: BorderRadius.circular(AppRadius.large),
          child: const NativeLabel(text: 'A native label with round corners.'),
        ),
        const Caption('Under Opacity: half see-through'),
        const Opacity(
          key: Key('PLC-F01-opacity'),
          opacity: 0.5,
          child: NativeLabel(text: 'A native label, half see-through.'),
        ),
        const Caption('Under Transform: turned'),
        Transform.rotate(
          key: const Key('PLC-F01-transform'),
          angle: -0.08,
          child: const NativeLabel(text: 'A native label, turned.'),
        ),
      ],
    );
  }
}
