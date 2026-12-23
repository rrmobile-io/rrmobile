import '../sections.dart';
import 'thm/access.dart';
import 'thm/conditions.dart';
import 'thm/legacy.dart';
import 'thm/platform.dart';
import 'thm/theme.dart';

/// The THM section: theme and conditions, in the order of the catalog list. Most rows read a
/// value in force and show a sample that follows it; the theme, text scale and direction rows
/// change the app's own settings, never the system's.
final SectionContent thmSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'THM-01',
      title: 'MaterialTheme and MaterialExpressiveTheme',
      builder: (context, set) => Thm01(set: set),
    ),
    CatalogRow(
      id: 'THM-02',
      title: 'Light, dark and dynamic color',
      note: 'Every color of the app changes at once.',
      builder: (context, set) => Thm02(set: set),
    ),
    CatalogRow(
      id: 'THM-03',
      title: 'Font scale',
      note: 'The app\'s own text scale, which replaces the system\'s while it is set.',
      builder: (context, set) => const Thm03(),
    ),
    CatalogRow(
      id: 'THM-04',
      title: 'Layout direction',
      note: 'Right to left mirrors the layout; the text stays English.',
      builder: (context, set) => const Thm04(),
    ),
    CatalogRow(
      id: 'THM-05',
      title: 'Rotation and window size',
      builder: (context, set) => const Thm05(),
    ),
    CatalogRow(
      id: 'THM-06',
      title: 'App lifecycle',
      builder: (context, set) => const Thm06(),
    ),
    CatalogRow(
      id: 'THM-07',
      title: 'Accessibility services',
      builder: (context, set) => const Thm07(),
    ),
    CatalogRow(
      id: 'THM-51',
      title: 'Accessibility display settings',
      builder: (context, set) => const Thm51(),
    ),
    CatalogRow(
      id: 'THM-52',
      title: 'Locale',
      builder: (context, set) => Thm52(set: set),
    ),
    CatalogRow(
      id: 'THM-F01',
      title: 'Platform-specific branches',
      builder: (context, set) => ThmF01(set: set),
    ),
    CatalogRow(
      id: 'THM-F02',
      title: 'Pixel density',
      builder: (context, set) => const ThmF02(),
    ),
    CatalogRow(
      id: 'THM-F03',
      title: 'Development overlays',
      builder: (context, set) => const ThmF03(),
    ),
    CatalogRow(
      id: 'THM-F04',
      title: 'Build mode and renderer',
      builder: (context, set) => const ThmF04(),
    ),
    CatalogRow(
      id: 'THM-F05',
      title: 'The libraries inside Flutter',
      note:
          'Flutter\'s own copies of the two sets are deprecated, and other classes '
          'with the same names as the packages\'.',
      builder: (context, set) => ThmF05(set: set),
    ),
  ],
);
