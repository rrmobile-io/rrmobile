import 'dart:ui' as ui;

/// Writes a color as the wireframe format does: `#rrggbb`, or `#rrggbbaa` when it is partly
/// transparent, in lower case. [alpha] is one more transparency to apply, from 0 to 1.
String colorText(ui.Color color, [double alpha = 1]) {
  final int argb = color.toARGB32();
  final int a = ((argb >> 24 & 0xff) * alpha).round().clamp(0, 255);
  final String rgb = (argb & 0xffffff).toRadixString(16).padLeft(6, '0');
  return a == 255 ? '#$rgb' : '#$rgb${a.toRadixString(16).padLeft(2, '0')}';
}

/// True when a color shows nothing.
bool isClear(ui.Color color, [double alpha = 1]) => color.a * alpha < 0.004;
