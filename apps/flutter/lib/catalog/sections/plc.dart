import '../sections.dart';
import 'plc/dom_elements.dart';
import 'plc/drawn.dart';
import 'plc/maps.dart';
import 'plc/media.dart';
import 'plc/native_views.dart';
import 'plc/web_views.dart';

/// The PLC section: content Flutter does not draw as widgets. Each row decides at run time
/// whether this platform has what it needs, and shows a note where it does not.
final SectionContent plcSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'PLC-01',
      title: 'AndroidView',
      note:
          "Two views written in the app's own native code: a text view, and a view that "
          'draws five circles itself. A tap on the circles moves their colors along. Flutter '
          'leaves a hole in its picture where each one shows.',
      builder: (context, set) => const Plc01(),
    ),
    CatalogRow(
      id: 'PLC-02',
      title: 'Compose and SwiftUI inside a platform view',
      note:
          'A small Compose screen on Android and a small SwiftUI screen on iOS, each with a '
          'text, a field and a button, inside the Flutter screen.',
      builder: (context, set) => const Plc02(),
    ),
    CatalogRow(
      id: 'PLC-03',
      title: 'WebView',
      note:
          'A page bundled with the app: a heading, a list, two text fields, a part that '
          'opens and a frame, in the web view of each package. To Flutter the web view is '
          'one native view, which draws and scrolls the page.',
      builder: (context, set) => const Plc03(),
    ),
    CatalogRow(
      id: 'PLC-04',
      title: 'Map',
      note:
          "The shop's six stores, with a line between them. flutter_map is drawn by Flutter "
          "from tile pictures; Google's map is a native view that draws its own tiles.",
      builder: (context, set) => const Plc04(),
    ),
    CatalogRow(
      id: 'PLC-05',
      title: 'Video',
      note:
          'The clip bundled with the app, with no sound. Its pictures are not widgets: they '
          'come through a Texture, or a <video> element on the web.',
      builder: (context, set) => Plc05(set: set),
    ),
    CatalogRow(
      id: 'PLC-06',
      title: 'Camera preview',
      note:
          "The camera's live picture, drawn by the camera into a texture. Nothing is taken "
          'or saved. The app asks for the camera only when Start is pressed.',
      builder: (context, set) => const Plc06(),
    ),
    CatalogRow(
      id: 'PLC-07',
      title: 'Lottie',
      note:
          "The shop's order-confirmed animation. The lottie package reads a JSON file and "
          'paints every frame on a canvas.',
      builder: (context, set) => const Plc07(),
    ),
    CatalogRow(
      id: 'PLC-08',
      title: 'Charts drawn by a library',
      note:
          'A made-up week of orders. fl_chart paints the charts on a canvas, so the recorder '
          'finds a canvas, not bars and labels.',
      builder: (context, set) => const Plc08(),
    ),
    CatalogRow(
      id: 'PLC-10',
      title: 'A real website',
      note:
          "$website, loaded from the network. The page is not the app's: it comes from "
          'another server, with whatever that server sends.',
      builder: (context, set) => const Plc10(),
    ),
    CatalogRow(
      id: 'PLC-F01',
      title: 'A native view among Flutter widgets',
      note:
          'The native label of PLC-01 with Flutter widgets under it and over it, in every '
          'fifth row of a list, with rounded corners, half see-through and turned.',
      builder: (context, set) => const PlcF01(),
    ),
    CatalogRow(
      id: 'PLC-F02',
      title: 'DOM elements in the page',
      note:
          'A <div> with text, an <input> and a <select> that the browser draws inside the '
          'Flutter page.',
      builder: (context, set) => const PlcF02(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'PLC-10-site': CatalogDemo(
      title: 'A real website',
      builder: (context, set) => const WebsiteScreen(),
    ),
  },
);
