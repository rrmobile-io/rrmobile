import '../sections.dart';
import 'ges/drags.dart';
import 'ges/input.dart';
import 'ges/more.dart';
import 'ges/taps.dart';

/// The GES section: taps, drags, several fingers, drag and drop, the keyboard, the mouse and
/// the stylus, and who gets a pointer. Each row says in a readout what it received.
final SectionContent gesSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'GES-01',
      title: 'Taps',
      builder: (context, set) => Ges01(set: set),
    ),
    CatalogRow(
      id: 'GES-02',
      title: 'Long press, double tap',
      builder: (context, set) => const Ges02(),
    ),
    CatalogRow(
      id: 'GES-03',
      title: 'gesture',
      note: 'A swipe to the right on the pad is told apart by a recognizer of the app\'s own.',
      builder: (context, set) => const Ges03(),
    ),
    CatalogRow(
      id: 'GES-04',
      title: 'DragGesture',
      builder: (context, set) => const Ges04(),
    ),
    CatalogRow(
      id: 'GES-05',
      title: 'A drag that snaps',
      builder: (context, set) => const Ges05(),
    ),
    CatalogRow(
      id: 'GES-06',
      title: 'MagnifyGesture, RotateGesture',
      builder: (context, set) => const Ges06(),
    ),
    CatalogRow(
      id: 'GES-07',
      title: 'Multi-touch',
      builder: (context, set) => const Ges07(),
    ),
    CatalogRow(
      id: 'GES-08',
      title: 'Drag and drop',
      builder: (context, set) => const Ges08(),
    ),
    CatalogRow(
      id: 'GES-09',
      title: 'Focus, keys and hover',
      builder: (context, set) => const Ges09(),
    ),
    CatalogRow(
      id: 'GES-10',
      title: 'Magnifier',
      builder: (context, set) => Ges10(set: set),
    ),
    CatalogRow(
      id: 'GES-11',
      title: 'System gesture areas',
      builder: (context, set) => Ges11(set: set),
    ),
    CatalogRow(
      id: 'GES-51',
      title: 'Gestures put together',
      builder: (context, set) => const Ges51(),
    ),
    CatalogRow(
      id: 'GES-52',
      title: 'Hit testing',
      builder: (context, set) => const Ges52(),
    ),
    CatalogRow(
      id: 'GES-F01',
      title: 'Mouse, trackpad and stylus',
      builder: (context, set) => GesF01(set: set),
    ),
  ],
);
