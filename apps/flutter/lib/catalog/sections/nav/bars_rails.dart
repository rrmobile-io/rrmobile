import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'parts.dart';

// NAV-06 to NAV-09: the bars at the bottom that switch between tabs, and the rails at the side.

// ---------------------------------------------------------------------------------------------
// NAV-06: TabView with a tab bar

class Nav06 extends StatelessWidget {
  const Nav06({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    return DemoButton(
      id: 'NAV-06-tabs',
      label: switch (set) {
        CatalogSet.material => 'Open the NavigationBar',
        CatalogSet.cupertino => 'Open the CupertinoTabScaffold',
      },
    );
  }
}

/// The four tabs of NAV-06 and NAV-17. The second has a badge.
const List<(String, IconData, IconData)> navTabs =
    <(String, IconData, IconData)>[
      ('Home', m.Icons.home_outlined, c.CupertinoIcons.house),
      ('Inbox', m.Icons.inbox_outlined, c.CupertinoIcons.tray),
      ('Search', m.Icons.search, c.CupertinoIcons.search),
      ('Profile', m.Icons.person_outline, c.CupertinoIcons.person),
    ];

/// The count on the badge of the Inbox tab.
const int inboxBadge = 3;

/// A Cupertino tab icon with a red count at its top end. CupertinoTabBar has no badge of its
/// own, so apps draw one like this.
class CupertinoBadgedIcon extends StatelessWidget {
  const CupertinoBadgedIcon({
    super.key,
    required this.icon,
    required this.count,
  });

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Icon(icon),
        PositionedDirectional(
          top: -4,
          end: -8,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: c.CupertinoColors.systemRed,
              borderRadius: BorderRadius.all(Radius.circular(9)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: c.CupertinoColors.white,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One page in a tab's own stack. Each row pushes the next page onto the tab's navigator, so a
/// tab keeps its depth and its scroll place when another tab is shown.
class TabStackPage extends StatelessWidget {
  const TabStackPage({
    super.key,
    required this.set,
    required this.tab,
    required this.depth,
    required this.demoId,
  });

  final CatalogSet set;
  final String tab;
  final int depth;

  /// The ID of the screen the tab is on, for the key of its close button.
  final String demoId;

  void _push(BuildContext context, int index) {
    final next = TabStackPage(
      set: set,
      tab: tab,
      depth: depth + 1,
      demoId: demoId,
    );
    Navigator.of(context).push(switch (set) {
      CatalogSet.material => m.MaterialPageRoute<void>(builder: (_) => next),
      CatalogSet.cupertino => c.CupertinoPageRoute<void>(
        title: '$tab ${depth + 1}',
        builder: (_) => next,
      ),
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = depth == 1 ? tab : '$tab, page $depth';
    final list = ListView.builder(
      key: Key('$demoId-${tab.toLowerCase()}-list-$depth'),
      itemCount: 30,
      itemBuilder: (context, index) =>
          listRow(set, index, onTap: () => _push(context, index)),
    );
    final readout = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
      child: Readout('Tab: $tab, depth: $depth'),
    );
    return switch (set) {
      CatalogSet.material => m.Scaffold(
        appBar: m.AppBar(
          leading: depth == 1 ? DemoCloseButton(set: set, id: demoId) : null,
          title: Text(title),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            readout,
            Expanded(child: list),
          ],
        ),
      ),
      CatalogSet.cupertino => c.CupertinoPageScaffold(
        navigationBar: c.CupertinoNavigationBar(
          leading: depth == 1 ? DemoCloseButton(set: set, id: demoId) : null,
          middle: Text(title),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              readout,
              Expanded(child: list),
            ],
          ),
        ),
      ),
    };
  }
}

/// A navigator for one Material tab, with no hero controller of its own, so it does not share
/// the app's.
class MaterialTabNavigator extends StatelessWidget {
  const MaterialTabNavigator({
    super.key,
    required this.navigatorKey,
    required this.tab,
    required this.demoId,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final String tab;
  final String demoId;

  @override
  Widget build(BuildContext context) {
    return HeroControllerScope.none(
      child: Navigator(
        key: navigatorKey,
        onGenerateRoute: (settings) => m.MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => TabStackPage(
            set: CatalogSet.material,
            tab: tab,
            depth: 1,
            demoId: demoId,
          ),
        ),
      ),
    );
  }
}

/// NAV-06-tabs: four tabs, each with a stack of its own that keeps its place.
class Nav06Tabs extends StatefulWidget {
  const Nav06Tabs({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav06Tabs> createState() => _Nav06TabsState();
}

class _Nav06TabsState extends State<Nav06Tabs> {
  static const String _id = 'NAV-06-tabs';

  int _index = 0;
  final List<GlobalKey<NavigatorState>> _navigators =
      <GlobalKey<NavigatorState>>[
        for (var i = 0; i < navTabs.length; i++) GlobalKey<NavigatorState>(),
      ];

  @override
  Widget build(BuildContext context) {
    return switch (widget.set) {
      CatalogSet.material => _material(),
      CatalogSet.cupertino => _cupertino(),
    };
  }

  Widget _material() {
    return NavigatorPopHandler(
      onPopWithResult: (_) => _navigators[_index].currentState?.maybePop(),
      child: m.Scaffold(
        body: IndexedStack(
          index: _index,
          children: <Widget>[
            for (var i = 0; i < navTabs.length; i++)
              MaterialTabNavigator(
                navigatorKey: _navigators[i],
                tab: navTabs[i].$1,
                demoId: _id,
              ),
          ],
        ),
        bottomNavigationBar: m.NavigationBar(
          key: const Key('NAV-06-bar'),
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: <Widget>[
            for (final (label, icon, _) in navTabs)
              m.NavigationDestination(
                key: Key('NAV-06-${label.toLowerCase()}'),
                icon: label == 'Inbox'
                    ? m.Badge(
                        label: const Text('$inboxBadge'),
                        child: Icon(icon),
                      )
                    : Icon(icon),
                label: label,
              ),
          ],
        ),
      ),
    );
  }

  Widget _cupertino() {
    return c.CupertinoTabScaffold(
      tabBar: c.CupertinoTabBar(
        key: const Key('NAV-06-bar'),
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
        items: <BottomNavigationBarItem>[
          for (final (label, _, icon) in navTabs)
            BottomNavigationBarItem(
              // The tab bar does not put an item's own key on screen, so the icon holds it.
              icon: KeyedSubtree(
                key: Key('NAV-06-${label.toLowerCase()}'),
                child: label == 'Inbox'
                    ? CupertinoBadgedIcon(icon: icon, count: inboxBadge)
                    : Icon(icon),
              ),
              label: label,
            ),
        ],
      ),
      tabBuilder: (context, index) => c.CupertinoTabView(
        builder: (context) => TabStackPage(
          set: CatalogSet.cupertino,
          tab: navTabs[index].$1,
          depth: 1,
          demoId: _id,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-07: ShortNavigationBar

/// The older bottom bar, fixed with three items and shifting with five.
class Nav07 extends StatefulWidget {
  const Nav07({super.key});

  @override
  State<Nav07> createState() => _Nav07State();
}

class _Nav07State extends State<Nav07> {
  int _fixed = 0;
  int _shifting = 0;

  static const List<(String, IconData)> _five = <(String, IconData)>[
    ('Home', m.Icons.home),
    ('Saved', m.Icons.bookmark),
    ('Cart', m.Icons.shopping_cart),
    ('Alerts', m.Icons.notifications),
    ('Profile', m.Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = m.Theme.of(context).colorScheme;
    final shiftColors = <Color>[
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.error,
      scheme.inverseSurface,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Fixed, three items'),
        m.BottomNavigationBar(
          key: const Key('NAV-07-fixed'),
          type: m.BottomNavigationBarType.fixed,
          currentIndex: _fixed,
          onTap: (index) => setState(() => _fixed = index),
          items: <BottomNavigationBarItem>[
            for (final (label, icon) in _five.take(3))
              BottomNavigationBarItem(
                icon: Icon(
                  icon,
                  key: Key('NAV-07-fixed-${label.toLowerCase()}'),
                ),
                label: label,
              ),
          ],
        ),
        Readout('Fixed: ${_five[_fixed].$1}'),
        const Caption('Shifting, five items'),
        m.BottomNavigationBar(
          key: const Key('NAV-07-shifting'),
          type: m.BottomNavigationBarType.shifting,
          currentIndex: _shifting,
          onTap: (index) => setState(() => _shifting = index),
          selectedItemColor: scheme.onPrimary,
          unselectedItemColor: scheme.onPrimary.withValues(alpha: 0.7),
          items: <BottomNavigationBarItem>[
            for (var i = 0; i < _five.length; i++)
              BottomNavigationBarItem(
                icon: Icon(
                  _five[i].$2,
                  key: Key('NAV-07-shifting-${_five[i].$1.toLowerCase()}'),
                ),
                label: _five[i].$1,
                backgroundColor: shiftColors[i],
              ),
          ],
        ),
        Readout('Shifting: ${_five[_shifting].$1}'),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-08: NavigationRail

const List<(String, IconData, IconData)> _railItems =
    <(String, IconData, IconData)>[
      ('Mail', m.Icons.mail_outline, m.Icons.mail),
      ('Chat', m.Icons.chat_bubble_outline, m.Icons.chat_bubble),
      ('Rooms', m.Icons.groups_outlined, m.Icons.groups),
      ('Meet', m.Icons.videocam_outlined, m.Icons.videocam),
    ];

List<m.NavigationRailDestination> _railDestinations(String id) {
  return <m.NavigationRailDestination>[
    for (final (label, icon, selected) in _railItems)
      m.NavigationRailDestination(
        icon: Icon(icon, key: Key('$id-${label.toLowerCase()}')),
        selectedIcon: Icon(selected),
        label: Text(label),
      ),
  ];
}

/// A rail with four items and a leading button, with a choice of label type.
class Nav08 extends StatefulWidget {
  const Nav08({super.key});

  @override
  State<Nav08> createState() => _Nav08State();
}

class _Nav08State extends State<Nav08> {
  int _selected = 0;
  int _added = 0;
  m.NavigationRailLabelType _labels = m.NavigationRailLabelType.all;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SetChoice<m.NavigationRailLabelType>(
          key: const Key('NAV-08-labels'),
          value: _labels,
          options: const <m.NavigationRailLabelType, String>{
            m.NavigationRailLabelType.none: 'None',
            m.NavigationRailLabelType.selected: 'Selected',
            m.NavigationRailLabelType.all: 'All',
          },
          onChanged: (value) => setState(() => _labels = value),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 380,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: palette.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Row(
              children: <Widget>[
                m.NavigationRail(
                  key: const Key('NAV-08-rail'),
                  selectedIndex: _selected,
                  onDestinationSelected: (index) =>
                      setState(() => _selected = index),
                  labelType: _labels,
                  leading: m.FloatingActionButton.small(
                    key: const Key('NAV-08-fab'),
                    heroTag: null,
                    tooltip: 'Compose',
                    elevation: 0,
                    onPressed: () => setState(() => _added++),
                    child: const Icon(m.Icons.edit),
                  ),
                  destinations: _railDestinations('NAV-08'),
                ),
                const m.VerticalDivider(width: 1),
                Expanded(
                  child: Center(
                    child: Text(
                      _railItems[_selected].$1,
                      style: TextStyle(color: palette.onSurface, fontSize: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Readout('Selected: ${_railItems[_selected].$1}, compose taps: $_added'),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-09: WideNavigationRail

/// A rail that widens to show its labels beside its icons.
class Nav09 extends StatefulWidget {
  const Nav09({super.key});

  @override
  State<Nav09> createState() => _Nav09State();
}

class _Nav09State extends State<Nav09> {
  int _selected = 0;
  bool _extended = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 340,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: palette.outlineVariant),
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Row(
              children: <Widget>[
                m.NavigationRail(
                  key: const Key('NAV-09-rail'),
                  extended: _extended,
                  minExtendedWidth: 190,
                  selectedIndex: _selected,
                  onDestinationSelected: (index) =>
                      setState(() => _selected = index),
                  leading: m.IconButton(
                    key: const Key('NAV-09-toggle'),
                    tooltip: _extended ? 'Narrow the rail' : 'Widen the rail',
                    icon: Icon(_extended ? m.Icons.menu_open : m.Icons.menu),
                    onPressed: () => setState(() => _extended = !_extended),
                  ),
                  destinations: _railDestinations('NAV-09'),
                ),
                const m.VerticalDivider(width: 1),
                Expanded(
                  child: Center(
                    child: Text(
                      _railItems[_selected].$1,
                      style: TextStyle(color: palette.onSurface, fontSize: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Readout(
          'Extended: ${_extended ? 'yes' : 'no'}, selected: ${_railItems[_selected].$1}',
          key: const Key('NAV-09-state'),
        ),
      ],
    );
  }
}
