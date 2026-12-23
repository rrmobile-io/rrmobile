import '../sections.dart';
import 'btn/basic_buttons.dart';
import 'btn/floating.dart';
import 'btn/groups.dart';
import 'btn/styles.dart';

/// The BTN section: buttons, in the order of the catalog list.
final SectionContent btnSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'BTN-01',
      title: 'Button, ElevatedButton, FilledTonalButton, OutlinedButton, TextButton',
      builder: (context, set) => Btn01(set: set),
    ),
    CatalogRow(
      id: 'BTN-02',
      title: 'IconButton',
      builder: (context, set) => Btn02(set: set),
    ),
    CatalogRow(
      id: 'BTN-03',
      title: 'IconToggleButton',
      builder: (context, set) => Btn03(set: set),
    ),
    CatalogRow(
      id: 'BTN-04',
      title: 'ToggleButton',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Btn04(),
    ),
    CatalogRow(
      id: 'BTN-05',
      title: 'FloatingActionButton',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Btn05(),
    ),
    CatalogRow(
      id: 'BTN-06',
      title: 'ExtendedFloatingActionButton',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Btn06(),
    ),
    CatalogRow(
      id: 'BTN-07',
      title: 'A FAB menu',
      note: 'Material in Flutter has no FAB menu. This one is a Flow, which places its buttons when it paints.',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Btn07(),
    ),
    CatalogRow(
      id: 'BTN-08',
      title: 'ControlGroup',
      builder: (context, set) => Btn08(set: set),
    ),
    CatalogRow(
      id: 'BTN-09',
      title: 'Menu with a primary action',
      builder: (context, set) => Btn09(set: set),
    ),
    CatalogRow(
      id: 'BTN-10',
      title: 'Picker with the segmented style',
      builder: (context, set) => Btn10(set: set),
    ),
    CatalogRow(
      id: 'BTN-11',
      title: 'A touch area larger than the drawing',
      note: 'The outline is the box that takes touches. Desktop platforms use the compact density.',
      builder: (context, set) => Btn11(set: set),
    ),
    CatalogRow(
      id: 'BTN-51',
      title: 'ButtonStyle and PrimitiveButtonStyle',
      builder: (context, set) => Btn51(set: set),
    ),
    CatalogRow(
      id: 'BTN-52',
      title: 'System buttons',
      note: 'The back icon is each platform\'s own.',
      builder: (context, set) => Btn52(set: set),
    ),
    CatalogRow(
      id: 'BTN-F01',
      title: 'Ink',
      sets: RowSets.materialOnly,
      builder: (context, set) => const BtnF01(),
    ),
    CatalogRow(
      id: 'BTN-F02',
      title: 'Buttons the older way',
      sets: RowSets.materialOnly,
      builder: (context, set) => const BtnF02(),
    ),
    CatalogRow(
      id: 'BTN-F03',
      title: 'A button made by the app',
      builder: (context, set) => const BtnF03(),
    ),
    CatalogRow(
      id: 'BTN-F04',
      title: 'Hover, focus and press',
      note: 'Hover needs a mouse, and the focus ring the Tab key.',
      builder: (context, set) => BtnF04(set: set),
    ),
  ],
  demos: <String, CatalogDemo>{
    'BTN-05-scaffold': CatalogDemo(
      title: 'FloatingActionButtonLocation',
      framed: false,
      builder: (context, set) => Btn05ScaffoldScreen(set: set),
    ),
  },
);
