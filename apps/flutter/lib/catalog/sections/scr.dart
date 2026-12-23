import '../demo_link.dart';
import '../sections.dart';
import 'scr/control.dart';
import 'scr/flutter_only.dart';
import 'scr/gestures.dart';
import 'scr/grids.dart';
import 'scr/lists.dart';
import 'scr/pagers.dart';
import 'scr/scroll_views.dart';
import 'scr/slivers.dart';
import 'scr/styles.dart';

/// The SCR section: lists, grids, pagers and everything else that scrolls. The section screen
/// scrolls itself, so a list shown in a row has a fixed height, and a long or full-screen list
/// is a screen of its own.
final SectionContent scrSection = SectionContent(
  rows: <CatalogRow>[
    CatalogRow(
      id: 'SCR-01',
      title: 'LazyColumn',
      note:
          '1,000 rows in groups of 50 under headers, built three ways. Only the rows on screen '
          'and in the cache area exist; the readout says which.',
      builder: (context, set) =>
          DemoButton(id: 'SCR-01-list', label: 'Open the list of 1,000 rows'),
    ),
    CatalogRow(
      id: 'SCR-02',
      title: 'Item changes',
      note: 'Every row has a key, and comes in, goes out and moves with an animation.',
      builder: (context, set) => const Scr02ItemChanges(),
    ),
    CatalogRow(
      id: 'SCR-03',
      title: 'LazyRow inside a vertical list',
      note: 'Each shelf scrolls sideways on its own; the list of shelves scrolls up and down.',
      builder: (context, set) => const Scr03Shelves(),
    ),
    CatalogRow(
      id: 'SCR-04',
      title: 'LazyVerticalGrid, LazyHorizontalGrid',
      builder: (context, set) => const Scr04Grids(),
    ),
    CatalogRow(
      id: 'SCR-05',
      title: 'LazyVerticalStaggeredGrid, LazyHorizontalStaggeredGrid',
      note: 'Tiles keep their own height, and each new tile goes to the shortest column.',
      builder: (context, set) => const Scr05Staggered(),
    ),
    CatalogRow(
      id: 'SCR-06',
      title: 'verticalScroll, horizontalScroll',
      note: 'Not lazy: every child exists, on screen or not.',
      builder: (context, set) => const Scr06ScrollViews(),
    ),
    CatalogRow(
      id: 'SCR-07',
      title: 'Nested scroll',
      note: 'One drag first collapses the bar, then moves the list under it.',
      builder: (context, set) =>
          DemoButton(id: 'SCR-07-nested', label: 'Open the collapsing bar'),
    ),
    CatalogRow(
      id: 'SCR-08',
      title: 'HorizontalPager, VerticalPager',
      builder: (context, set) => Scr08Pager(set: set),
    ),
    CatalogRow(
      id: 'SCR-09',
      title: 'A carousel',
      note:
          "The photos are the shop's product photos, loaded from the network.",
      builder: (context, set) => Scr09Carousel(set: set),
    ),
    CatalogRow(
      id: 'SCR-10',
      title: 'PullToRefreshBox',
      note:
          'Pull the list down from its top. The refresh takes two seconds and adds a row. '
          'A button starts it, for platforms with no touch.',
      builder: (context, set) => DemoButton(
        id: 'SCR-10-refresh',
        label: 'Open the list that refreshes',
      ),
    ),
    CatalogRow(
      id: 'SCR-11',
      title: 'SwipeToDismissBox',
      builder: (context, set) => Scr11Swipe(set: set),
    ),
    CatalogRow(
      id: 'SCR-12',
      title: 'Scrollbar',
      note: 'Scroll each box to compare. Desktop and the web show scrollbars by default.',
      builder: (context, set) => Scr12Scrollbars(set: set),
    ),
    CatalogRow(
      id: 'SCR-13',
      title: 'Overscroll and fling',
      note:
          'Drag each list past an end. The stretch scales the content while it is painted; the '
          'bounce moves it past its edge.',
      builder: (context, set) => const Scr13Overscroll(),
    ),
    CatalogRow(
      id: 'SCR-14',
      title: 'Programmatic scroll',
      note: 'A jump lands at once. An animated scroll passes through the rows on its way.',
      builder: (context, set) => const Scr14ProgrammaticScroll(),
    ),
    CatalogRow(
      id: 'SCR-15',
      title: 'Scrolling in two directions',
      note:
          'A table of 100 by 100 cells with a pinned row and column, and a large box in two '
          'nested scroll views.',
      builder: (context, set) => const Scr15Opener(),
    ),
    CatalogRow(
      id: 'SCR-51',
      title: 'listStyle',
      sets: RowSets.cupertinoOnly,
      builder: (context, set) => const Scr51ListStyles(),
    ),
    CatalogRow(
      id: 'SCR-52',
      title: 'Selection and edit mode',
      note: 'The row being dragged is drawn in the overlay, above the list.',
      builder: (context, set) => Scr52EditMode(set: set),
    ),
    CatalogRow(
      id: 'SCR-53',
      title: 'A tree in a list',
      note: 'Tap a folder to open or close it.',
      builder: (context, set) => const Scr53Tree(),
    ),
    CatalogRow(
      id: 'SCR-54',
      title: 'Effects tied to scrolling',
      builder: (context, set) => Scr54ScrollEffects(set: set),
    ),
    CatalogRow(
      id: 'SCR-F01',
      title: 'Rows built and thrown away',
      note:
          'A lazy list builds the rows on screen and a few more in its cache area, and keeps '
          'alive the rows that ask for it.',
      builder: (context, set) => const ScrF01BuiltRows(),
    ),
    CatalogRow(
      id: 'SCR-F02',
      title: 'A reversed list',
      builder: (context, set) => const ScrF02Reversed(),
    ),
    CatalogRow(
      id: 'SCR-F03',
      title: 'Headers that stay',
      builder: (context, set) => const ScrF03StayingHeaders(),
    ),
    CatalogRow(
      id: 'SCR-F04',
      title: 'Slivers',
      builder: (context, set) =>
          DemoButton(id: 'SCR-F04-slivers', label: 'Open the slivers'),
    ),
    CatalogRow(
      id: 'SCR-F05',
      title: 'A wheel',
      builder: (context, set) => const ScrF05Wheel(),
    ),
    CatalogRow(
      id: 'SCR-F06',
      title: 'Zooming',
      note: 'Pinch or drag to pan and zoom, or use the buttons.',
      builder: (context, set) => const ScrF06Zoom(),
    ),
    CatalogRow(
      id: 'SCR-F07',
      title: 'Lists that wrap their content',
      builder: (context, set) => const ScrF07ShrinkWrap(),
    ),
  ],
  demos: <String, CatalogDemo>{
    'SCR-01-list': CatalogDemo(
      title: '1,000 rows',
      builder: (context, set) => Scr01LongList(set: set),
    ),
    'SCR-07-nested': CatalogDemo(
      title: 'Nested scroll',
      framed: false,
      builder: (context, set) => Scr07NestedScroll(set: set),
    ),
    'SCR-08-vertical': CatalogDemo(
      title: 'Vertical pager',
      builder: (context, set) => const Scr08VerticalPager(),
    ),
    'SCR-10-refresh': CatalogDemo(
      title: 'Pull to refresh',
      builder: (context, set) => Scr10Refresh(set: set),
    ),
    'SCR-15-table': CatalogDemo(
      title: 'Two directions',
      builder: (context, set) => const Scr15TwoWays(),
    ),
    'SCR-F04-slivers': CatalogDemo(
      title: 'Slivers',
      builder: (context, set) => const ScrF04Slivers(),
    ),
  },
);
