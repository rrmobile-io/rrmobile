import '../sections.dart';
import 'gfx/canvas.dart';
import 'gfx/decoration.dart';
import 'gfx/effects.dart';
import 'gfx/flutter_only.dart';
import 'gfx/images.dart';
import 'gfx/network.dart';
import 'gfx/runtime.dart';

/// The GFX section: images and graphics, in the order of the catalog list.
final SectionContent gfxSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'GFX-01',
      title: 'Image from resources',
      note: 'Pictures bundled with the app, drawn by Image.asset and its providers.',
      builder: (context, set) => const Gfx01(),
    ),
    CatalogRow(
      id: 'GFX-02',
      title: 'Image clipped',
      builder: (context, set) => Gfx02(set: set),
    ),
    CatalogRow(
      id: 'GFX-03',
      title: 'Network image',
      note:
          'Each loader shows a photo by URL. The slow one is held back three '
          'seconds by the server, and the last two fail on purpose.',
      builder: (context, set) => const Gfx03(),
    ),
    CatalogRow(
      id: 'GFX-04',
      title: 'Network image with a sensitive URL',
      note:
          'The first address carries a made-up token and user in its query, as '
          'signed addresses do; the second picture is sent with a made-up header. '
          'The server ignores both. The text below is ordinary text.',
      builder: (context, set) => const Gfx04(),
    ),
    CatalogRow(
      id: 'GFX-05',
      title: 'Runtime image',
      note:
          'Pictures that exist only in memory, with no file and no address. The '
          'pattern looks like a QR code and encodes nothing.',
      builder: (context, set) => const Gfx05(),
    ),
    CatalogRow(
      id: 'GFX-06',
      title: 'Animated vector drawable',
      note: 'Tap an icon to play it to its other state.',
      builder: (context, set) => Gfx06(set: set),
    ),
    CatalogRow(
      id: 'GFX-07',
      title: 'Canvas',
      note: 'Everything here is painted by a CustomPainter, with no widgets inside.',
      builder: (context, set) => const Gfx07(),
    ),
    CatalogRow(
      id: 'GFX-08',
      title: 'Effects on an ordinary view',
      builder: (context, set) => const Gfx08(),
    ),
    CatalogRow(
      id: 'GFX-09',
      title: 'Transforms and layers',
      builder: (context, set) => const Gfx09(),
    ),
    CatalogRow(
      id: 'GFX-10',
      title: 'Backgrounds',
      builder: (context, set) => const Gfx10(),
    ),
    CatalogRow(
      id: 'GFX-11',
      title: 'Borders',
      builder: (context, set) => const Gfx11(),
    ),
    CatalogRow(
      id: 'GFX-12',
      title: 'Shapes',
      builder: (context, set) => const Gfx12(),
    ),
    CatalogRow(
      id: 'GFX-51',
      title: 'TimelineView',
      note: 'The painter redraws on every frame with no rebuild.',
      builder: (context, set) => const Gfx51(),
    ),
    CatalogRow(
      id: 'GFX-52',
      title: 'Shader effects',
      builder: (context, set) => const Gfx52(),
    ),
    CatalogRow(
      id: 'GFX-53',
      title: 'Colors',
      builder: (context, set) => Gfx53(set: set),
    ),
    CatalogRow(
      id: 'GFX-F01',
      title: 'SVG',
      note: 'The same drawing from a file and from a string, painted as a picture.',
      builder: (context, set) => const GfxF01(),
    ),
    CatalogRow(
      id: 'GFX-F02',
      title: 'Pictures that play',
      builder: (context, set) => const GfxF02(),
    ),
    CatalogRow(
      id: 'GFX-F03',
      title: 'A widget drawn as a picture',
      builder: (context, set) => const GfxF03(),
    ),
    CatalogRow(
      id: 'GFX-F04',
      title: 'Widgets the framework draws in code',
      note: 'CheckedModeBanner shows only in a debug build.',
      builder: (context, set) => const GfxF04(),
    ),
  ],
);
