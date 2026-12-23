import '../catalog_set.dart';
import '../sections.dart';
import 'ovl/dialogs.dart';
import 'ovl/pickers.dart';
import 'ovl/popups.dart';
import 'ovl/sheets.dart';
import 'ovl/system.dart';

/// The OVL section: dialogs, popups, menus, sheets, pickers, tips, snackbars and the screens
/// the system shows. In Flutter each of these, but the system's, is an entry in the
/// navigator's Overlay, in the same widget tree as the page. Each opens from a button in its
/// row, never by itself.
final SectionContent ovlSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'OVL-01',
      title: 'alert',
      builder: (context, set) => Ovl01(set: set),
    ),
    CatalogRow(
      id: 'OVL-02',
      title: 'Dialog',
      builder: (context, set) => Ovl02(set: set),
    ),
    CatalogRow(
      id: 'OVL-03',
      title: 'Popup',
      note: 'Scroll the page while a popup is open: the one placed by a LayerLink follows its button.',
      builder: (context, set) => Ovl03(set: set),
    ),
    CatalogRow(
      id: 'OVL-04',
      title: 'Menu, contextMenu',
      builder: (context, set) => Ovl04(set: set),
    ),
    CatalogRow(
      id: 'OVL-05',
      title: 'State inside a menu',
      builder: (context, set) => Ovl05(set: set),
    ),
    CatalogRow(
      id: 'OVL-06',
      title: 'sheet',
      builder: (context, set) => Ovl06(set: set),
    ),
    CatalogRow(
      id: 'OVL-07',
      title: 'A sheet the screen stays usable under',
      builder: (context, set) => Ovl07(set: set),
    ),
    CatalogRow(
      id: 'OVL-08',
      title: 'DatePicker for dates',
      builder: (context, set) => Ovl08(set: set),
    ),
    CatalogRow(
      id: 'OVL-09',
      title: 'DatePicker for times',
      builder: (context, set) => Ovl09(set: set),
    ),
    CatalogRow(
      id: 'OVL-10',
      title: 'Wheels',
      builder: (context, set) => Ovl10(set: set),
    ),
    CatalogRow(
      id: 'OVL-11',
      title: 'Tips',
      note: 'With a mouse, every tip also shows on hover.',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Ovl11(),
    ),
    CatalogRow(
      id: 'OVL-12',
      title: 'A tooltip of the app\'s own',
      builder: (context, set) => const Ovl12(),
    ),
    CatalogRow(
      id: 'OVL-13',
      title: 'Snackbar, SnackbarHost',
      builder: (context, set) => switch (set) {
        CatalogSet.material => const Ovl13Material(),
        CatalogSet.cupertino => const Ovl13Cupertino(),
      },
    ),
    CatalogRow(
      id: 'OVL-14',
      title: 'System overlays',
      builder: (context, set) => const Ovl14(),
    ),
    CatalogRow(
      id: 'OVL-51',
      title: 'confirmationDialog',
      builder: (context, set) => Ovl51(set: set),
    ),
    CatalogRow(
      id: 'OVL-53',
      title: 'Presentation options',
      builder: (context, set) => Ovl53(set: set),
    ),
    CatalogRow(
      id: 'OVL-F01',
      title: 'The edit menu and context menus',
      builder: (context, set) => OvlF01(set: set),
    ),
    CatalogRow(
      id: 'OVL-F02',
      title: 'About and licenses',
      sets: RowSets.materialOnly,
      builder: (context, set) => const OvlF02(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'OVL-07-scaffold': CatalogDemo(
      title: 'Scaffold sheets',
      framed: false,
      builder: (context, set) => Ovl07ScaffoldScreen(set: set),
    ),
  },
);
