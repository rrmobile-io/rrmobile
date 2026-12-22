import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';

/// The bundled pictures of the section.
abstract final class GfxAssets {
  static const String bag = 'assets/catalog/gfx/catalog_bag.png';
  static const String pattern = 'assets/catalog/gfx/catalog_pattern.png';
  static const String tile = 'assets/catalog/gfx/catalog_tile.png';
  static const String gif = 'assets/catalog/gfx/catalog_orbit_gif.gif';
  static const String webp = 'assets/catalog/gfx/catalog_orbit_webp.webp';
  static const String svg = 'assets/catalog/gfx/catalog_shape.svg';
}

/// One sample of a row: a box of a fixed size with a short label under it. The key goes on the
/// box, so a check finds the sample itself.
class GfxTile extends StatelessWidget {
  const GfxTile({
    super.key,
    required this.label,
    required this.child,
    this.tileKey,
    this.width = 96,
    this.height = 72,
    this.framed = true,
  });

  final String label;
  final Widget child;
  final Key? tileKey;
  final double width;
  final double height;

  /// Whether the box has a background and a hairline of its own.
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final box = SizedBox(
      key: tileKey,
      width: width,
      height: height,
      child: child,
    );
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (framed)
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainer,
                border: Border.all(color: palette.outlineVariant),
                borderRadius: BorderRadius.circular(AppRadius.extraSmall),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.extraSmall),
                child: box,
              ),
            )
          else
            box,
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              label,
              style: AppType.labelSmall.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small card used as the subject of the effect and transform rows: a colored box with a
/// line of text, so a change to it is easy to see.
class GfxCard extends StatelessWidget {
  const GfxCard({super.key, this.label = 'Card', this.width = 72});

  final String label;
  final double width;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: width,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[palette.accent, palette.primary],
        ),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        label,
        style: AppType.labelMedium.copyWith(color: palette.onPrimary),
      ),
    );
  }
}

/// An empty box for a picture that has not arrived or failed, with a short word in it.
class GfxSlot extends StatelessWidget {
  const GfxSlot(this.text, {super.key, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ColoredBox(
      color: error ? palette.errorContainer : palette.surfaceContainerHigh,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppType.labelSmall.copyWith(
              color: error
                  ? palette.onErrorContainer
                  : palette.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
