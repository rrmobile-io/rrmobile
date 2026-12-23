import '../sections.dart';
import 'prg/drawn_rows.dart';
import 'prg/indicator_rows.dart';

/// The PRG section: progress and loading, in the order of the catalog list. Every indicator
/// that moves without end is off until its row's switch is turned on.
final SectionContent prgSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'PRG-01',
      title: 'LinearProgressIndicator',
      builder: (context, set) => Prg01(set: set),
    ),
    CatalogRow(
      id: 'PRG-02',
      title: 'CircularProgressIndicator',
      builder: (context, set) => Prg02(set: set),
    ),
    CatalogRow(
      id: 'PRG-04',
      title: 'LoadingIndicator, ContainedLoadingIndicator',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Prg04(),
    ),
    CatalogRow(
      id: 'PRG-51',
      title: 'Gauge',
      builder: (context, set) => const Prg51(),
    ),
    CatalogRow(
      id: 'PRG-53',
      title: 'Custom ProgressViewStyle',
      builder: (context, set) => Prg53(set: set),
    ),
    CatalogRow(
      id: 'PRG-F01',
      title: 'A loading shimmer',
      builder: (context, set) => const PrgF01(),
    ),
  ],
);
