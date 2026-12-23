import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTextThemeData, CupertinoThemeData;
import 'package:material_ui/material_ui.dart' show ColorScheme, ThemeData;

import 'palette.dart';

/// The Material theme of the app, made from its palette.
ThemeData materialTheme(Palette p) {
  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme(
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryContainer,
      onPrimaryContainer: p.onPrimaryContainer,
      secondary: p.secondary,
      onSecondary: p.onPrimary,
      secondaryContainer: p.secondaryContainer,
      onSecondaryContainer: p.onSecondaryContainer,
      tertiary: p.accent,
      onTertiary: p.onAccent,
      tertiaryContainer: p.accentContainer,
      onTertiaryContainer: p.onAccentContainer,
      error: p.error,
      onError: p.onError,
      errorContainer: p.errorContainer,
      onErrorContainer: p.onErrorContainer,
      surface: p.background,
      onSurface: p.onSurface,
      onSurfaceVariant: p.onSurfaceVariant,
      outline: p.outline,
      outlineVariant: p.outlineVariant,
      inverseSurface: p.inverseSurface,
      onInverseSurface: p.inverseOnSurface,
      inversePrimary: p.accentOnInverse,
      scrim: p.scrim,
      surfaceContainerLowest: p.surfaceContainerLowest,
      surfaceContainerLow: p.surfaceContainerLow,
      surfaceContainer: p.surfaceContainer,
      surfaceContainerHigh: p.surfaceContainerHigh,
      surfaceContainerHighest: p.surfaceContainerHighest,
    ),
  );
}

/// The Cupertino theme of the app, made from its palette.
CupertinoThemeData cupertinoTheme(Palette p) {
  return CupertinoThemeData(
    brightness: p.brightness,
    primaryColor: p.primary,
    primaryContrastingColor: p.onPrimary,
    scaffoldBackgroundColor: p.background,
    barBackgroundColor: p.surfaceContainerLow,
    textTheme: CupertinoTextThemeData(primaryColor: p.primary),
  );
}
