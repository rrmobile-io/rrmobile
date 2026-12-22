import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../row.dart';
import 'tiles.dart';

/// The matrix that turns colors to grey, as photo apps do.
const List<double> _greyscale = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
];

/// GFX-08: widgets that change how an ordinary widget is drawn.
class Gfx08 extends StatelessWidget {
  const Gfx08({super.key});

  static const List<BlendMode> _modes = <BlendMode>[
    BlendMode.multiply,
    BlendMode.screen,
    BlendMode.overlay,
    BlendMode.darken,
    BlendMode.lighten,
    BlendMode.difference,
    BlendMode.srcIn,
    BlendMode.srcATop,
    BlendMode.dstIn,
    BlendMode.color,
    BlendMode.hue,
    BlendMode.saturation,
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Opacity'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final value in <double>[1, 0.75, 0.4, 0.1])
              GfxTile(
                tileKey: Key('GFX-08-opacity-${(value * 100).round()}'),
                label: '$value',
                width: 72,
                height: 56,
                framed: false,
                child: Opacity(
                  opacity: value,
                  child: const Center(child: GfxCard(width: 68)),
                ),
              ),
          ],
        ),
        const Caption(
          'ColorFiltered, ImageFiltered, ShaderMask and BackdropFilter',
        ),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-08-greyscale'),
              label: 'Greyscale',
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(_greyscale),
                child: Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-08-tint'),
              label: 'Tint',
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  palette.accent.withValues(alpha: 0.5),
                  BlendMode.srcATop,
                ),
                child: Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-08-blur'),
              label: 'ImageFiltered blur',
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: const Center(child: GfxCard()),
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-08-mask'),
              label: 'ShaderMask fade',
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) =>
                    const LinearGradient(
                      begin: AlignmentDirectional.centerStart,
                      end: AlignmentDirectional.centerEnd,
                      colors: <Color>[Color(0xFF000000), Color(0x00000000)],
                    ).createShader(
                      bounds,
                      textDirection: Directionality.of(context),
                    ),
                child: Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-08-backdrop'),
              label: 'BackdropFilter',
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: Container(
                          width: 56,
                          height: 36,
                          color: palette.background.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Caption('Blend modes: the accent color over the pattern'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final mode in _modes)
              GfxTile(
                tileKey: Key('GFX-08-blend-${mode.name}'),
                label: mode.name,
                width: 72,
                height: 48,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(palette.accent, mode),
                  child: Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// GFX-09: transforms and layers.
class Gfx09 extends StatelessWidget {
  const Gfx09({super.key});

  Widget _tile(String key, String label, Widget child) {
    return GfxTile(
      tileKey: Key(key),
      label: label,
      width: 96,
      height: 80,
      child: Center(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    const card = GfxCard();
    return SampleRow(
      spacing: 8,
      children: <Widget>[
        _tile(
          'GFX-09-rotate',
          'rotate 20°',
          Transform.rotate(angle: math.pi / 9, child: card),
        ),
        _tile(
          'GFX-09-scale',
          'scale 0.7',
          Transform.scale(scale: 0.7, child: card),
        ),
        _tile(
          'GFX-09-translate',
          'translate 12, 8',
          Transform.translate(offset: const Offset(12, 8), child: card),
        ),
        _tile(
          'GFX-09-skew',
          'skew',
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.skewX(0.35),
            child: card,
          ),
        ),
        _tile(
          'GFX-09-3d',
          '3D, rotateY',
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.004)
              ..multiply(Matrix4.rotationY(0.8)),
            child: card,
          ),
        ),
        _tile(
          'GFX-09-flip',
          'Transform.flip',
          Transform.flip(flipX: true, child: card),
        ),
        _tile(
          'GFX-09-rotated-box',
          'RotatedBox, 1 turn',
          const RotatedBox(quarterTurns: 1, child: GfxCard(width: 56)),
        ),
        _tile(
          'GFX-09-alignment',
          'from the top start',
          Transform.rotate(
            angle: math.pi / 8,
            alignment: AlignmentDirectional.topStart,
            child: card,
          ),
        ),
        _tile(
          'GFX-09-origin',
          'origin 0, 24',
          Transform.rotate(
            angle: -math.pi / 8,
            origin: const Offset(0, 24),
            child: card,
          ),
        ),
        _tile(
          'GFX-09-nested',
          'inside another',
          Transform.rotate(
            angle: math.pi / 10,
            child: Transform.scale(
              scale: 0.8,
              child: Transform.translate(
                offset: const Offset(6, 0),
                child: card,
              ),
            ),
          ),
        ),
        _tile(
          'GFX-09-filter-quality',
          'filterQuality',
          Transform.rotate(
            angle: math.pi / 12,
            // With a filter quality, the child is drawn as a picture first, then turned.
            filterQuality: FilterQuality.medium,
            child: card,
          ),
        ),
        _tile(
          'GFX-09-repaint-boundary',
          'RepaintBoundary',
          const RepaintBoundary(child: card),
        ),
      ],
    );
  }
}
