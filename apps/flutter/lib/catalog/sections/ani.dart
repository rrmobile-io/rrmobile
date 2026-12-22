import '../sections.dart';
import 'ani/enter_leave.dart';
import 'ani/hero.dart';
import 'ani/implicit.dart';
import 'ani/looping.dart';
import 'ani/own.dart';
import 'ani/physics.dart';

/// The ANI section: animations. Nothing moves when the section opens: a one-shot animation
/// plays on its button, and a loop is behind its row's switch. Left out: ANI-08, which
/// Flutter has no counterpart for.
final SectionContent aniSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'ANI-01',
      title: 'AnimatedVisibility',
      builder: (context, set) => const Ani01(),
    ),
    CatalogRow(
      id: 'ANI-02',
      title: 'AnimatedContent',
      builder: (context, set) => const Ani02(),
    ),
    CatalogRow(
      id: 'ANI-03',
      title: 'Crossfade',
      builder: (context, set) => const Ani03(),
    ),
    CatalogRow(
      id: 'ANI-04',
      title: 'withAnimation',
      note: 'Implicit animations: each animates when it is rebuilt with a new value.',
      builder: (context, set) => Ani04(set: set),
    ),
    CatalogRow(
      id: 'ANI-05',
      title: 'A size that animates',
      builder: (context, set) => const Ani05(),
    ),
    CatalogRow(
      id: 'ANI-06',
      title: 'Animations that run by themselves',
      builder: (context, set) => const Ani06(),
    ),
    CatalogRow(
      id: 'ANI-07',
      title: 'SharedTransitionLayout',
      note: 'Hero: while a photo flies, it is in the navigator’s overlay.',
      builder: (context, set) => const Ani07(),
    ),
    CatalogRow(
      id: 'ANI-09',
      title: 'Gesture-driven animation',
      builder: (context, set) => const Ani09(),
    ),
    CatalogRow(
      id: 'ANI-10',
      title: 'Animations turned off',
      builder: (context, set) => const Ani10(),
    ),
    CatalogRow(
      id: 'ANI-51',
      title: 'Animations the app makes',
      builder: (context, set) => const Ani51(),
    ),
    CatalogRow(
      id: 'ANI-F01',
      title: 'Changes with no rebuild',
      note: 'Only the render object or the painting changes.',
      builder: (context, set) => const AniF01(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'ANI-07-list': CatalogDemo(
      title: 'Photos that fly',
      builder: (context, set) => Ani07Screen(set: set),
    ),
  },
);
