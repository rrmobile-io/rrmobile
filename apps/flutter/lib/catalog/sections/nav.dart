import '../sections.dart';
import 'nav/adaptive.dart';
import 'nav/app_bars.dart';
import 'nav/bars_rails.dart';
import 'nav/drawers_tabs.dart';
import 'nav/routes.dart';
import 'nav/system.dart';

/// The NAV section: the bars, rails, drawers and tabs, and the ways to move between screens.
final SectionContent navSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'NAV-01',
      title: 'The navigation bar',
      builder: (context, set) => Nav01(set: set),
    ),
    CatalogRow(
      id: 'NAV-02',
      title: 'Flexible top app bars',
      builder: (context, set) => Nav02(set: set),
    ),
    CatalogRow(
      id: 'NAV-03',
      title: 'Top app bar scroll behaviors',
      note: 'Each screen has a long list to scroll under its bar.',
      builder: (context, set) => Nav03(set: set),
    ),
    CatalogRow(
      id: 'NAV-04',
      title: 'Toolbar items that overflow',
      builder: (context, set) => Nav04(set: set),
    ),
    CatalogRow(
      id: 'NAV-05',
      title: 'The bottom bar',
      builder: (context, set) => Nav05(set: set),
    ),
    CatalogRow(
      id: 'NAV-06',
      title: 'TabView with a tab bar',
      note: 'Four tabs, a badge on Inbox. Each tab has a stack of its own that keeps its place.',
      builder: (context, set) => Nav06(set: set),
    ),
    CatalogRow(
      id: 'NAV-07',
      title: 'ShortNavigationBar',
      note: 'BottomNavigationBar, the older bottom bar many apps still have.',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav07(),
    ),
    CatalogRow(
      id: 'NAV-08',
      title: 'NavigationRail',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav08(),
    ),
    CatalogRow(
      id: 'NAV-09',
      title: 'WideNavigationRail',
      note: 'NavigationRail with extended, toggled by the button at its top.',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav09(),
    ),
    CatalogRow(
      id: 'NAV-10',
      title: 'ModalNavigationDrawer, ModalDrawerSheet',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav10(),
    ),
    CatalogRow(
      id: 'NAV-12',
      title: 'PermanentNavigationDrawer, PermanentDrawerSheet',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav12(),
    ),
    CatalogRow(
      id: 'NAV-13',
      title: 'PrimaryTabRow, SecondaryTabRow',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav13(),
    ),
    CatalogRow(
      id: 'NAV-14',
      title: 'PrimaryScrollableTabRow, SecondaryScrollableTabRow',
      note: 'TabAlignment.fill is for tabs that do not scroll, so it is not here.',
      sets: RowSets.materialOnly,
      builder: (context, set) => const Nav14(),
    ),
    CatalogRow(
      id: 'NAV-17',
      title: 'Navigation that changes form with the window',
      note: 'The slider lays the screen out at another width, so a phone shows every form.',
      builder: (context, set) => const Nav17(),
    ),
    CatalogRow(
      id: 'NAV-18',
      title: 'NavigationSplitView',
      builder: (context, set) => const Nav18(),
    ),
    CatalogRow(
      id: 'NAV-19',
      title: 'Screen navigation',
      builder: (context, set) => Nav19(set: set),
    ),
    CatalogRow(
      id: 'NAV-20',
      title: 'Navigation transitions',
      builder: (context, set) => const Nav20(),
    ),
    CatalogRow(
      id: 'NAV-21',
      title: 'A screen Flutter does not own',
      builder: (context, set) => const Nav21(),
    ),
    CatalogRow(
      id: 'NAV-F01',
      title: 'Routes kept under the top one',
      builder: (context, set) => const NavF01(),
    ),
    CatalogRow(
      id: 'NAV-F02',
      title: 'The status bar and the window title',
      builder: (context, set) => const NavF02(),
    ),
    CatalogRow(
      id: 'NAV-F03',
      title: 'Menu bars',
      builder: (context, set) => NavF03(set: set),
    ),
    CatalogRow(
      id: 'NAV-F04',
      title: 'The browser\'s address bar',
      builder: (context, set) => const NavF04(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'NAV-01-bar': const CatalogDemo(
      title: 'Navigation bar',
      framed: false,
      builder: nav01Bar,
    ),
    'NAV-01-centered': const CatalogDemo(
      title: 'Centered title',
      framed: false,
      builder: nav01Centered,
    ),
    'NAV-01-medium': const CatalogDemo(
      title: 'Medium title',
      framed: false,
      builder: nav01Medium,
    ),
    'NAV-01-large': const CatalogDemo(
      title: 'Large title',
      framed: false,
      builder: nav01Large,
    ),
    'NAV-02-photo': const CatalogDemo(
      title: 'A photo behind the title',
      framed: false,
      builder: nav02Photo,
    ),
    'NAV-02-subtitle': const CatalogDemo(
      title: 'A title with a subtitle',
      framed: false,
      builder: nav02Subtitle,
    ),
    'NAV-02-search': const CatalogDemo(
      title: 'A search field under the bar',
      framed: false,
      builder: nav02Search,
    ),
    'NAV-03-pinned': const CatalogDemo(
      title: 'Pinned',
      framed: false,
      builder: nav03Pinned,
    ),
    'NAV-03-floating': const CatalogDemo(
      title: 'Floating',
      framed: false,
      builder: nav03Floating,
    ),
    'NAV-03-snap': const CatalogDemo(
      title: 'Snap',
      framed: false,
      builder: nav03Snap,
    ),
    'NAV-03-stretch': const CatalogDemo(
      title: 'Stretch',
      framed: false,
      builder: nav03Stretch,
    ),
    'NAV-03-scrolled-under': const CatalogDemo(
      title: 'Scrolled under',
      framed: false,
      builder: nav03ScrolledUnder,
    ),
    'NAV-05-bar': CatalogDemo(
      title: 'Bottom bar',
      framed: false,
      builder: (context, set) => Nav05Bar(set: set),
    ),
    'NAV-05-footer': const CatalogDemo(
      title: 'Footer buttons',
      framed: false,
      builder: nav05Footer,
    ),
    'NAV-06-tabs': CatalogDemo(
      title: 'Tabs',
      framed: false,
      builder: (context, set) => Nav06Tabs(set: set),
    ),
    'NAV-10-drawers': const CatalogDemo(
      title: 'Drawers',
      framed: false,
      builder: nav10Drawers,
    ),
    'NAV-12-permanent': const CatalogDemo(
      title: 'Permanent drawer',
      framed: false,
      builder: nav12Permanent,
    ),
    'NAV-17-adaptive': CatalogDemo(
      title: 'Adaptive navigation',
      framed: false,
      builder: (context, set) => Nav17Adaptive(set: set),
    ),
    'NAV-18-split': CatalogDemo(
      title: 'List and detail',
      framed: false,
      builder: (context, set) => Nav18Split(set: set),
    ),
    'NAV-19-stack': CatalogDemo(
      title: 'A navigator inside a page',
      framed: false,
      builder: (context, set) => Nav19Stack(set: set),
    ),
    'NAV-19-pick': CatalogDemo(
      title: 'Pick a color',
      builder: (context, set) => const Nav19Pick(),
    ),
    'NAV-20-transitions': CatalogDemo(
      title: 'Transitions',
      builder: (context, set) => Nav20Transitions(set: set),
    ),
    'NAV-F01-routes': CatalogDemo(
      title: 'Routes over routes',
      builder: (context, set) => const NavF01Routes(),
    ),
    'NAV-F02-system': CatalogDemo(
      title: 'Status bar and title',
      framed: false,
      builder: (context, set) => const NavF02System(),
    ),
    'NAV-F04-path': CatalogDemo(
      title: 'The path',
      builder: (context, set) => NavF04Path(set: set),
    ),
  },
);
