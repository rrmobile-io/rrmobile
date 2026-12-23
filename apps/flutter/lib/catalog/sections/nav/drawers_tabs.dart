import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'parts.dart';

// NAV-10 to NAV-14: drawers and tab rows. These are Material only.

const List<(String, IconData, IconData)> _drawerItems =
    <(String, IconData, IconData)>[
      ('Inbox', m.Icons.inbox_outlined, m.Icons.inbox),
      ('Sent', m.Icons.send_outlined, m.Icons.send),
      ('Drafts', m.Icons.drafts_outlined, m.Icons.drafts),
      ('Trash', m.Icons.delete_outline, m.Icons.delete),
    ];

/// The NavigationDrawer both drawer rows show: a headline, four destinations, a divider and a
/// second group.
m.NavigationDrawer _navigationDrawer({
  required Key key,
  required int selected,
  required ValueChanged<int> onSelected,
}) {
  return m.NavigationDrawer(
    key: key,
    selectedIndex: selected,
    onDestinationSelected: onSelected,
    children: <Widget>[
      const Padding(
        padding: EdgeInsetsDirectional.fromSTEB(28, 16, 16, 10),
        child: Text('Mail', style: TextStyle(fontSize: 14)),
      ),
      for (final (label, icon, selectedIcon) in _drawerItems)
        m.NavigationDrawerDestination(
          icon: Icon(icon),
          selectedIcon: Icon(selectedIcon),
          label: Text(label),
        ),
      const Padding(
        padding: EdgeInsetsDirectional.fromSTEB(28, 16, 28, 10),
        child: m.Divider(),
      ),
      const m.NavigationDrawerDestination(
        icon: Icon(m.Icons.label_outline),
        label: Text('Receipts'),
      ),
    ],
  );
}

String _drawerLabel(int index) =>
    index < _drawerItems.length ? _drawerItems[index].$1 : 'Receipts';

// ---------------------------------------------------------------------------------------------
// NAV-10: ModalNavigationDrawer, ModalDrawerSheet

class Nav10 extends StatelessWidget {
  const Nav10({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(
      id: 'NAV-10-drawers',
      label: 'Open the screen with drawers',
    );
  }
}

/// NAV-10-drawers: a NavigationDrawer at the start, a plain Drawer at the end. Each opens from
/// the bar's button, by a swipe from its edge, and from a button in the page.
class Nav10Drawers extends StatefulWidget {
  const Nav10Drawers({super.key});

  @override
  State<Nav10Drawers> createState() => _Nav10DrawersState();
}

class _Nav10DrawersState extends State<Nav10Drawers> {
  static const String _id = 'NAV-10-drawers';
  final GlobalKey<m.ScaffoldState> _scaffold = GlobalKey<m.ScaffoldState>();
  int _selected = 0;
  String _end = 'nothing yet';

  @override
  Widget build(BuildContext context) {
    return m.Scaffold(
      key: _scaffold,
      appBar: m.AppBar(
        // The bar's leading button opens the start drawer, as Scaffold makes it.
        title: const Text('Drawers'),
        actions: <Widget>[
          m.IconButton(
            key: const Key('NAV-10-end-button'),
            tooltip: 'Open the end drawer',
            icon: const Icon(m.Icons.tune),
            onPressed: () => _scaffold.currentState?.openEndDrawer(),
          ),
          const DemoCloseButton(set: CatalogSet.material, id: _id),
        ],
      ),
      drawer: _navigationDrawer(
        key: const Key('NAV-10-drawer'),
        selected: _selected,
        onSelected: (index) {
          setState(() => _selected = index);
          _scaffold.currentState?.closeDrawer();
        },
      ),
      endDrawer: m.Drawer(
        key: const Key('NAV-10-end-drawer'),
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: <Widget>[
              const m.ListTile(title: Text('Filters')),
              for (final label in <String>['Unread', 'Starred', 'With files'])
                m.ListTile(
                  leading: const Icon(m.Icons.filter_list),
                  title: Text(label),
                  onTap: () {
                    setState(() => _end = label);
                    _scaffold.currentState?.closeEndDrawer();
                  },
                ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Readout('Folder: ${_drawerLabel(_selected)}, filter: $_end'),
          const SizedBox(height: 12),
          m.FilledButton(
            key: const Key('NAV-10-open-start'),
            onPressed: () => _scaffold.currentState?.openDrawer(),
            child: const Text('Open the start drawer'),
          ),
          const SizedBox(height: 8),
          m.OutlinedButton(
            key: const Key('NAV-10-open-end'),
            onPressed: () => _scaffold.currentState?.openEndDrawer(),
            child: const Text('Open the end drawer'),
          ),
          const SizedBox(height: 12),
          const ScreenText('Or swipe in from either edge of the screen.'),
        ],
      ),
    );
  }
}

Widget nav10Drawers(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => const Nav10Drawers(),
  CatalogSet.cupertino => const MaterialOnlyScreen(
    id: 'NAV-10-drawers',
    title: 'Drawers',
  ),
};

// ---------------------------------------------------------------------------------------------
// NAV-12: PermanentNavigationDrawer, PermanentDrawerSheet

class Nav12 extends StatelessWidget {
  const Nav12({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(
      id: 'NAV-12-permanent',
      label: 'Open the permanent drawer',
    );
  }
}

/// NAV-12-permanent: a NavigationDrawer that is always open, in a Row beside a list.
class Nav12Permanent extends StatefulWidget {
  const Nav12Permanent({super.key});

  @override
  State<Nav12Permanent> createState() => _Nav12PermanentState();
}

class _Nav12PermanentState extends State<Nav12Permanent> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    const set = CatalogSet.material;
    return m.Scaffold(
      appBar: m.AppBar(
        leading: const DemoCloseButton(set: set, id: 'NAV-12-permanent'),
        title: Text(_drawerLabel(_selected)),
      ),
      body: Row(
        children: <Widget>[
          SizedBox(
            width: 220,
            child: _navigationDrawer(
              key: const Key('NAV-12-drawer'),
              selected: _selected,
              onSelected: (index) => setState(() => _selected = index),
            ),
          ),
          const Expanded(
            child: LongList(set: set, listKey: Key('NAV-12-list')),
          ),
        ],
      ),
    );
  }
}

Widget nav12Permanent(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => const Nav12Permanent(),
  CatalogSet.cupertino => const MaterialOnlyScreen(
    id: 'NAV-12-permanent',
    title: 'Permanent drawer',
  ),
};

// ---------------------------------------------------------------------------------------------
// NAV-13: PrimaryTabRow, SecondaryTabRow

/// The pages under a tab bar, one per tab, that swipe.
Widget _tabPages(BuildContext context, Key key, List<String> labels) {
  final palette = Palette.of(context);
  return SizedBox(
    height: 120,
    child: m.TabBarView(
      key: key,
      children: <Widget>[
        for (final label in labels)
          ColoredBox(
            color: palette.surfaceContainer,
            child: Center(
              child: Text(
                'The $label page. Swipe for the next one.',
                style: TextStyle(color: palette.onSurface),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A tab bar's selection, reported under it.
class _TabReadout extends StatefulWidget {
  const _TabReadout({required this.labels});

  final List<String> labels;

  @override
  State<_TabReadout> createState() => _TabReadoutState();
}

class _TabReadoutState extends State<_TabReadout> {
  m.TabController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = m.DefaultTabController.of(context);
    if (controller != _controller) {
      _controller?.removeListener(_changed);
      _controller = controller..addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _controller?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Readout('Selected: ${widget.labels[_controller!.index]}');
  }
}

/// Primary tabs with text and icons, secondary tabs with text, and tabs with icons only.
class Nav13 extends StatelessWidget {
  const Nav13({super.key});

  static const List<(String, IconData)> _tabs = <(String, IconData)>[
    ('Flights', m.Icons.flight),
    ('Trips', m.Icons.luggage),
    ('Explore', m.Icons.explore),
  ];

  @override
  Widget build(BuildContext context) {
    final labels = <String>[for (final tab in _tabs) tab.$1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('TabBar, icons and text'),
        m.DefaultTabController(
          length: _tabs.length,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              m.TabBar(
                key: const Key('NAV-13-primary'),
                tabs: <Widget>[
                  for (final (label, icon) in _tabs)
                    m.Tab(
                      key: Key('NAV-13-primary-${label.toLowerCase()}'),
                      icon: Icon(icon),
                      text: label,
                    ),
                ],
              ),
              _tabPages(context, const Key('NAV-13-pager'), labels),
              _TabReadout(labels: labels),
            ],
          ),
        ),
        const Caption('TabBar.secondary, text'),
        m.DefaultTabController(
          length: _tabs.length,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              m.TabBar.secondary(
                key: const Key('NAV-13-secondary'),
                tabs: <Widget>[
                  for (final (label, _) in _tabs)
                    m.Tab(
                      key: Key('NAV-13-secondary-${label.toLowerCase()}'),
                      text: label,
                    ),
                ],
              ),
              _tabPages(context, const Key('NAV-13-secondary-pager'), labels),
              _TabReadout(labels: labels),
            ],
          ),
        ),
        const Caption('TabBar, icons only'),
        m.DefaultTabController(
          length: _tabs.length,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              m.TabBar(
                key: const Key('NAV-13-icons'),
                tabs: <Widget>[
                  for (final (label, icon) in _tabs)
                    m.Tab(
                      key: Key('NAV-13-icons-${label.toLowerCase()}'),
                      icon: Icon(icon, semanticLabel: label),
                    ),
                ],
              ),
              _TabReadout(labels: labels),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-14: PrimaryScrollableTabRow, SecondaryScrollableTabRow

/// Twelve tabs that scroll, once with each alignment a scrolling tab bar takes.
class Nav14 extends StatelessWidget {
  const Nav14({super.key});

  static const List<String> _labels = <String>[
    'All',
    'Dresses',
    'Shirts',
    'Shoes',
    'Bags',
    'Sunglasses',
    'Jewellery',
    'Watches',
    'Hats',
    'Scarves',
    'Belts',
    'Sale',
  ];

  Widget _bar(String id, m.TabAlignment alignment, {bool secondary = false}) {
    final tabs = <Widget>[
      for (final label in _labels)
        m.Tab(key: Key('$id-${label.toLowerCase()}'), text: label),
    ];
    return m.DefaultTabController(
      length: _labels.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (secondary)
            m.TabBar.secondary(
              key: Key(id),
              isScrollable: true,
              tabAlignment: alignment,
              tabs: tabs,
            )
          else
            m.TabBar(
              key: Key(id),
              isScrollable: true,
              tabAlignment: alignment,
              tabs: tabs,
            ),
          const _TabReadout(labels: _labels),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('TabAlignment.start'),
        _bar('NAV-14-start', m.TabAlignment.start),
        const Caption('TabAlignment.startOffset, the default'),
        _bar('NAV-14-start-offset', m.TabAlignment.startOffset),
        const Caption('TabAlignment.center'),
        _bar('NAV-14-center', m.TabAlignment.center),
        const Caption('TabBar.secondary, TabAlignment.start'),
        _bar('NAV-14-secondary', m.TabAlignment.start, secondary: true),
      ],
    );
  }
}
