import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'tiles.dart';

/// GFX-01: bundled pictures, drawn each way an `Image` can draw them.
class Gfx01 extends StatefulWidget {
  const Gfx01({super.key});

  @override
  State<Gfx01> createState() => _Gfx01State();
}

class _Gfx01State extends State<Gfx01> {
  /// The bytes of a bundled picture, read once, for `Image.memory`.
  Uint8List? _bytes;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_asked) {
      _asked = true;
      DefaultAssetBundle.of(context).load(GfxAssets.pattern).then((data) {
        if (mounted) {
          setState(() => _bytes = data.buffer.asUint8List());
        }
      }, onError: (Object _) {});
    }
  }

  static const Map<BoxFit, String> _fits = <BoxFit, String>{
    BoxFit.fill: 'fill',
    BoxFit.contain: 'contain',
    BoxFit.cover: 'cover',
    BoxFit.fitWidth: 'fitWidth',
    BoxFit.fitHeight: 'fitHeight',
    BoxFit.none: 'none',
    BoxFit.scaleDown: 'scaleDown',
  };

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption(
          'Image.asset with each BoxFit, in a box of another shape',
        ),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final fit in _fits.entries)
              GfxTile(
                tileKey: Key('GFX-01-fit-${fit.value}'),
                label: fit.value,
                width: 72,
                height: 56,
                child: Image.asset(GfxAssets.pattern, fit: fit.key),
              ),
          ],
        ),
        const Caption('An alignment, a repeat and a tint'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-01-alignment'),
              label: 'bottom end',
              child: Image.asset(
                GfxAssets.bag,
                fit: BoxFit.none,
                alignment: AlignmentDirectional.bottomEnd,
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-01-repeat'),
              label: 'ImageRepeat.repeat',
              child: Image.asset(
                GfxAssets.tile,
                repeat: ImageRepeat.repeat,
                fit: BoxFit.none,
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-01-tint'),
              label: 'color, srcIn',
              child: Image.asset(
                GfxAssets.bag,
                color: palette.accent,
                colorBlendMode: BlendMode.srcIn,
              ),
            ),
            GfxTile(
              tileKey: const Key('GFX-01-multiply'),
              label: 'color, multiply',
              child: Image.asset(
                GfxAssets.pattern,
                fit: BoxFit.cover,
                color: palette.accent,
                colorBlendMode: BlendMode.multiply,
              ),
            ),
          ],
        ),
        Caption(
          'AssetImage picks the variant for this screen '
          '(${ratio.toStringAsFixed(1)}x); ExactAssetImage takes one file',
        ),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            const GfxTile(
              tileKey: Key('GFX-01-asset-image'),
              label: 'AssetImage',
              width: 64,
              height: 48,
              child: Image(image: AssetImage(GfxAssets.bag)),
            ),
            for (final scale in <int>[1, 2, 3])
              GfxTile(
                tileKey: Key('GFX-01-exact-${scale}x'),
                label: 'Exact ${scale}x',
                width: 64,
                height: 48,
                child: Image(
                  image: ExactAssetImage(
                    scale == 1
                        ? GfxAssets.bag
                        : 'assets/catalog/gfx/$scale.0x/catalog_bag.png',
                    scale: scale.toDouble(),
                  ),
                ),
              ),
          ],
        ),
        const Caption('A 16 pixel picture stretched with centerSlice'),
        GfxTile(
          tileKey: const Key('GFX-01-center-slice'),
          label: 'centerSlice',
          width: 200,
          height: 48,
          framed: false,
          child: Image.asset(
            GfxAssets.tile,
            centerSlice: const Rect.fromLTWH(5, 5, 6, 6),
            fit: BoxFit.fill,
          ),
        ),
        const Caption('Image.memory, from the bytes of a bundled file'),
        GfxTile(
          tileKey: const Key('GFX-01-memory'),
          label: _bytes == null
              ? 'Reading the bytes'
              : '${_bytes!.length} bytes',
          width: 120,
          height: 80,
          child: _bytes == null
              ? const GfxSlot('Reading')
              : Image.memory(_bytes!, fit: BoxFit.cover),
        ),
        const Caption('Image.file'),
        const PlatformNote(
          'Image.file needs a File from dart:io, which the app does not import '
          'so that it builds for the web. The web has no files to read this way.',
        ),
      ],
    );
  }
}

/// GFX-02: a photo cut to a shape, and a photo as a box's background.
class Gfx02 extends StatelessWidget {
  const Gfx02({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final url = demoImage('catalog-photo-01')!;
    final palette = Palette.of(context);
    Widget photo() => Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) =>
          const GfxSlot('No photo', error: true),
    );
    final image = DecorationImage(
      image: NetworkImage(url),
      fit: BoxFit.cover,
      onError: (error, stack) {},
    );
    return SampleRow(
      spacing: 10,
      children: <Widget>[
        GfxTile(
          tileKey: const Key('GFX-02-circle'),
          label: 'ClipOval',
          width: 72,
          framed: false,
          child: ClipOval(child: photo()),
        ),
        GfxTile(
          tileKey: const Key('GFX-02-rounded'),
          label: 'ClipRRect',
          width: 72,
          framed: false,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            child: photo(),
          ),
        ),
        GfxTile(
          tileKey: const Key('GFX-02-star'),
          label: 'ClipPath, star',
          width: 72,
          framed: false,
          child: ClipPath(
            clipper: const ShapeBorderClipper(
              shape: StarBorder(points: 5, innerRadiusRatio: 0.5),
            ),
            child: photo(),
          ),
        ),
        if (set == CatalogSet.material)
          GfxTile(
            tileKey: const Key('GFX-02-avatar'),
            label: 'CircleAvatar',
            width: 72,
            framed: false,
            child: Center(
              child: m.CircleAvatar(
                radius: 32,
                backgroundImage: NetworkImage(url),
                onBackgroundImageError: (error, stack) {},
              ),
            ),
          ),
        GfxTile(
          tileKey: const Key('GFX-02-box-background'),
          label: 'BoxDecoration image',
          width: 120,
          framed: false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              image: image,
              borderRadius: BorderRadius.circular(AppRadius.medium),
              border: Border.all(color: palette.outline, width: 2),
            ),
          ),
        ),
        GfxTile(
          tileKey: const Key('GFX-02-shape-background'),
          label: 'ShapeDecoration image',
          width: 120,
          framed: false,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              image: image,
              shape: const RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
