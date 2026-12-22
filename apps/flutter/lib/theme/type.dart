import 'package:flutter/widgets.dart';

/// The text styles of the app's own frame: home, the catalog's rows, the settings. They carry
/// no color and no font family, so they take the font of the root they are under. A catalog row
/// that shows a set's own type scale uses that set's theme, not these.
abstract final class AppType {
  static const TextStyle displaySmall = TextStyle(
    fontSize: 36,
    height: 1.15,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle titleLarge = TextStyle(
    fontSize: 22,
    height: 1.3,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
  );
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    height: 1.4,
    letterSpacing: 0.5,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    height: 1.4,
    letterSpacing: 0.25,
  );
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    height: 1.35,
    letterSpacing: 0.4,
  );
  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );
  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );
  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  /// A fixed-width style for IDs and readouts. Each platform has a font of its own for it.
  static const TextStyle monospace = TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: <String>[
      'Menlo',
      'Consolas',
      'DejaVu Sans Mono',
      'Courier New',
    ],
    fontSize: 12,
    height: 1.35,
  );
}
