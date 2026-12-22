import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:dynamic_color/dynamic_color.dart' show DynamicColorPlugin;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../settings/app_settings.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'parts.dart';

/// A theme extension of the app's own: one brand color that widgets read from the theme.
@immutable
class CatalogBrand extends m.ThemeExtension<CatalogBrand> {
  const CatalogBrand({required this.stamp});

  final Color stamp;

  @override
  CatalogBrand copyWith({Color? stamp}) =>
      CatalogBrand(stamp: stamp ?? this.stamp);

  @override
  CatalogBrand lerp(CatalogBrand? other, double t) {
    if (other == null) {
      return this;
    }
    return CatalogBrand(stamp: Color.lerp(stamp, other.stamp, t)!);
  }
}

/// THM-01: the theme in force, a card with a theme of its own, and the same controls in each
/// look the set has.
class Thm01 extends StatefulWidget {
  const Thm01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Thm01> createState() => _Thm01State();
}

class _Thm01State extends State<Thm01> {
  bool _on = true;
  double _level = 0.6;
  int _presses = 0;

  @override
  Widget build(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => _material(context),
      CatalogSet.cupertino => _cupertino(context),
    };
  }

  /// The same few controls, under whatever theme is above them.
  Widget _materialControls(String key) {
    return Column(
      key: Key(key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            m.FilledButton(
              onPressed: () => setState(() => _presses += 1),
              child: const Text('Filled'),
            ),
            m.OutlinedButton(
              onPressed: () => setState(() => _presses += 1),
              child: const Text('Outlined'),
            ),
            m.IconButton.filledTonal(
              onPressed: () => setState(() => _presses += 1),
              icon: const Icon(m.Icons.favorite),
              tooltip: 'Like',
            ),
            m.Checkbox(
              value: _on,
              onChanged: (value) => setState(() => _on = value ?? false),
            ),
            m.Switch(
              value: _on,
              onChanged: (value) => setState(() => _on = value),
            ),
          ],
        ),
        m.Slider(
          value: _level,
          onChanged: (value) => setState(() => _level = value),
        ),
      ],
    );
  }

  Widget _material(BuildContext context) {
    final palette = Palette.of(context);
    final base = m.Theme.of(context);
    const expressive = m.StyleVariant.material3Expressive;
    final expressiveTheme = base.copyWith(
      filledButtonTheme: const m.FilledButtonThemeData(variant: expressive),
      outlinedButtonTheme: const m.OutlinedButtonThemeData(variant: expressive),
      iconButtonTheme: const m.IconButtonThemeData(variant: expressive),
      textButtonTheme: const m.TextButtonThemeData(variant: expressive),
    );
    final material2 = m.ThemeData(
      useMaterial3: false,
      colorScheme: base.colorScheme,
    );
    final ownTheme = m.ThemeData(
      colorScheme: m.ColorScheme.fromSeed(
        seedColor: palette.accent,
        brightness: palette.brightness,
      ),
      extensions: const <m.ThemeExtension<dynamic>>[
        CatalogBrand(stamp: Color(0xFF2E7D5B)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'In force: ThemeData, useMaterial3 ${base.useMaterial3}, '
          '${base.brightness.name}',
          key: const Key('THM-01-in-use'),
        ),
        const Caption(
          'A card with a theme of its own: ColorScheme.fromSeed and an extension',
        ),
        m.Theme(
          data: ownTheme,
          child: Builder(
            builder: (context) {
              final theme = m.Theme.of(context);
              final brand = theme.extension<CatalogBrand>()!;
              return m.Card(
                key: const Key('THM-01-own-theme'),
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      Container(width: 24, height: 24, color: brand.stamp),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Seeded from the accent; the square is a ThemeExtension.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      m.FilledButton(onPressed: () {}, child: const Text('Go')),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const Caption('Material 3'),
        _materialControls('THM-01-material3'),
        const Caption(
          'Material 3 Expressive: StyleVariant.material3Expressive',
        ),
        m.Theme(
          data: expressiveTheme,
          child: _materialControls('THM-01-expressive'),
        ),
        const Caption('Material 2: useMaterial3 false'),
        m.Theme(data: material2, child: _materialControls('THM-01-material2')),
        Readout('Presses: $_presses'),
      ],
    );
  }

  Widget _cupertinoControls(String key) {
    return Wrap(
      key: Key(key),
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        c.CupertinoButton.filled(
          onPressed: () => setState(() => _presses += 1),
          child: const Text('Filled'),
        ),
        c.CupertinoButton(
          onPressed: () => setState(() => _presses += 1),
          child: const Text('Plain'),
        ),
        c.CupertinoSwitch(
          value: _on,
          onChanged: (value) => setState(() => _on = value),
        ),
        SizedBox(
          width: 160,
          child: c.CupertinoSlider(
            value: _level,
            onChanged: (value) => setState(() => _level = value),
          ),
        ),
      ],
    );
  }

  Widget _cupertino(BuildContext context) {
    final palette = Palette.of(context);
    final theme = c.CupertinoTheme.of(context);
    final level = c.CupertinoUserInterfaceLevel.maybeOf(context);
    Widget levelBox(c.CupertinoUserInterfaceLevelData data, String label) {
      return c.CupertinoUserInterfaceLevel(
        data: data,
        child: Builder(
          builder: (context) => Container(
            key: Key('THM-01-level-${data.name}'),
            width: 140,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.CupertinoColors.systemBackground.resolveFrom(context),
              border: Border.all(color: palette.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Text(
              label,
              style: AppType.labelMedium.copyWith(
                color: c.CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          'In force: CupertinoThemeData, brightness '
          '${theme.brightness?.name ?? 'from the system'}, '
          'interface level ${level?.name ?? 'not set'}',
          key: const Key('THM-01-in-use'),
        ),
        const Caption('The theme in force'),
        _cupertinoControls('THM-01-cupertino'),
        const Caption(
          'A nested CupertinoTheme with a primary color of its own',
        ),
        c.CupertinoTheme(
          data: theme.copyWith(primaryColor: palette.accent),
          child: _cupertinoControls('THM-01-nested'),
        ),
        const Caption(
          'CupertinoUserInterfaceLevel: systemBackground at each level',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            levelBox(c.CupertinoUserInterfaceLevelData.base, 'base'),
            levelBox(c.CupertinoUserInterfaceLevelData.elevated, 'elevated'),
          ],
        ),
        Readout('Presses: $_presses'),
      ],
    );
  }
}

/// THM-02: light, dark and the system's choice, switched at run time, and the colors the
/// system offers: the wallpaper's on Android 12 and newer, the accent color on desktop.
class Thm02 extends StatefulWidget {
  const Thm02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Thm02> createState() => _Thm02State();
}

class _Thm02State extends State<Thm02> {
  /// The wallpaper's colors, as tones of a few hues, or null if the system has none.
  List<Color>? _wallpaper;
  Color? _accent;
  String _status = 'Asking the system';

  @override
  void initState() {
    super.initState();
    _readSystemColors();
  }

  Future<void> _readSystemColors() async {
    List<Color>? wallpaper;
    Color? accent;
    var failed = false;
    try {
      final core = await DynamicColorPlugin.getCorePalette();
      if (core != null) {
        wallpaper = <Color>[
          Color(core.primary.get(40)),
          Color(core.secondary.get(40)),
          Color(core.tertiary.get(40)),
          Color(core.neutral.get(90)),
        ];
      }
    } on Object {
      failed = true;
    }
    try {
      accent = await DynamicColorPlugin.getAccentColor();
    } on Object {
      failed = true;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _wallpaper = wallpaper;
      _accent = accent;
      _status = wallpaper != null || accent != null
          ? 'Read'
          : failed
          ? 'The plugin is not there'
          : 'This system has none';
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final palette = Palette.of(context);
    final system = MediaQuery.platformBrightnessOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final dynamicMissing =
        kIsWeb || defaultTargetPlatform == TargetPlatform.iOS;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChoiceButtons<ThemeChoice>(
          prefix: 'THM-02-mode',
          value: settings.theme,
          options: const <ThemeChoice, String>{
            ThemeChoice.system: 'System',
            ThemeChoice.light: 'Light',
            ThemeChoice.dark: 'Dark',
          },
          onChanged: (choice) => settings.theme = choice,
        ),
        Readout(
          'Now: ${palette.isDark ? 'dark' : 'light'}; the system is '
          '${system.name}; high contrast ${onOff(highContrast)}',
          key: const Key('THM-02-now'),
        ),
        ...switch (widget.set) {
          CatalogSet.material => _material(context, system, highContrast),
          CatalogSet.cupertino => _cupertino(context),
        },
        const Caption('Colors from the system: dynamic_color'),
        if (dynamicMissing)
          PlatformNote(
            'Dynamic color is not on $platformLabel: it reads the wallpaper on '
            'Android 12 and newer and the accent color on desktop.',
          ),
        Readout('System colors: $_status', key: const Key('THM-02-dynamic')),
        if (_wallpaper != null || _accent != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (_wallpaper != null)
                  for (final (i, name) in <String>[
                    'primary',
                    'secondary',
                    'tertiary',
                    'neutral',
                  ].indexed)
                    Swatch(name: name, color: _wallpaper![i]),
                if (_accent != null) Swatch(name: 'accent', color: _accent!),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _material(
    BuildContext context,
    Brightness system,
    bool highContrast,
  ) {
    final scheme = m.Theme.of(context).colorScheme;
    // MaterialApp picks among theme, darkTheme and highContrastTheme by themeMode, the
    // system's brightness and high contrast. The app hands MaterialApp one theme made from
    // the palette in force, so this sample makes the same pick for a small box.
    final settings = SettingsScope.of(context);
    final mode = switch (settings.theme) {
      ThemeChoice.system => m.ThemeMode.system,
      ThemeChoice.light => m.ThemeMode.light,
      ThemeChoice.dark => m.ThemeMode.dark,
    };
    final dark =
        mode == m.ThemeMode.dark ||
        (mode == m.ThemeMode.system && system == Brightness.dark);
    final themes = <String, m.ThemeData>{
      'theme': m.ThemeData(colorSchemeSeed: const Color(0xFF0A4FBF)),
      'darkTheme': m.ThemeData(
        colorSchemeSeed: const Color(0xFF0A4FBF),
        brightness: Brightness.dark,
      ),
      'highContrastTheme': m.ThemeData(
        colorScheme: const m.ColorScheme.highContrastLight(),
      ),
      'highContrastDarkTheme': m.ThemeData(
        colorScheme: const m.ColorScheme.highContrastDark(),
      ),
    };
    final picked = highContrast
        ? (dark ? 'highContrastDarkTheme' : 'highContrastTheme')
        : (dark ? 'darkTheme' : 'theme');
    return <Widget>[
      const Caption('Some colors of the scheme in use'),
      Wrap(
        key: const Key('THM-02-swatches'),
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          Swatch(name: 'primary', color: scheme.primary),
          Swatch(name: 'secondary', color: scheme.secondary),
          Swatch(name: 'tertiary', color: scheme.tertiary),
          Swatch(name: 'surface', color: scheme.surface),
          Swatch(name: 'container', color: scheme.surfaceContainerHigh),
          Swatch(name: 'on surface', color: scheme.onSurface),
        ],
      ),
      Caption('ThemeMode.${mode.name} picks $picked for this box'),
      m.Theme(
        data: themes[picked]!,
        child: Builder(
          builder: (context) => m.Card(
            key: const Key('THM-02-picked'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      picked,
                      style: m.Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  m.FilledButton(onPressed: () {}, child: const Text('Button')),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _cupertino(BuildContext context) {
    final theme = c.CupertinoTheme.of(context);
    return <Widget>[
      Readout(
        'CupertinoThemeData.brightness: '
        '${theme.brightness?.name ?? 'null, from the system'}',
      ),
      const Caption(
        'CupertinoDynamicColor, resolved for the brightness in force',
      ),
      Wrap(
        key: const Key('THM-02-swatches'),
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          Swatch(name: 'primary', color: theme.primaryColor),
          Swatch(
            name: 'systemBlue',
            color: c.CupertinoColors.systemBlue.resolveFrom(context),
          ),
          Swatch(
            name: 'background',
            color: c.CupertinoColors.systemBackground.resolveFrom(context),
          ),
          Swatch(
            name: 'grouped',
            color: c.CupertinoColors.systemGroupedBackground.resolveFrom(
              context,
            ),
          ),
          Swatch(
            name: 'label',
            color: c.CupertinoColors.label.resolveFrom(context),
          ),
        ],
      ),
    ];
  }
}
