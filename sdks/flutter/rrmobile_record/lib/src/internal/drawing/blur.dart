import 'dart:ui' as ui;

/// The blur of a shadow as the wireframe format wants it, twice the standard deviation, from
/// the blur radius Flutter has (specs/format/wireframes.md, Shadows, rule 4).
double shadowBlur(double blurRadius) =>
    blurRadius > 0 ? 2 * (blurRadius * 0.57735 + 0.5) : 0;

/// How strongly a blur filter blurs, as the wireframe format's `blur`: twice its sigma. Null for
/// a filter that is no blur. Flutter keeps the numbers of a filter to itself, so they are asked
/// for by name, and read from the filter's description where that fails.
double? blurOf(ui.ImageFilter? filter) {
  if (filter == null) {
    return null;
  }
  try {
    final dynamic blur = filter;
    // ignore: avoid_dynamic_calls
    final Object? x = blur.sigmaX;
    // ignore: avoid_dynamic_calls
    final Object? y = blur.sigmaY;
    if (x is num && y is num) {
      final double sigma = (x + y) / 2;
      return sigma > 0 ? sigma * 2 : null;
    }
  } catch (_) {
    // Not a blur, or one that names its numbers otherwise.
  }
  final RegExpMatch? match = RegExp(
    r'blur\(\s*([0-9.]+)\s*,\s*([0-9.]+)',
  ).firstMatch(filter.toString());
  if (match != null) {
    final double? x = double.tryParse(match.group(1)!);
    final double? y = double.tryParse(match.group(2)!);
    if (x != null && y != null && x + y > 0) {
      return x + y;
    }
  }
  return null;
}
