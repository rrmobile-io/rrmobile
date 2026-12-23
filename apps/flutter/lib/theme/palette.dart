import 'package:flutter/widgets.dart';

/// The app's colors, the same palette as apps/android, apps/ios and apps/react-native: ink for
/// buttons and switches, so the accent stays rare. Each color has a light and a dark value.
@immutable
class Palette {
  const Palette({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.background,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.accentOnInverse,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.outline,
    required this.outlineVariant,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.scrim,
  });

  final Brightness brightness;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color accent;
  final Color onAccent;
  final Color accentContainer;
  final Color onAccentContainer;
  final Color background;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color accentOnInverse;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color outline;
  final Color outlineVariant;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color scrim;

  bool get isDark => brightness == Brightness.dark;

  static const Palette light = Palette(
    brightness: Brightness.light,
    primary: Color(0xFF121212),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE7E2DA),
    onPrimaryContainer: Color(0xFF121212),
    secondary: Color(0xFF5E5A55),
    secondaryContainer: Color(0xFFECE7DF),
    onSecondaryContainer: Color(0xFF1E1C1A),
    accent: Color(0xFFFF4B1F),
    onAccent: Color(0xFFFFFFFF),
    accentContainer: Color(0xFFFFE1D6),
    onAccentContainer: Color(0xFF3A0F00),
    background: Color(0xFFFAF7F2),
    onSurface: Color(0xFF121212),
    surfaceVariant: Color(0xFFECE7DF),
    onSurfaceVariant: Color(0xFF55504A),
    inverseSurface: Color(0xFF2B2927),
    inverseOnSurface: Color(0xFFF3EFE9),
    accentOnInverse: Color(0xFFFF7A52),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    outline: Color(0xFF8A847C),
    outlineVariant: Color(0xFFD6D0C7),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF5F1EB),
    surfaceContainer: Color(0xFFF0EBE4),
    surfaceContainerHigh: Color(0xFFEAE5DD),
    surfaceContainerHighest: Color(0xFFE4DED5),
    scrim: Color(0x52000000),
  );

  static const Palette dark = Palette(
    brightness: Brightness.dark,
    primary: Color(0xFFF3EEE7),
    onPrimary: Color(0xFF1A1917),
    primaryContainer: Color(0xFF34312D),
    onPrimaryContainer: Color(0xFFF3EEE7),
    secondary: Color(0xFFC9C3BA),
    secondaryContainer: Color(0xFF3A3733),
    onSecondaryContainer: Color(0xFFE9E3DA),
    accent: Color(0xFFFF7A52),
    onAccent: Color(0xFF3A0F00),
    accentContainer: Color(0xFF7A2A10),
    onAccentContainer: Color(0xFFFFE1D6),
    background: Color(0xFF0F0E0D),
    onSurface: Color(0xFFEDE8E1),
    surfaceVariant: Color(0xFF3A3733),
    onSurfaceVariant: Color(0xFFBEB8AF),
    inverseSurface: Color(0xFFEDE8E1),
    inverseOnSurface: Color(0xFF2B2927),
    accentOnInverse: Color(0xFFFF4B1F),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    outline: Color(0xFF8C867E),
    outlineVariant: Color(0xFF44403B),
    surfaceContainerLowest: Color(0xFF0A0908),
    surfaceContainerLow: Color(0xFF171614),
    surfaceContainer: Color(0xFF1C1A18),
    surfaceContainerHigh: Color(0xFF262422),
    surfaceContainerHighest: Color(0xFF312F2C),
    scrim: Color(0x80000000),
  );

  /// The palette in force: light or dark, as the app's settings and the system say.
  static Palette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PaletteScope>();
    assert(scope != null, 'No PaletteScope above this widget');
    return scope!.palette;
  }
}

/// Hands the palette down the tree, under either root.
class PaletteScope extends InheritedWidget {
  const PaletteScope({super.key, required this.palette, required super.child});

  final Palette palette;

  @override
  bool updateShouldNotify(PaletteScope oldWidget) =>
      palette != oldWidget.palette;
}

/// Corner radii, the same as the other apps'.
abstract final class AppRadius {
  static const double extraSmall = 6;
  static const double small = 10;
  static const double medium = 16;
  static const double large = 24;
  static const double extraLarge = 32;
}
