import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/page_frame.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';

// SRF-10: the scaffolds, each on a screen of its own.

/// SRF-10: the buttons that open the scaffold screens of the set.
class Srf10 extends StatelessWidget {
  const Srf10({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    return switch (set) {
      CatalogSet.material => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Caption(
            'A bar, a body, a floating button, a bottom bar, drawers, a bottom sheet and footer buttons',
          ),
          DemoButton(id: 'SRF-10-scaffold', label: 'Open the Scaffold'),
        ],
      ),
      CatalogSet.cupertino => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Caption('A navigation bar and a body'),
          DemoButton(
            id: 'SRF-10-page',
            label: 'Open the CupertinoPageScaffold',
          ),
          const Caption('A tab bar, with a page per tab'),
          DemoButton(id: 'SRF-10-tabs', label: 'Open the CupertinoTabScaffold'),
        ],
      ),
    };
  }
}

/// The screen shown when a scaffold screen is opened in the other catalog, by a link.
class _OtherSet extends StatelessWidget {
  const _OtherSet({required this.catalog});

  final String catalog;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'SRF-10',
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: PlatformNote('This screen is in the $catalog catalog.'),
      ),
    );
  }
}

/// SRF-10's Material screen: a Scaffold with every slot filled.
class Srf10ScaffoldScreen extends StatefulWidget {
  const Srf10ScaffoldScreen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf10ScaffoldScreen> createState() => _Srf10ScaffoldScreenState();
}

class _Srf10ScaffoldScreenState extends State<Srf10ScaffoldScreen> {
  int _tab = 0;
  String _last = 'none';

  void _press(String name) => setState(() => _last = name);

  @override
  Widget build(BuildContext context) {
    if (widget.set != CatalogSet.material) {
      return const _OtherSet(catalog: 'Material');
    }
    return m.Scaffold(
      key: const Key('SRF-10-scaffold'),
      appBar: m.AppBar(
        // The drawer would take the leading place, so the back button is put there by hand.
        leading: const m.BackButton(key: Key('SRF-10-back')),
        title: const Text('Scaffold'),
        actions: <Widget>[
          Builder(
            builder: (context) => m.IconButton(
              key: const Key('SRF-10-open-end-drawer'),
              tooltip: 'Open the end drawer',
              icon: const Icon(m.Icons.tune),
              onPressed: () => m.Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      drawer: m.Drawer(
        key: const Key('SRF-10-drawer'),
        child: ListView(
          children: <Widget>[
            const m.DrawerHeader(child: Text('Drawer')),
            m.ListTile(
              title: const Text('Orders'),
              onTap: () => _press('Drawer: Orders'),
            ),
            m.ListTile(
              title: const Text('Saved'),
              onTap: () => _press('Drawer: Saved'),
            ),
          ],
        ),
      ),
      endDrawer: m.Drawer(
        key: const Key('SRF-10-end-drawer'),
        child: ListView(
          children: <Widget>[
            const m.DrawerHeader(child: Text('End drawer')),
            m.ListTile(
              title: const Text('Sort by price'),
              onTap: () => _press('End drawer: Sort'),
            ),
          ],
        ),
      ),
      body: ListView(
        key: const Key('SRF-10-body'),
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const Text('The body. The tab picked below is shown here.'),
          const SizedBox(height: 8),
          Text('Tab: ${<String>['Home', 'Search', 'Bag'][_tab]}'),
          const SizedBox(height: 16),
          Builder(
            builder: (context) => Align(
              alignment: AlignmentDirectional.centerStart,
              child: m.OutlinedButton(
                key: const Key('SRF-10-open-drawer'),
                onPressed: () => m.Scaffold.of(context).openDrawer(),
                child: const Text('Open the drawer'),
              ),
            ),
          ),
          Readout('Last: $_last'),
        ],
      ),
      floatingActionButton: m.FloatingActionButton(
        key: const Key('SRF-10-fab'),
        onPressed: () => _press('Floating button'),
        child: const Icon(m.Icons.add),
      ),
      bottomSheet: m.Material(
        key: const Key('SRF-10-bottom-sheet'),
        elevation: 2,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Text('A bottom sheet that stays'),
        ),
      ),
      persistentFooterButtons: <Widget>[
        m.TextButton(
          key: const Key('SRF-10-footer-cancel'),
          onPressed: () => _press('Footer: Cancel'),
          child: const Text('Cancel'),
        ),
        m.FilledButton(
          key: const Key('SRF-10-footer-save'),
          onPressed: () => _press('Footer: Save'),
          child: const Text('Save'),
        ),
      ],
      bottomNavigationBar: m.NavigationBar(
        key: const Key('SRF-10-bottom-bar'),
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const <Widget>[
          m.NavigationDestination(
            icon: Icon(m.Icons.home_outlined),
            label: 'Home',
          ),
          m.NavigationDestination(icon: Icon(m.Icons.search), label: 'Search'),
          m.NavigationDestination(
            icon: Icon(m.Icons.shopping_bag_outlined),
            label: 'Bag',
          ),
        ],
      ),
    );
  }
}

/// SRF-10's first Cupertino screen: a CupertinoPageScaffold with a navigation bar.
class Srf10PageScreen extends StatefulWidget {
  const Srf10PageScreen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf10PageScreen> createState() => _Srf10PageScreenState();
}

class _Srf10PageScreenState extends State<Srf10PageScreen> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.set != CatalogSet.cupertino) {
      return const _OtherSet(catalog: 'Cupertino');
    }
    return c.CupertinoPageScaffold(
      key: const Key('SRF-10-page'),
      navigationBar: c.CupertinoNavigationBar(
        middle: const Text('Page scaffold'),
        trailing: c.CupertinoButton(
          key: const Key('SRF-10-edit'),
          padding: EdgeInsets.zero,
          onPressed: () => setState(() => _taps++),
          child: const Text('Edit'),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            const Text('The body, under the navigation bar.'),
            Readout('Edit taps: $_taps'),
          ],
        ),
      ),
    );
  }
}

/// SRF-10's second Cupertino screen: a CupertinoTabScaffold with a page per tab.
class Srf10TabsScreen extends StatelessWidget {
  const Srf10TabsScreen({super.key, required this.set});

  final CatalogSet set;

  static const List<(String, IconData)> _tabs = <(String, IconData)>[
    ('Home', c.CupertinoIcons.house),
    ('Search', c.CupertinoIcons.search),
    ('Bag', c.CupertinoIcons.bag),
  ];

  @override
  Widget build(BuildContext context) {
    if (set != CatalogSet.cupertino) {
      return const _OtherSet(catalog: 'Cupertino');
    }
    return c.CupertinoTabScaffold(
      key: const Key('SRF-10-tabs'),
      tabBar: c.CupertinoTabBar(
        items: <BottomNavigationBarItem>[
          for (final (label, icon) in _tabs)
            BottomNavigationBarItem(icon: Icon(icon), label: label),
        ],
      ),
      tabBuilder: (context, index) {
        return c.CupertinoPageScaffold(
          navigationBar: c.CupertinoNavigationBar(
            // Each tab has a bar of its own on the same screen, so none of them moves
            // between screens, which would need a hero tag of its own.
            transitionBetweenRoutes: false,
            leading: c.CupertinoNavigationBarBackButton(
              key: Key('SRF-10-tabs-back-$index'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            middle: Text(_tabs[index].$1),
          ),
          child: Center(child: Text('The page of the ${_tabs[index].$1} tab')),
        );
      },
    );
  }
}
