import 'package:vector_graphics/vector_graphics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'tiles.dart';

/// The drawing of GFX-F01 as a string: the same shapes as the bundled file, in other colors.
const String _svgString = '''
<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">
  <rect x="6" y="6" width="84" height="84" rx="18" fill="#FFE1D6" stroke="#3A0F00" stroke-width="4"/>
  <circle cx="34" cy="38" r="14" fill="#121212"/>
  <path d="M18 76 L42 50 L58 66 L66 58 L80 76 Z" fill="#FF4B1F"/>
</svg>
''';

/// GFX-F01: SVG drawings. Each is painted as one picture, with no widgets for its shapes.
class GfxF01 extends StatelessWidget {
  const GfxF01({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget failed(BuildContext context, Object error, StackTrace stack) =>
        const GfxSlot('Could not draw', error: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-F01-asset'),
              label: 'SvgPicture.asset',
              width: 88,
              height: 88,
              child: SvgPicture.asset(
                GfxAssets.svg,
                semanticsLabel: 'A framed picture of a sun over hills',
                errorBuilder: failed,
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-F01-string'),
              label: 'SvgPicture.string',
              width: 88,
              height: 88,
              child: SvgPicture.string(_svgString, errorBuilder: failed),
            ),
            GfxTile(
              tileKey: const Key('GFX-F01-tinted'),
              label: 'colorFilter',
              width: 88,
              height: 88,
              child: SvgPicture.asset(
                GfxAssets.svg,
                colorFilter: ColorFilter.mode(palette.accent, BlendMode.srcIn),
                errorBuilder: failed,
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-F01-vector-graphic'),
              label: 'VectorGraphic',
              width: 88,
              height: 88,
              // The widget of vector_graphics, given a loader that turns the SVG into its
              // binary form while the app runs.
              child: VectorGraphic(
                loader: const SvgAssetLoader(GfxAssets.svg),
                errorBuilder: failed,
              ),
            ),
          ],
        ),
        const Caption('SvgPicture.network'),
        const PlatformNote(
          'Not built yet: the demo pictures have no SVG address, so there is no '
          'drawing to load by URL.',
        ),
        const Caption('A drawing compiled at build time'),
        const PlatformNote(
          'Not built yet: a compiled .vec file needs a build step that turns the '
          'SVG into it, and the app has none. VectorGraphic above compiles the '
          'same file while the app runs instead.',
        ),
      ],
    );
  }
}

/// GFX-F02: animated pictures. Off, each shows its first frame and holds still; the switch
/// lets them play.
class GfxF02 extends StatefulWidget {
  const GfxF02({super.key});

  @override
  State<GfxF02> createState() => _GfxF02State();
}

class _GfxF02State extends State<GfxF02> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // An image pauses on the frame it shows while tickers are off.
        TickerMode(
          enabled: _playing,
          child: SampleRow(
            children: <Widget>[
              GfxTile(
                tileKey: const Key('GFX-F02-gif'),
                label: 'Animated GIF',
                width: 96,
                height: 96,
                child: Image.asset(GfxAssets.gif),
              ),
              GfxTile(
                tileKey: const Key('GFX-F02-webp'),
                label: 'Animated WebP',
                width: 96,
                height: 96,
                child: Image.asset(GfxAssets.webp),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        RowSwitch(
          key: const Key('GFX-F02-play'),
          label: 'Play the pictures',
          value: _playing,
          onChanged: (value) => setState(() => _playing = value),
        ),
        Readout(_playing ? 'Playing' : 'Still: the first frame'),
      ],
    );
  }
}

/// GFX-F03: a card the framework draws as one picture while a switch is on, as page
/// transitions do with `SnapshotWidget`.
class GfxF03 extends StatefulWidget {
  const GfxF03({super.key});

  @override
  State<GfxF03> createState() => _GfxF03State();
}

class _GfxF03State extends State<GfxF03> {
  final SnapshotController _controller = SnapshotController();
  int _taps = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SnapshotWidget(
          key: const Key('GFX-F03-snapshot'),
          controller: _controller,
          mode: SnapshotMode.permissive,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Row(
              children: <Widget>[
                const GfxCard(width: 56),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Taps: $_taps. While the switch is on, this card is one '
                    'picture and does not change.',
                    style: AppType.bodyMedium.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('GFX-F03-tap'),
            label: 'Add a tap',
            onPressed: () => setState(() => _taps += 1),
          ),
        ),
        const SizedBox(height: 8),
        RowSwitch(
          key: const Key('GFX-F03-switch'),
          label: 'Draw the card as a picture',
          value: _controller.allowSnapshotting,
          onChanged: (value) {
            setState(() {
              if (value) {
                // A new picture is taken when snapshotting starts.
                _controller.clear();
              }
              _controller.allowSnapshotting = value;
            });
          },
        ),
        Readout(
          _controller.allowSnapshotting ? 'Snapshot: on' : 'Snapshot: off',
        ),
      ],
    );
  }
}

/// GFX-F04: widgets the framework draws with code of its own.
class GfxF04 extends StatelessWidget {
  const GfxF04({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SampleRow(
      spacing: 8,
      children: <Widget>[
        const GfxTile(
          tileKey: Key('GFX-F04-flutter-logo'),
          label: 'FlutterLogo',
          child: FlutterLogo(size: 56),
        ),
        const GfxTile(
          tileKey: Key('GFX-F04-flutter-logo-text'),
          label: 'FlutterLogo, horizontal',
          width: 140,
          child: FlutterLogo(size: 56, style: FlutterLogoStyle.horizontal),
        ),
        const GfxTile(
          tileKey: Key('GFX-F04-placeholder'),
          label: 'Placeholder',
          child: Placeholder(),
        ),
        GfxTile(
          tileKey: const Key('GFX-F04-grid-paper'),
          label: 'GridPaper',
          child: GridPaper(color: palette.accent, interval: 40),
        ),
        GfxTile(
          tileKey: const Key('GFX-F04-banner'),
          label: 'Banner',
          child: Banner(
            message: 'NEW',
            location: BannerLocation.topEnd,
            color: palette.accent,
            child: ColoredBox(color: palette.surfaceContainerHigh),
          ),
        ),
        GfxTile(
          tileKey: const Key('GFX-F04-checked-mode-banner'),
          label: 'CheckedModeBanner',
          child: CheckedModeBanner(
            child: ColoredBox(color: palette.surfaceContainerHigh),
          ),
        ),
      ],
    );
  }
}
