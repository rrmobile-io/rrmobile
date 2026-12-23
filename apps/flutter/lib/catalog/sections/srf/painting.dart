import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'surfaces.dart' show Labeled;

// SRF-53, SRF-F01, SRF-F02 and SRF-F05: an empty state, a container with everything, shadows,
// and the placeholder and error boxes. Apart from the empty state's button and icon, these
// are base widgets and the same in both catalogs.

/// SRF-53: an empty state, centered, as the shop's empty bag is.
class Srf53 extends StatefulWidget {
  const Srf53({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf53> createState() => _Srf53State();
}

class _Srf53State extends State<Srf53> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    void tap() => setState(() => _taps++);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DecoratedBox(
          key: const Key('SRF-53-empty'),
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              children: <Widget>[
                Icon(
                  widget.set == CatalogSet.material
                      ? m.Icons.shopping_bag_outlined
                      : c.CupertinoIcons.bag,
                  size: 48,
                  color: palette.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  'Your bag is empty',
                  style: AppType.titleLarge.copyWith(color: palette.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  'Things you add to your bag show up here.',
                  textAlign: TextAlign.center,
                  style: AppType.bodyMedium.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                switch (widget.set) {
                  CatalogSet.material => m.FilledButton(
                    key: const Key('SRF-53-action'),
                    onPressed: tap,
                    child: const Text('Start shopping'),
                  ),
                  CatalogSet.cupertino => c.CupertinoButton.filled(
                    key: const Key('SRF-53-action'),
                    onPressed: tap,
                    child: const Text('Start shopping'),
                  ),
                },
              ],
            ),
          ),
        ),
        Readout('Taps: $_taps'),
      ],
    );
  }
}

/// SRF-F01: one Container with everything at once, which becomes eight render objects, and
/// then each of its properties alone.
class SrfF01 extends StatelessWidget {
  const SrfF01({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final fill = BoxDecoration(
      gradient: LinearGradient(
        colors: <Color>[palette.accent, palette.accentContainer],
      ),
      borderRadius: BorderRadius.circular(AppRadius.medium),
    );
    final text = Text(
      'Box',
      style: AppType.labelLarge.copyWith(color: palette.onSurface),
    );

    Widget alone(String name, Widget child) {
      return Labeled(
        name,
        child: DecoratedBox(
          // A quiet frame around the sample, so its size and margin can be seen.
          decoration: BoxDecoration(
            border: Border.all(color: palette.outlineVariant),
          ),
          child: KeyedSubtree(key: Key('SRF-F01-$name'), child: child),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Everything at once'),
        Container(
          key: const Key('SRF-F01-all'),
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          alignment: AlignmentDirectional.bottomEnd,
          constraints: const BoxConstraints(
            minWidth: 180,
            minHeight: 100,
            maxWidth: 220,
          ),
          decoration: fill.copyWith(
            border: Border.all(color: palette.primary, width: 2),
          ),
          foregroundDecoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0x00000000), Color(0x55000000)],
            ),
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          transform: Matrix4.rotationZ(-0.05),
          transformAlignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          child: Text(
            'Everything',
            style: AppType.titleMedium.copyWith(color: palette.onAccent),
          ),
        ),
        SampleRow(
          children: <Widget>[
            alone(
              'margin',
              Container(
                margin: const EdgeInsets.all(12),
                color: palette.surfaceContainerHigh,
                child: text,
              ),
            ),
            alone(
              'padding',
              Container(
                padding: const EdgeInsets.all(16),
                color: palette.surfaceContainerHigh,
                child: text,
              ),
            ),
            alone(
              'decoration',
              Container(width: 96, height: 56, decoration: fill),
            ),
            alone(
              'foregroundDecoration',
              Container(
                width: 96,
                height: 56,
                color: palette.surfaceContainerHigh,
                foregroundDecoration: BoxDecoration(
                  border: Border.all(color: palette.accent, width: 4),
                ),
                alignment: Alignment.center,
                child: text,
              ),
            ),
            alone(
              'constraints',
              Container(
                constraints: const BoxConstraints.tightFor(
                  width: 120,
                  height: 40,
                ),
                color: palette.surfaceContainerHigh,
                child: text,
              ),
            ),
            alone(
              'transform',
              Container(
                width: 96,
                height: 56,
                color: palette.surfaceContainerHigh,
                transform: Matrix4.rotationZ(0.15),
                transformAlignment: Alignment.center,
                alignment: Alignment.center,
                child: text,
              ),
            ),
            alone(
              'alignment',
              Container(
                width: 96,
                height: 56,
                color: palette.surfaceContainerHigh,
                alignment: AlignmentDirectional.bottomEnd,
                child: text,
              ),
            ),
            alone(
              'clipBehavior',
              Container(
                width: 96,
                height: 56,
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  color: palette.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: OverflowBox(
                  maxWidth: 160,
                  maxHeight: 160,
                  child: Container(
                    width: 160,
                    height: 160,
                    color: palette.accent.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// SRF-F02: elevation with physical models, box shadows with each blur style, and shadows on a
/// circle and on a path.
class SrfF02 extends StatelessWidget {
  const SrfF02({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    const box = SizedBox(width: 56, height: 48);

    Widget shadowed(String name, List<BoxShadow> shadows) {
      return Labeled(
        name,
        child: DecoratedBox(
          key: Key('SRF-F02-shadow-$name'),
          decoration: BoxDecoration(
            color: palette.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.small),
            boxShadow: shadows,
          ),
          child: const SizedBox(width: 72, height: 48),
        ),
      );
    }

    const black = Color(0x55000000);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('PhysicalModel at elevations 0 to 24'),
        SampleRow(
          spacing: 16,
          children: <Widget>[
            for (final elevation in <double>[0, 1, 2, 4, 8, 12, 16, 24])
              Labeled(
                '${elevation.toInt()}',
                child: PhysicalModel(
                  key: Key('SRF-F02-elevation-${elevation.toInt()}'),
                  color: palette.surfaceContainerLowest,
                  elevation: elevation,
                  shadowColor: const Color(0xFF000000),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  child: box,
                ),
              ),
            Labeled(
              '8, accent shadow',
              child: PhysicalModel(
                key: const Key('SRF-F02-shadow-color'),
                color: palette.surfaceContainerLowest,
                elevation: 8,
                shadowColor: palette.accent,
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: box,
              ),
            ),
          ],
        ),
        const Caption('BoxShadow'),
        SampleRow(
          spacing: 16,
          children: <Widget>[
            shadowed('blur', const <BoxShadow>[
              BoxShadow(color: black, blurRadius: 12),
            ]),
            shadowed('spread', const <BoxShadow>[
              BoxShadow(color: black, spreadRadius: 4),
            ]),
            shadowed('offset', const <BoxShadow>[
              BoxShadow(color: black, offset: Offset(6, 6)),
            ]),
            shadowed('several', <BoxShadow>[
              BoxShadow(
                color: palette.accent.withValues(alpha: 0.5),
                blurRadius: 8,
                offset: const Offset(-4, -4),
              ),
              const BoxShadow(
                color: black,
                blurRadius: 8,
                offset: Offset(4, 4),
              ),
            ]),
            for (final style in BlurStyle.values)
              shadowed(style.name, <BoxShadow>[
                BoxShadow(
                  color: palette.accent,
                  blurRadius: 10,
                  spreadRadius: 1,
                  blurStyle: style,
                ),
              ]),
          ],
        ),
        const Caption('A shadow on a circle, and on paths'),
        SampleRow(
          spacing: 20,
          children: <Widget>[
            Labeled(
              'circle',
              child: PhysicalModel(
                key: const Key('SRF-F02-circle'),
                color: palette.accentContainer,
                shape: BoxShape.circle,
                elevation: 8,
                shadowColor: const Color(0xFF000000),
                child: const SizedBox(width: 56, height: 56),
              ),
            ),
            Labeled(
              'star',
              child: PhysicalShape(
                key: const Key('SRF-F02-star'),
                clipper: const ShapeBorderClipper(
                  shape: StarBorder(points: 5, innerRadiusRatio: 0.45),
                ),
                color: palette.accent,
                elevation: 8,
                shadowColor: const Color(0xFF000000),
                child: const SizedBox(width: 64, height: 64),
              ),
            ),
            Labeled(
              'triangle path',
              child: PhysicalShape(
                key: const Key('SRF-F02-path'),
                clipper: const _TriangleClipper(),
                color: palette.secondary,
                elevation: 8,
                shadowColor: const Color(0xFF000000),
                child: const SizedBox(width: 64, height: 56),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A triangle, as a path of the app's own.
class _TriangleClipper extends CustomClipper<Path> {
  const _TriangleClipper();

  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_TriangleClipper oldClipper) => false;
}

/// SRF-F05: the placeholder box, the error box, and a widget that throws while it builds so
/// the framework puts its error box in its place.
class SrfF05 extends StatefulWidget {
  const SrfF05({super.key});

  @override
  State<SrfF05> createState() => _SrfF05State();
}

class _SrfF05State extends State<SrfF05> {
  bool _throwing = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Placeholder'),
        Placeholder(
          key: const Key('SRF-F05-placeholder'),
          fallbackHeight: 72,
          color: palette.outline,
        ),
        const Caption('ErrorWidget, made directly'),
        SizedBox(
          height: 72,
          child: ErrorWidget(
            FlutterError('A made-up error, shown on purpose.'),
          ),
        ),
        const Caption('A widget that throws while it builds'),
        SizedBox(
          key: const Key('SRF-F05-thrower'),
          height: 72,
          child: _throwing
              ? const _Thrower()
              : const Center(child: Text('Builds fine')),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('SRF-F05-throw'),
            label: _throwing ? 'Build it again' : 'Throw while building',
            onPressed: () => setState(() => _throwing = !_throwing),
          ),
        ),
        Readout('Throwing: ${_throwing ? 'yes' : 'no'}'),
      ],
    );
  }
}

/// Throws in build, on purpose, so the framework shows its error box: red with text in a
/// debug build, grey in a release build.
class _Thrower extends StatelessWidget {
  const _Thrower();

  @override
  Widget build(BuildContext context) {
    throw StateError('This widget fails to build on purpose.');
  }
}
