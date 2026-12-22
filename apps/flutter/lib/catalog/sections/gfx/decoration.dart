import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'tiles.dart';

/// GFX-10: what can fill the area behind a widget.
class Gfx10 extends StatelessWidget {
  const Gfx10({super.key});

  Widget _tile(
    String key,
    String label,
    Decoration decoration, {
    Widget? child,
  }) {
    return GfxTile(
      tileKey: Key(key),
      label: label,
      width: 96,
      height: 64,
      framed: false,
      child: DecoratedBox(decoration: decoration, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final colors = <Color>[palette.accent, palette.primary];
    final radius = BorderRadius.circular(AppRadius.small);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A color, and each gradient with stops'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-10-colored-box'),
              label: 'ColoredBox',
              width: 96,
              height: 64,
              framed: false,
              child: ColoredBox(color: palette.accent),
            ),
            _tile(
              'GFX-10-linear',
              'Linear, stops',
              BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  colors: <Color>[
                    palette.accent,
                    palette.surfaceVariant,
                    palette.primary,
                  ],
                  stops: const <double>[0, 0.3, 1],
                ),
              ),
            ),
            _tile(
              'GFX-10-radial',
              'Radial',
              BoxDecoration(
                borderRadius: radius,
                gradient: RadialGradient(colors: colors, radius: 0.7),
              ),
            ),
            _tile(
              'GFX-10-sweep',
              'Sweep',
              BoxDecoration(
                borderRadius: radius,
                gradient: SweepGradient(
                  colors: <Color>[...colors, palette.accent],
                ),
              ),
            ),
            _tile(
              'GFX-10-rotated',
              'Rotated 45°',
              BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  colors: colors,
                  transform: const GradientRotation(math.pi / 4),
                ),
              ),
            ),
          ],
        ),
        const Caption('Each TileMode, on a gradient shorter than its box'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final mode in TileMode.values)
              _tile(
                'GFX-10-tile-${mode.name}',
                mode.name,
                BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: palette.outlineVariant),
                  gradient: LinearGradient(
                    begin: const Alignment(-0.3, 0),
                    end: const Alignment(0.3, 0),
                    colors: colors,
                    tileMode: mode,
                  ),
                ),
              ),
          ],
        ),
        const Caption('A picture, a blend, a shadow, a shape, a foreground'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            _tile(
              'GFX-10-image',
              'DecorationImage',
              BoxDecoration(
                borderRadius: radius,
                image: const DecorationImage(
                  image: AssetImage(GfxAssets.pattern),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            _tile(
              'GFX-10-blend',
              'backgroundBlendMode',
              BoxDecoration(
                color: palette.accent,
                backgroundBlendMode: BlendMode.multiply,
                image: const DecorationImage(
                  image: AssetImage(GfxAssets.pattern),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            _tile(
              'GFX-10-shadow',
              'BoxShadow',
              BoxDecoration(
                color: palette.surfaceContainerLowest,
                borderRadius: radius,
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Color(0x30FF4B1F),
                    blurRadius: 2,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
            _tile(
              'GFX-10-shape',
              'ShapeDecoration',
              ShapeDecoration(
                gradient: LinearGradient(colors: colors),
                shape: const StadiumBorder(),
                shadows: const <BoxShadow>[
                  BoxShadow(color: Color(0x40000000), blurRadius: 6),
                ],
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-10-foreground'),
              label: 'foreground',
              width: 96,
              height: 64,
              framed: false,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0x00000000), Color(0xB0000000)],
                  ),
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
                ),
              ),
            ),
            _tile(
              'GFX-10-flutter-logo',
              'FlutterLogoDecoration',
              const FlutterLogoDecoration(),
            ),
          ],
        ),
      ],
    );
  }
}

/// GFX-11: lines around a widget.
class Gfx11 extends StatelessWidget {
  const Gfx11({super.key});

  Widget _tile(String key, String label, BoxDecoration decoration) {
    return Padding(
      // Room for a border drawn outside the box.
      padding: const EdgeInsets.all(4),
      child: GfxTile(
        tileKey: Key(key),
        label: label,
        width: 88,
        height: 56,
        framed: false,
        child: DecoratedBox(decoration: decoration),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final fill = palette.surfaceContainer;
    return SampleRow(
      spacing: 6,
      children: <Widget>[
        _tile(
          'GFX-11-all',
          'All sides',
          BoxDecoration(
            color: fill,
            border: Border.all(color: palette.onSurface, width: 2),
          ),
        ),
        _tile(
          'GFX-11-one-side',
          'Bottom only',
          BoxDecoration(
            color: fill,
            border: Border(bottom: BorderSide(color: palette.accent, width: 4)),
          ),
        ),
        _tile(
          'GFX-11-mixed',
          'Widths and colors',
          BoxDecoration(
            color: fill,
            border: Border(
              top: BorderSide(color: palette.accent, width: 6),
              right: BorderSide(color: palette.onSurface),
              bottom: BorderSide(color: palette.outline, width: 3),
              left: BorderSide(color: palette.primary, width: 10),
            ),
          ),
        ),
        _tile(
          'GFX-11-directional',
          'BorderDirectional start',
          BoxDecoration(
            color: fill,
            border: BorderDirectional(
              start: BorderSide(color: palette.accent, width: 8),
            ),
          ),
        ),
        for (final align in <(String, double)>[
          ('inside', BorderSide.strokeAlignInside),
          ('center', BorderSide.strokeAlignCenter),
          ('outside', BorderSide.strokeAlignOutside),
        ])
          _tile(
            'GFX-11-stroke-${align.$1}',
            'strokeAlign ${align.$1}',
            BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppRadius.small),
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.8),
                width: 6,
                strokeAlign: align.$2,
              ),
            ),
          ),
        _tile(
          'GFX-11-corners',
          'A radius per corner',
          BoxDecoration(
            color: fill,
            border: Border.all(color: palette.onSurface, width: 2),
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(24),
              topEnd: Radius.circular(4),
              bottomEnd: Radius.elliptical(40, 16),
            ).resolve(Directionality.of(context)),
          ),
        ),
        _tile(
          'GFX-11-circle',
          'A circle',
          BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: palette.accent, width: 3),
          ),
        ),
      ],
    );
  }
}

/// A shape of the app's own: a ticket with a round notch cut from each side.
class TicketBorder extends ShapeBorder {
  const TicketBorder({this.side = BorderSide.none, this.notch = 10});

  final BorderSide side;
  final double notch;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  Path _path(Rect rect) {
    final middle = rect.center.dy;
    return Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, middle - notch)
      ..arcToPoint(
        Offset(rect.right, middle + notch),
        radius: Radius.circular(notch),
        clockwise: false,
      )
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, middle + notch)
      ..arcToPoint(
        Offset(rect.left, middle - notch),
        radius: Radius.circular(notch),
        clockwise: false,
      )
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) {
      return;
    }
    canvas.drawPath(_path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) =>
      TicketBorder(side: side.scale(t), notch: notch * t);
}

/// GFX-12: the shapes a box can take, each filled, outlined and as a clip.
class Gfx12 extends StatefulWidget {
  const Gfx12({super.key});

  @override
  State<Gfx12> createState() => _Gfx12State();
}

enum _ShapeUse { filled, outlined, clip }

class _Gfx12State extends State<Gfx12> {
  _ShapeUse _use = _ShapeUse.filled;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final side = BorderSide(color: palette.onSurface, width: 2);
    final shapes = <String, ShapeBorder Function(BorderSide side)>{
      'rounded': (s) => RoundedRectangleBorder(
        side: s,
        borderRadius: BorderRadius.circular(14),
      ),
      'stadium': (s) => StadiumBorder(side: s),
      'circle': (s) => CircleBorder(side: s),
      'oval': (s) => OvalBorder(side: s),
      'beveled': (s) => BeveledRectangleBorder(
        side: s,
        borderRadius: BorderRadius.circular(14),
      ),
      'continuous': (s) => ContinuousRectangleBorder(
        side: s,
        borderRadius: BorderRadius.circular(28),
      ),
      'superellipse': (s) => RoundedSuperellipseBorder(
        side: s,
        borderRadius: BorderRadius.circular(18),
      ),
      'star': (s) => StarBorder(side: s, points: 6, innerRadiusRatio: 0.55),
      'polygon': (s) => StarBorder.polygon(side: s, sides: 5),
      'linear': (s) => LinearBorder.bottom(side: s.copyWith(width: 4)),
      'added': (s) =>
          RoundedRectangleBorder(
            side: s.copyWith(color: palette.accent, width: 3),
            borderRadius: BorderRadius.circular(14),
          ) +
          RoundedRectangleBorder(
            side: s,
            borderRadius: BorderRadius.circular(14),
          ),
      'own: ticket': (s) => TicketBorder(side: s),
    };

    Widget sample(ShapeBorder Function(BorderSide side) shape) {
      return switch (_use) {
        _ShapeUse.filled => DecoratedBox(
          decoration: ShapeDecoration(
            color: palette.accent,
            shape: shape(BorderSide.none),
          ),
        ),
        _ShapeUse.outlined => DecoratedBox(
          decoration: ShapeDecoration(
            color: palette.surfaceContainer,
            shape: shape(side),
          ),
        ),
        _ShapeUse.clip => ClipPath(
          clipper: ShapeBorderClipper(
            shape: shape(BorderSide.none),
            textDirection: Directionality.of(context),
          ),
          child: Image.asset(GfxAssets.pattern, fit: BoxFit.cover),
        ),
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetChoice<_ShapeUse>(
          key: const Key('GFX-12-use'),
          value: _use,
          options: const <_ShapeUse, String>{
            _ShapeUse.filled: 'Filled',
            _ShapeUse.outlined: 'Outlined',
            _ShapeUse.clip: 'Clip',
          },
          onChanged: (use) => setState(() => _use = use),
        ),
        Readout('Shown: ${_use.name}'),
        const SizedBox(height: 8),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final entry in shapes.entries)
              GfxTile(
                tileKey: Key(
                  'GFX-12-${entry.key.replaceAll(RegExp('[^a-z]+'), '-')}',
                ),
                label: entry.key,
                width: 72,
                height: 56,
                framed: false,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: sample(entry.value),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// GFX-53: colors: the set's color roles, see-through color, a wide-gamut red, and a color
/// that changes with the theme.
class Gfx53 extends StatelessWidget {
  const Gfx53({super.key, required this.set});

  final CatalogSet set;

  Widget _swatch(BuildContext context, String name, Color color) {
    final palette = Palette.of(context);
    final argb = color.toARGB32() & 0xFFFFFF;
    return SizedBox(
      width: 72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            key: Key('GFX-53-${name.replaceAll(' ', '-')}'),
            height: 36,
            decoration: BoxDecoration(
              color: color,
              border: Border.all(color: palette.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.extraSmall),
            ),
          ),
          Text(
            name,
            style: AppType.labelSmall.copyWith(color: palette.onSurface),
          ),
          Text(
            '#${argb.toRadixString(16).padLeft(6, '0').toUpperCase()}',
            style: AppType.labelSmall.copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final roles = switch (set) {
      CatalogSet.material => () {
        final scheme = m.Theme.of(context).colorScheme;
        return <String, Color>{
          'primary': scheme.primary,
          'secondary': scheme.secondary,
          'tertiary': scheme.tertiary,
          'error': scheme.error,
          'surface': scheme.surface,
          'container': scheme.surfaceContainerHigh,
          'outline': scheme.outline,
          'on surface': scheme.onSurface,
        };
      }(),
      CatalogSet.cupertino => <String, Color>{
        'primary': c.CupertinoTheme.of(context).primaryColor,
        'systemBlue': c.CupertinoColors.systemBlue.resolveFrom(context),
        'systemRed': c.CupertinoColors.systemRed.resolveFrom(context),
        'systemGreen': c.CupertinoColors.systemGreen.resolveFrom(context),
        'label': c.CupertinoColors.label.resolveFrom(context),
        'secondaryLabel': c.CupertinoColors.secondaryLabel.resolveFrom(context),
        'separator': c.CupertinoColors.separator.resolveFrom(context),
        'systemFill': c.CupertinoColors.systemFill.resolveFrom(context),
      },
    };
    // One color with a light and a dark value, resolved for the theme in force.
    final dynamicColor = switch (set) {
      CatalogSet.material =>
        palette.isDark ? const Color(0xFF6FA8FF) : const Color(0xFF0A4FBF),
      CatalogSet.cupertino => c.CupertinoDynamicColor.resolve(
        const c.CupertinoDynamicColor.withBrightness(
          color: Color(0xFF0A4FBF),
          darkColor: Color(0xFF6FA8FF),
        ),
        context,
      ),
    };
    final hsl = HSLColor.fromColor(palette.accent);
    const srgbRed = Color.from(alpha: 1, red: 1, green: 0, blue: 0);
    const p3Red = Color.from(
      alpha: 1,
      red: 1,
      green: 0,
      blue: 0,
      colorSpace: ui.ColorSpace.displayP3,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Caption(
          set == CatalogSet.material
              ? 'Roles of the ColorScheme in use'
              : 'CupertinoColors, resolved for this theme',
        ),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final role in roles.entries)
              _swatch(context, role.key, role.value),
          ],
        ),
        const Caption('A see-through color over a pattern, at 25, 50 and 75%'),
        SizedBox(
          height: 48,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(
                GfxAssets.tile,
                repeat: ImageRepeat.repeat,
                fit: BoxFit.none,
              ),
              Row(
                children: <Widget>[
                  for (final alpha in <double>[0.25, 0.5, 0.75])
                    Expanded(
                      child: ColoredBox(
                        key: Key('GFX-53-alpha-${(alpha * 100).round()}'),
                        color: palette.accent.withValues(alpha: alpha),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Caption('An sRGB red beside a Display P3 red'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            _swatch(context, 'sRGB red', srgbRed),
            _swatch(context, 'P3 red', p3Red),
          ],
        ),
        Readout(
          'P3 red in sRGB: '
          '${p3Red.withValues(colorSpace: ui.ColorSpace.extendedSRGB).r.toStringAsFixed(2)} red',
        ),
        const Caption('HSLColor: the accent with three lightnesses'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final lightness in <double>[0.3, 0.5, 0.8])
              _swatch(
                context,
                'L ${(lightness * 100).round()}%',
                hsl.withLightness(lightness).toColor(),
              ),
          ],
        ),
        Caption(
          set == CatalogSet.material
              ? 'A color picked for the theme in force'
              : 'CupertinoDynamicColor, resolved for the theme in force',
        ),
        _swatch(context, 'dynamic', dynamicColor),
        Readout('Theme: ${palette.isDark ? 'dark' : 'light'}'),
      ],
    );
  }
}
