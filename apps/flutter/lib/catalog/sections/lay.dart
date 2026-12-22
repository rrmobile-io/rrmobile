import '../sections.dart';
import 'lay/custom.dart';
import 'lay/flex.dart';
import 'lay/insets.dart';
import 'lay/no_box.dart';
import 'lay/sizes.dart';
import 'lay/stacks.dart';

/// The LAY section: stacks, flex, tables, sizes, positions, hiding, insets and direction, then
/// what Flutter has that a native toolkit does not. Most rows are base widgets, the same in
/// both sets. Left out: LAY-05, LAY-15 and LAY-51, which Flutter has no counterpart for.
final SectionContent laySection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'LAY-01',
      title: 'Box',
      builder: (context, set) => const Lay01(),
    ),
    CatalogRow(
      id: 'LAY-02',
      title: 'BoxWithConstraints',
      note: 'LayoutBuilder rebuilds the box when its constraints change.',
      builder: (context, set) => const Lay02(),
    ),
    CatalogRow(
      id: 'LAY-03',
      title: 'Column, Row',
      builder: (context, set) => const Lay03(),
    ),
    CatalogRow(
      id: 'LAY-04',
      title: 'FlowRow, FlowColumn',
      builder: (context, set) => const Lay04(),
    ),
    CatalogRow(
      id: 'LAY-06',
      title: 'FlexBox',
      builder: (context, set) => const Lay06(),
    ),
    CatalogRow(
      id: 'LAY-07',
      title: 'Grid, GridRow',
      builder: (context, set) => const Lay07(),
    ),
    CatalogRow(
      id: 'LAY-08',
      title: 'Spacer',
      builder: (context, set) => const Lay08(),
    ),
    CatalogRow(
      id: 'LAY-09',
      title: 'Layout, SubcomposeLayout',
      note:
          'Layouts the app writes itself, down to a render object of its own.',
      builder: (context, set) => const Lay09(),
    ),
    CatalogRow(
      id: 'LAY-10',
      title: 'Sizes',
      builder: (context, set) => const Lay10(),
    ),
    CatalogRow(
      id: 'LAY-11',
      title: 'Positions',
      builder: (context, set) => const Lay11(),
    ),
    CatalogRow(
      id: 'LAY-12',
      title: 'hidden',
      builder: (context, set) => const Lay12(),
    ),
    CatalogRow(
      id: 'LAY-13',
      title: 'The safe area',
      builder: (context, set) => const Lay13(),
    ),
    CatalogRow(
      id: 'LAY-14',
      title: 'Layout direction',
      builder: (context, set) => Lay14(set: set),
    ),
    CatalogRow(
      id: 'LAY-F01',
      title: 'Widgets with no box of their own',
      note: 'Some have no render object; some have one that paints nothing.',
      builder: (context, set) => const LayF01(),
    ),
    CatalogRow(
      id: 'LAY-F02',
      title: 'Children outside their parent',
      builder: (context, set) => const LayF02(),
    ),
    CatalogRow(
      id: 'LAY-F03',
      title: 'Clipping',
      builder: (context, set) => const LayF03(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'LAY-13-edge': CatalogDemo(
      title: 'Edge to edge',
      framed: false,
      builder: (context, set) => Lay13Screen(set: set),
    ),
  },
);
