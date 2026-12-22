import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// SRF-01, SRF-02, SRF-11 and SRF-54: surfaces, cards, a scrim and blurred panels.

/// A caption over one sample, so each small box tests one thing.
class Labeled extends StatelessWidget {
  const Labeled(this.caption, {super.key, required this.child});

  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[Caption(caption), child],
    );
  }
}

/// SRF-01: surfaces, of each Material type, at five elevations, with a shape and a border,
/// and a transparent one. Under Cupertino: boxes, and the popup surface.
class Srf01 extends StatelessWidget {
  const Srf01({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return switch (set) {
      CatalogSet.material => _material(palette),
      CatalogSet.cupertino => _cupertino(palette),
    };
  }

  Widget _label(String text) =>
      Center(child: Text(text, style: AppType.labelSmall));

  Widget _material(Palette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Each MaterialType'),
        SampleRow(
          children: <Widget>[
            for (final type in m.MaterialType.values)
              m.Material(
                key: Key('SRF-01-type-${type.name}'),
                type: type,
                elevation: 2,
                color: type == m.MaterialType.transparency
                    ? null
                    : palette.surfaceContainerHigh,
                child: SizedBox(
                  width: type == m.MaterialType.circle ? 64 : 88,
                  height: 64,
                  child: _label(type.name),
                ),
              ),
          ],
        ),
        const Caption('Elevation 0, 1, 3, 6 and 12, with a surface tint'),
        SampleRow(
          children: <Widget>[
            for (final elevation in <double>[0, 1, 3, 6, 12])
              m.Material(
                key: Key('SRF-01-elevation-${elevation.toInt()}'),
                elevation: elevation,
                color: palette.background,
                surfaceTintColor: palette.accent,
                shadowColor: const Color(0xFF000000),
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: _label('${elevation.toInt()}'),
                ),
              ),
          ],
        ),
        const Caption('A shape, and a shape with a border'),
        SampleRow(
          children: <Widget>[
            m.Material(
              key: const Key('SRF-01-shape'),
              elevation: 3,
              color: palette.accentContainer,
              shape: const BeveledRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
              child: SizedBox(width: 120, height: 56, child: _label('Beveled')),
            ),
            m.Material(
              key: const Key('SRF-01-border'),
              color: palette.surfaceContainerLow,
              shape: StadiumBorder(
                side: BorderSide(color: palette.outline, width: 2),
              ),
              child: SizedBox(
                width: 120,
                height: 56,
                child: _label('Bordered'),
              ),
            ),
          ],
        ),
        const Caption('A transparent surface over a pattern'),
        _transparentOver(
          palette,
          m.Material(
            key: const Key('SRF-01-transparent'),
            color: const Color(0x00000000),
            child: SizedBox(
              width: 120,
              height: 56,
              child: _label('Transparent'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cupertino(Palette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('DecoratedBox: plain, rounded, with a border'),
        SampleRow(
          children: <Widget>[
            DecoratedBox(
              key: const Key('SRF-01-plain'),
              decoration: BoxDecoration(color: palette.surfaceContainerHigh),
              child: SizedBox(width: 88, height: 56, child: _label('Plain')),
            ),
            DecoratedBox(
              key: const Key('SRF-01-rounded'),
              decoration: BoxDecoration(
                color: palette.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
              child: SizedBox(width: 88, height: 56, child: _label('Rounded')),
            ),
            DecoratedBox(
              key: const Key('SRF-01-border'),
              decoration: BoxDecoration(
                color: palette.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.small),
                border: Border.all(color: palette.outline, width: 2),
              ),
              child: SizedBox(width: 88, height: 56, child: _label('Bordered')),
            ),
          ],
        ),
        const Caption('Five shadow strengths'),
        SampleRow(
          children: <Widget>[
            for (final (i, blur) in <double>[0, 2, 6, 12, 24].indexed)
              DecoratedBox(
                key: Key('SRF-01-shadow-$i'),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  boxShadow: <BoxShadow>[
                    if (blur > 0)
                      BoxShadow(
                        color: const Color(0x33000000),
                        blurRadius: blur,
                        offset: Offset(0, blur / 3),
                      ),
                  ],
                ),
                child: SizedBox(width: 52, height: 52, child: _label('$i')),
              ),
          ],
        ),
        const Caption('CupertinoPopupSurface: painted, and not painted'),
        _transparentOver(
          palette,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              c.CupertinoPopupSurface(
                key: const Key('SRF-01-popup'),
                child: SizedBox(
                  width: 110,
                  height: 56,
                  child: _label('Painted'),
                ),
              ),
              const SizedBox(width: 12),
              c.CupertinoPopupSurface(
                key: const Key('SRF-01-popup-unpainted'),
                isSurfacePainted: false,
                child: SizedBox(
                  width: 110,
                  height: 56,
                  child: _label('Not painted'),
                ),
              ),
            ],
          ),
        ),
        const Caption('A transparent box'),
        _transparentOver(
          palette,
          SizedBox(
            key: const Key('SRF-01-transparent'),
            width: 120,
            height: 56,
            child: ColoredBox(
              color: const Color(0x00000000),
              child: _label('Transparent'),
            ),
          ),
        ),
      ],
    );
  }

  /// Puts a sample over a striped box, so whatever shows through it can be seen.
  Widget _transparentOver(Palette palette, Widget child) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            palette.accentContainer,
            palette.surfaceContainerHighest,
          ],
          stops: const <double>[0.5, 0.5],
          tileMode: TileMode.repeated,
          end: const Alignment(-0.9, -0.8),
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

/// SRF-02: cards with a title, a text and a button, and one that is tapped as a whole.
class Srf02 extends StatefulWidget {
  const Srf02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf02> createState() => _Srf02State();
}

class _Srf02State extends State<Srf02> {
  String _last = 'none';

  void _press(String what) => setState(() => _last = what);

  Widget _content(String title, Widget button) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppType.titleMedium),
          const SizedBox(height: 4),
          Text(
            'A short text about the card, on two lines when the card is narrow.',
            style: AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Align(alignment: AlignmentDirectional.centerEnd, child: button),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Last: $_last'),
      ],
    );
  }

  List<Widget> _material() {
    m.TextButton button(String name) => m.TextButton(
      onPressed: () => _press('$name button'),
      child: const Text('Open'),
    );
    return <Widget>[
      const Caption('Card'),
      m.Card(
        key: const Key('SRF-02-elevated'),
        child: _content('Elevated card', button('Elevated')),
      ),
      const Caption('Card.filled'),
      m.Card.filled(
        key: const Key('SRF-02-filled'),
        child: _content('Filled card', button('Filled')),
      ),
      const Caption('Card.outlined'),
      m.Card.outlined(
        key: const Key('SRF-02-outlined'),
        child: _content('Outlined card', button('Outlined')),
      ),
      const Caption('A card tapped as a whole'),
      m.Card(
        key: const Key('SRF-02-tappable'),
        clipBehavior: Clip.antiAlias,
        child: m.InkWell(
          onTap: () => _press('Tappable card'),
          child: _content('Tap anywhere', const Icon(m.Icons.chevron_right)),
        ),
      ),
    ];
  }

  List<Widget> _cupertino() {
    final palette = Palette.of(context);
    final decoration = BoxDecoration(
      color: palette.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x22000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
    return <Widget>[
      const Caption('A rounded DecoratedBox with a shadow'),
      DecoratedBox(
        key: const Key('SRF-02-card'),
        decoration: decoration,
        child: _content(
          'Card',
          c.CupertinoButton(
            onPressed: () => _press('Card button'),
            child: const Text('Open'),
          ),
        ),
      ),
      const Caption('A card tapped as a whole'),
      GestureDetector(
        key: const Key('SRF-02-tappable'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _press('Tappable card'),
        child: DecoratedBox(
          decoration: decoration,
          child: _content(
            'Tap anywhere',
            const Icon(c.CupertinoIcons.chevron_forward),
          ),
        ),
      ),
    ];
  }
}

/// SRF-11: a dimmed layer over a card, which a tap removes. Base widgets, the same in both
/// catalogs.
class Srf11 extends StatefulWidget {
  const Srf11({super.key});

  @override
  State<Srf11> createState() => _Srf11State();
}

class _Srf11State extends State<Srf11> with SingleTickerProviderStateMixin {
  bool _barrier = true;
  bool _colored = false;
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  int _dismissed = 0;

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Widget _card(Palette palette, String text) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: SizedBox(
        height: 96,
        child: Center(child: Text(text, style: AppType.titleMedium)),
      ),
    );
  }

  Widget _stack(Palette palette, String text, Widget? scrim) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.medium),
      child: Stack(
        children: <Widget>[
          _card(palette, text),
          if (scrim != null) Positioned.fill(child: scrim),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('ModalBarrier: tap it to remove it'),
        _stack(
          palette,
          'Under a ModalBarrier',
          _barrier
              ? ModalBarrier(
                  key: const Key('SRF-11-scrim'),
                  color: palette.scrim,
                  onDismiss: () => setState(() {
                    _barrier = false;
                    _dismissed++;
                  }),
                )
              : null,
        ),
        const Caption('AnimatedModalBarrier: it fades in and out'),
        _stack(
          palette,
          'Under an AnimatedModalBarrier',
          AnimatedModalBarrier(
            key: const Key('SRF-11-animated'),
            color: _fade.drive(
              ColorTween(begin: const Color(0x00000000), end: palette.scrim),
            ),
            dismissible: true,
            onDismiss: () {
              _fade.reverse();
              setState(() => _dismissed++);
            },
          ),
        ),
        const Caption('A ColoredBox over the card, with a tap that removes it'),
        _stack(
          palette,
          'Under a ColoredBox',
          _colored
              ? GestureDetector(
                  key: const Key('SRF-11-colored'),
                  onTap: () => setState(() {
                    _colored = false;
                    _dismissed++;
                  }),
                  child: ColoredBox(color: palette.scrim),
                )
              : null,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('SRF-11-open'),
            label: 'Dim all three',
            onPressed: () {
              _fade.forward();
              setState(() {
                _barrier = true;
                _colored = true;
              });
            },
          ),
        ),
        Readout('Removed: $_dismissed'),
      ],
    );
  }
}

/// SRF-54: panels that blur what is behind them, over a photo and over text.
class Srf54 extends StatelessWidget {
  const Srf54({super.key, required this.set});

  final CatalogSet set;

  static const List<double> _strengths = <double>[2, 6, 12];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final photo = demoImage('catalog-photo-01');
    Widget photoBehind() => photo == null
        ? ColoredBox(color: palette.accentContainer)
        : Image.network(
            photo,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) =>
                ColoredBox(color: palette.accentContainer),
          );
    Widget textBehind() => ColoredBox(
      color: palette.surfaceContainerLowest,
      child: Text(
        'Text behind the glass. ' * 12,
        overflow: TextOverflow.clip,
        style: AppType.bodyMedium.copyWith(color: palette.onSurface),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('BackdropFilter over a photo: blur 2, 6 and 12'),
        _panels(
          palette,
          'photo',
          photoBehind(),
          (sigma) => const Color(0x22FFFFFF),
        ),
        const Caption('BackdropFilter over text: blur 2, 6 and 12'),
        _panels(
          palette,
          'text',
          textBehind(),
          (sigma) => const Color(0x00000000),
        ),
        const Caption('With a tint'),
        _panels(
          palette,
          'tint',
          photoBehind(),
          (sigma) => palette.accent.withValues(alpha: 0.35),
        ),
        const Caption('BackdropGroup: three panels share one backdrop'),
        SizedBox(
          height: 100,
          child: BackdropGroup(
            child: Stack(
              children: <Widget>[
                Positioned.fill(child: photoBehind()),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    key: const Key('SRF-54-group'),
                    children: <Widget>[
                      for (var i = 0; i < 3; i++) ...<Widget>[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppRadius.small,
                            ),
                            child: BackdropFilter.grouped(
                              filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: const ColoredBox(
                                color: Color(0x22FFFFFF),
                                child: Center(child: Text('Grouped')),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (set == CatalogSet.cupertino) ...<Widget>[
          const Caption('CupertinoPopupSurface over a photo'),
          SizedBox(
            height: 100,
            child: Stack(
              children: <Widget>[
                Positioned.fill(child: photoBehind()),
                Center(
                  child: c.CupertinoPopupSurface(
                    key: const Key('SRF-54-popup'),
                    child: const SizedBox(
                      width: 180,
                      height: 60,
                      child: Center(child: Text('Popup surface')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Three panels, one per strength, over the same background.
  Widget _panels(
    Palette palette,
    String part,
    Widget behind,
    Color Function(double sigma) tint,
  ) {
    final strengths = part == 'tint' ? <double>[8] : _strengths;
    return SizedBox(
      height: 100,
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: ClipRect(child: behind)),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: <Widget>[
                for (final (i, sigma) in strengths.indexed) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      key: Key('SRF-54-$part-${sigma.toInt()}'),
                      borderRadius: BorderRadius.circular(AppRadius.small),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(
                          sigmaX: sigma,
                          sigmaY: sigma,
                        ),
                        child: ColoredBox(
                          color: tint(sigma),
                          child: Center(
                            child: Text(
                              '${sigma.toInt()}',
                              style: AppType.titleMedium,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
