import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'parts.dart';

/// A small labeled box, which a platform branch builds in its own color.
class _Branch extends StatelessWidget {
  const _Branch({required this.id, required this.text, required this.color});

  final String id;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key(id),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        text,
        style: AppType.labelMedium.copyWith(color: const Color(0xFFFFFFFF)),
      ),
    );
  }
}

/// THM-F01: a row that builds a different tree on each platform, in each way an app can tell.
class ThmF01 extends StatefulWidget {
  const ThmF01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<ThmF01> createState() => _ThmF01State();
}

class _ThmF01State extends State<ThmF01> {
  bool _on = true;
  bool? _checked = true;
  double _level = 0.4;

  /// A different widget for each target platform.
  Widget _byTarget(TargetPlatform platform, String prefix) {
    return switch (platform) {
      TargetPlatform.android => _Branch(
        id: '$prefix-android',
        text: 'Android branch',
        color: const Color(0xFF2E7D5B),
      ),
      TargetPlatform.iOS => _Branch(
        id: '$prefix-ios',
        text: 'iOS branch',
        color: const Color(0xFF0A4FBF),
      ),
      TargetPlatform.macOS => _Branch(
        id: '$prefix-macos',
        text: 'macOS branch',
        color: const Color(0xFF5B4BB7),
      ),
      TargetPlatform.windows => _Branch(
        id: '$prefix-windows',
        text: 'Windows branch',
        color: const Color(0xFF0067B8),
      ),
      TargetPlatform.linux => _Branch(
        id: '$prefix-linux',
        text: 'Linux branch',
        color: const Color(0xFFB35900),
      ),
      TargetPlatform.fuchsia => _Branch(
        id: '$prefix-fuchsia',
        text: 'Fuchsia branch',
        color: const Color(0xFFB3261E),
      ),
    };
  }

  Widget _adaptive(String key) {
    return Wrap(
      key: Key(key),
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        m.Switch.adaptive(
          value: _on,
          onChanged: (value) => setState(() => _on = value),
        ),
        m.Checkbox.adaptive(
          value: _checked,
          onChanged: (value) => setState(() => _checked = value),
        ),
        SizedBox(
          width: 140,
          child: m.Slider.adaptive(
            value: _level,
            onChanged: (value) => setState(() => _level = value),
          ),
        ),
        m.CircularProgressIndicator.adaptive(value: _level),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final children = <Widget>[
      Readout(
        'defaultTargetPlatform: ${defaultTargetPlatform.name}; kIsWeb: $kIsWeb',
        key: const Key('THM-F01-now'),
      ),
      const Caption('switch (defaultTargetPlatform)'),
      _byTarget(defaultTargetPlatform, 'THM-F01-target'),
      const Caption('if (kIsWeb)'),
      if (kIsWeb)
        _Branch(id: 'THM-F01-web', text: 'Web branch', color: palette.accent)
      else
        _Branch(
          id: 'THM-F01-native',
          text: 'Native branch',
          color: palette.secondary,
        ),
    ];
    if (widget.set == CatalogSet.material) {
      final theme = m.Theme.of(context);
      children.addAll(<Widget>[
        Caption('Theme.of(context).platform: ${theme.platform.name}'),
        _byTarget(theme.platform, 'THM-F01-theme'),
        const Caption('The adaptive constructors, on the theme\'s platform'),
        _adaptive('THM-F01-adaptive'),
        const Caption('The same, under a Theme that says iOS'),
        m.Theme(
          data: theme.copyWith(platform: TargetPlatform.iOS),
          child: _adaptive('THM-F01-adaptive-ios'),
        ),
        const Caption('The same, under a Theme that says Android'),
        m.Theme(
          data: theme.copyWith(platform: TargetPlatform.android),
          child: _adaptive('THM-F01-adaptive-android'),
        ),
      ]);
    } else {
      children.addAll(<Widget>[
        const Caption('A Cupertino control picked by platform'),
        if (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)
          c.CupertinoSwitch(
            key: const Key('THM-F01-apple'),
            value: _on,
            onChanged: (value) => setState(() => _on = value),
          )
        else
          c.CupertinoCheckbox(
            key: const Key('THM-F01-other'),
            value: _checked,
            onChanged: (value) => setState(() => _checked = value),
          ),
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

/// THM-F02: the ratio of physical pixels to points, hairlines and a box half a point high.
class ThmF02 extends StatelessWidget {
  const ThmF02({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    Widget line(String key, String label, Widget child) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 140,
              child: Text(
                label,
                style: AppType.bodySmall.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: KeyedSubtree(key: Key(key), child: child),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'devicePixelRatio: ${ratio.toStringAsFixed(2)}; one point is '
          '${ratio.toStringAsFixed(2)} pixels',
          key: const Key('THM-F02-ratio'),
        ),
        line(
          'THM-F02-hairline',
          'BorderSide width 0',
          Container(
            height: 12,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: palette.onSurface, width: 0),
              ),
            ),
          ),
        ),
        line(
          'THM-F02-pixel',
          'One pixel: 1 / ratio',
          Container(height: 1 / ratio, color: palette.onSurface),
        ),
        line(
          'THM-F02-half',
          'Half a point',
          Container(height: 0.5, color: palette.accent),
        ),
        line(
          'THM-F02-point',
          'One point',
          Container(height: 1, color: palette.onSurface),
        ),
        const SizedBox(height: 8),
        const PlatformNote('On the web the browser\'s zoom changes the ratio.'),
      ],
    );
  }
}

/// THM-F03: the overlays Flutter draws for developers, each behind a switch, in a debug build.
class ThmF03 extends StatefulWidget {
  const ThmF03({super.key});

  @override
  State<ThmF03> createState() => _ThmF03State();
}

class _ThmF03State extends State<ThmF03> {
  bool _banner = false;
  bool _paintSize = false;
  bool _performance = false;
  bool _semantics = false;
  bool _inspector = false;

  void _setPaintSize(bool value) {
    setState(() => _paintSize = value);
    debugPaintSizeEnabled = value;
    // The flag is read when painting, so everything is painted again.
    WidgetsBinding.instance.reassembleApplication();
  }

  void _setInspector(bool value) {
    setState(() => _inspector = value);
    WidgetsBinding.instance.debugShowWidgetInspectorOverrideNotifier.value =
        value;
  }

  @override
  void dispose() {
    // The flags are for the whole app: put them back when the row goes.
    if (_paintSize) {
      debugPaintSizeEnabled = false;
      WidgetsBinding.instance.reassembleApplication();
    }
    if (_inspector) {
      WidgetsBinding.instance.debugShowWidgetInspectorOverrideNotifier.value =
          false;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    if (!kDebugMode) {
      return const PlatformNote(
        'This is not a debug build, so the development overlays are not there.',
      );
    }
    final sample = Container(
      height: 64,
      alignment: Alignment.center,
      color: palette.surfaceContainerHigh,
      child: Semantics(
        button: true,
        label: 'Sample button',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: palette.primary,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: Text(
            'Sample',
            style: AppType.labelLarge.copyWith(color: palette.onPrimary),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('THM-F03-banner'),
          label: 'Debug banner over the sample',
          value: _banner,
          onChanged: (value) => setState(() => _banner = value),
        ),
        RowSwitch(
          key: const Key('THM-F03-paint-size'),
          label: 'debugPaintSizeEnabled, for the whole app',
          value: _paintSize,
          onChanged: _setPaintSize,
        ),
        RowSwitch(
          key: const Key('THM-F03-performance'),
          label: 'PerformanceOverlay, which moves without end',
          value: _performance,
          onChanged: (value) => setState(() => _performance = value),
        ),
        RowSwitch(
          key: const Key('THM-F03-semantics'),
          label: 'SemanticsDebugger over the sample',
          value: _semantics,
          onChanged: (value) => setState(() => _semantics = value),
        ),
        RowSwitch(
          key: const Key('THM-F03-inspector'),
          label: 'The widget inspector, for the whole app',
          value: _inspector,
          onChanged: _setInspector,
        ),
        const Caption('The sample'),
        KeyedSubtree(
          key: const Key('THM-F03-sample'),
          child: () {
            Widget result = sample;
            if (_semantics) {
              result = SizedBox(
                height: 64,
                child: SemanticsDebugger(child: result),
              );
            }
            if (_banner) {
              result = CheckedModeBanner(child: result);
            }
            return ClipRect(child: result);
          }(),
        ),
        if (_performance) ...<Widget>[
          const Caption('PerformanceOverlay'),
          SizedBox(
            key: const Key('THM-F03-overlay'),
            height: 120,
            child: PerformanceOverlay.allEnabled(),
          ),
        ],
      ],
    );
  }
}

/// THM-F04: the build mode, the web compiler and the renderer, as the app can read them.
class ThmF04 extends StatelessWidget {
  const ThmF04({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = kDebugMode
        ? 'debug'
        : kProfileMode
        ? 'profile'
        : kReleaseMode
        ? 'release'
        : 'unknown';
    final renderer = kIsWeb
        ? (kIsWasm ? 'skwasm, WebAssembly' : 'CanvasKit, JavaScript')
        : (ui.ImageFilter.isShaderFilterSupported ? 'Impeller' : 'Skia');
    // An obfuscated build renames classes, so this name reads otherwise there.
    final typeName = const BodyText('').runtimeType.toString();
    return Column(
      key: const Key('THM-F04-readouts'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout('Build mode: $mode', key: const Key('THM-F04-mode')),
        Readout(
          'kDebugMode $kDebugMode, kProfileMode $kProfileMode, '
          'kReleaseMode $kReleaseMode',
        ),
        Readout('kIsWeb $kIsWeb, kIsWasm $kIsWasm'),
        Readout('Renderer: $renderer', key: const Key('THM-F04-renderer')),
        Readout(
          'A widget\'s runtimeType: $typeName',
          key: const Key('THM-F04-type'),
        ),
        Readout('Debug paint flags: size ${onOff(debugPaintSizeEnabled)}'),
      ],
    );
  }
}
