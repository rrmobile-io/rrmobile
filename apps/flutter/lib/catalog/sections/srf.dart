import '../sections.dart';
import 'srf/icons.dart';
import 'srf/lists.dart';
import 'srf/material_extras.dart';
import 'srf/painting.dart';
import 'srf/scaffold.dart';
import 'srf/surfaces.dart';

/// The SRF section: surfaces and containers, in the order of the catalog list.
final SectionContent srfSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'SRF-01',
      title: 'Surface',
      builder: (context, set) => Srf01(set: set),
    ),
    CatalogRow(
      id: 'SRF-02',
      title: 'Card, ElevatedCard, OutlinedCard',
      builder: (context, set) => Srf02(set: set),
    ),
    CatalogRow(
      id: 'SRF-03',
      title: 'ListItem',
      builder: (context, set) => Srf03(set: set),
    ),
    CatalogRow(
      id: 'SRF-04',
      title: 'Grouped rows',
      builder: (context, set) => Srf04(set: set),
    ),
    CatalogRow(
      id: 'SRF-05',
      title: 'HorizontalDivider, VerticalDivider',
      builder: (context, set) => Srf05(set: set),
    ),
    CatalogRow(
      id: 'SRF-07',
      title: 'badge',
      builder: (context, set) => Srf07(set: set),
    ),
    CatalogRow(
      id: 'SRF-08',
      title: 'Icon',
      builder: (context, set) => Srf08(set: set),
    ),
    CatalogRow(
      id: 'SRF-10',
      title: 'Scaffold',
      builder: (context, set) => Srf10(set: set),
    ),
    CatalogRow(
      id: 'SRF-11',
      title: 'Scrim',
      builder: (context, set) => const Srf11(),
    ),
    CatalogRow(
      id: 'SRF-51',
      title: 'Form and Section',
      sets: RowSets.cupertinoOnly,
      builder: (context, set) => const Srf51(),
    ),
    CatalogRow(
      id: 'SRF-52',
      title: 'DisclosureGroup and OutlineGroup',
      builder: (context, set) => Srf52(set: set),
    ),
    CatalogRow(
      id: 'SRF-53',
      title: 'ContentUnavailableView',
      builder: (context, set) => Srf53(set: set),
    ),
    CatalogRow(
      id: 'SRF-54',
      title: 'Materials',
      builder: (context, set) => Srf54(set: set),
    ),
    CatalogRow(
      id: 'SRF-F01',
      title: 'Container with everything at once',
      note:
          'One Container with every property set becomes eight render objects.',
      builder: (context, set) => const SrfF01(),
    ),
    CatalogRow(
      id: 'SRF-F02',
      title: 'Elevation and shadows',
      builder: (context, set) => const SrfF02(),
    ),
    CatalogRow(
      id: 'SRF-F03',
      title: 'Stepper',
      sets: RowSets.materialOnly,
      builder: (context, set) => const SrfF03(),
    ),
    CatalogRow(
      id: 'SRF-F04',
      title: 'Avatars and tiles',
      sets: RowSets.materialOnly,
      builder: (context, set) => const SrfF04(),
    ),
    CatalogRow(
      id: 'SRF-F05',
      title: 'Placeholder and ErrorWidget',
      note: 'The error box is red with text in a debug build, and grey in a release build.',
      builder: (context, set) => const SrfF05(),
    ),
    CatalogRow(
      id: 'SRF-F06',
      title: 'Tables of data',
      sets: RowSets.materialOnly,
      builder: (context, set) => const SrfF06(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'SRF-10-scaffold': CatalogDemo(
      title: 'Scaffold',
      framed: false,
      builder: (context, set) => Srf10ScaffoldScreen(set: set),
    ),
    'SRF-10-page': CatalogDemo(
      title: 'CupertinoPageScaffold',
      framed: false,
      builder: (context, set) => Srf10PageScreen(set: set),
    ),
    'SRF-10-tabs': CatalogDemo(
      title: 'CupertinoTabScaffold',
      framed: false,
      builder: (context, set) => Srf10TabsScreen(set: set),
    ),
  },
);
