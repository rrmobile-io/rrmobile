import '../sections.dart';
import 'sel/chips.dart';
import 'sel/pickers.dart';
import 'sel/sliders.dart';
import 'sel/toggles.dart';

/// The SEL section: selection controls, in the order of the catalog list.
final SectionContent selSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'SEL-01',
      title: 'Checkbox, TriStateCheckbox',
      builder: (context, set) => Sel01(set: set),
    ),
    CatalogRow(
      id: 'SEL-02',
      title: 'RadioButton',
      builder: (context, set) => Sel02(set: set),
    ),
    CatalogRow(
      id: 'SEL-03',
      title: 'Switch',
      builder: (context, set) => Sel03(set: set),
    ),
    CatalogRow(
      id: 'SEL-04',
      title: 'Slider',
      builder: (context, set) => Sel04(set: set),
    ),
    CatalogRow(
      id: 'SEL-05',
      title: 'RangeSlider',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Sel05(),
    ),
    CatalogRow(
      id: 'SEL-06',
      title: 'VerticalSlider',
      note: 'The render object is laid out turned.',
      builder: (context, set) => Sel06(set: set),
    ),
    CatalogRow(
      id: 'SEL-07',
      title: 'AssistChip',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Sel07(),
    ),
    CatalogRow(
      id: 'SEL-08',
      title: 'FilterChip',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Sel08(),
    ),
    CatalogRow(
      id: 'SEL-09',
      title: 'InputChip',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Sel09(),
    ),
    CatalogRow(
      id: 'SEL-10',
      title: 'SuggestionChip',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Sel10(),
    ),
    CatalogRow(
      id: 'SEL-51',
      title: 'Picker',
      builder: (context, set) => Sel51(set: set),
    ),
    CatalogRow(
      id: 'SEL-F01',
      title: 'Adaptive controls',
      note: 'On iOS and macOS the adaptive controls draw the Cupertino ones.',
      sets: RowSets.materialOnly,
      builder: (context, set) => const SelF01(),
    ),
  ],
);
