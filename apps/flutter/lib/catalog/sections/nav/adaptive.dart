import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../shell/page_frame.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'bars_rails.dart';
import 'parts.dart';

// NAV-17 and NAV-18: navigation that follows the width of the window. Each screen has a slider
// or a switch that lays the page out as if the window were wider or narrower, so a phone can
// show every form.

/// The narrowest and widest window the screens pretend to have.
const double _minWidth = 320;
const double _maxWidth = 1200;

/// The form NAV-17's navigation takes at a width, as Material's guidance sets it.
String _formAt(CatalogSet set, double width) {
  return switch (set) {
    CatalogSet.material =>
      width < 600
          ? 'NavigationBar'
          : width < 840
          ? 'NavigationRail'
          : 'NavigationDrawer',
    CatalogSet.cupertino => width < 600 ? 'CupertinoTabScaffold' : 'Sidebar',
  };
}

// ---------------------------------------------------------------------------------------------
// NAV-17: Navigation that changes form with the window

class Nav17 extends StatelessWidget {
  const Nav17({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(id: 'NAV-17-adaptive', label: 'Open the adaptive screen');
  }
}

/// NAV-17-adaptive: one screen whose navigation is a bar, a rail or a drawer by its width.
class Nav17Adaptive extends StatefulWidget {
  const Nav17Adaptive({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav17Adaptive> createState() => _Nav17AdaptiveState();
}

class _Nav17AdaptiveState extends State<Nav17Adaptive> {
  static const String _id = 'NAV-17-adaptive';

  /// The width the page is laid out at, or null for the window's own.
  double? _width;
  int _selected = 0;
  final c.CupertinoTabController _tabs = c.CupertinoTabController();

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (_tabs.index != _selected) {
        setState(() => _selected = _tabs.index);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _selected = index);
    _tabs.index = index;
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final body = LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        final width = (_width ?? room).clamp(_minWidth, _maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
              child: SetSlider(
                key: const Key('NAV-17-width'),
                value: width,
                min: _minWidth,
                max: _maxWidth,
                onChanged: (value) => setState(() => _width = value),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Readout(
                'Width: ${width.round()}, form: ${_formAt(set, width)}, '
                'tab: ${navTabs[_selected].$1}',
                key: const Key('NAV-17-type'),
              ),
            ),
            Expanded(
              child: ClipRect(
                child: WidthFrame(
                  key: const Key('NAV-17-window'),
                  width: width,
                  child: switch (set) {
                    CatalogSet.material => _material(width),
                    CatalogSet.cupertino => _cupertino(width),
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
    return switch (set) {
      CatalogSet.material => m.Scaffold(
        appBar: m.AppBar(
          leading: DemoCloseButton(set: set, id: _id),
          title: const Text('Adaptive navigation'),
        ),
        body: body,
      ),
      CatalogSet.cupertino => c.CupertinoPageScaffold(
        navigationBar: c.CupertinoNavigationBar(
          leading: DemoCloseButton(set: set, id: _id),
          middle: const Text('Adaptive navigation'),
        ),
        child: SafeArea(child: body),
      ),
    };
  }

  Widget _content(CatalogSet set) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: ScreenText(navTabs[_selected].$1, style: AppType.titleLarge),
        ),
        Expanded(child: LongList(set: set, count: 20)),
      ],
    );
  }

  Widget _material(double width) {
    const set = CatalogSet.material;
    final destinations = navTabs;
    if (width < 600) {
      return Column(
        children: <Widget>[
          Expanded(child: _content(set)),
          m.NavigationBar(
            key: const Key('NAV-17-bar'),
            selectedIndex: _selected,
            onDestinationSelected: _select,
            destinations: <Widget>[
              for (final (label, icon, _) in destinations)
                m.NavigationDestination(icon: Icon(icon), label: label),
            ],
          ),
        ],
      );
    }
    if (width < 840) {
      return Row(
        children: <Widget>[
          m.NavigationRail(
            key: const Key('NAV-17-rail'),
            selectedIndex: _selected,
            onDestinationSelected: _select,
            labelType: m.NavigationRailLabelType.all,
            destinations: <m.NavigationRailDestination>[
              for (final (label, icon, _) in destinations)
                m.NavigationRailDestination(
                  icon: Icon(icon),
                  label: Text(label),
                ),
            ],
          ),
          const m.VerticalDivider(width: 1),
          Expanded(child: _content(set)),
        ],
      );
    }
    return Row(
      children: <Widget>[
        SizedBox(
          width: 280,
          child: m.NavigationDrawer(
            key: const Key('NAV-17-drawer'),
            selectedIndex: _selected,
            onDestinationSelected: _select,
            children: <Widget>[
              const SizedBox(height: 16),
              for (final (label, icon, _) in destinations)
                m.NavigationDrawerDestination(
                  icon: Icon(icon),
                  label: Text(label),
                ),
            ],
          ),
        ),
        Expanded(child: _content(set)),
      ],
    );
  }

  Widget _cupertino(double width) {
    const set = CatalogSet.cupertino;
    final palette = Palette.of(context);
    if (width < 600) {
      return c.CupertinoTabScaffold(
        key: const Key('NAV-17-bar'),
        controller: _tabs,
        tabBar: c.CupertinoTabBar(
          items: <BottomNavigationBarItem>[
            for (final (label, _, icon) in navTabs)
              BottomNavigationBarItem(icon: Icon(icon), label: label),
          ],
        ),
        tabBuilder: (context, index) => _content(set),
      );
    }
    // Cupertino has no sidebar widget: apps make one from rows, as here.
    return Row(
      children: <Widget>[
        SizedBox(
          key: const Key('NAV-17-sidebar'),
          width: 260,
          child: ColoredBox(
            color: palette.surfaceContainerLow,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: <Widget>[
                for (var i = 0; i < navTabs.length; i++)
                  c.CupertinoListTile(
                    leading: Icon(navTabs[i].$3),
                    title: Text(navTabs[i].$1),
                    backgroundColor: i == _selected
                        ? palette.surfaceContainerHighest
                        : null,
                    onTap: () => _select(i),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: _content(set)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-18: NavigationSplitView

class Nav18 extends StatelessWidget {
  const Nav18({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(id: 'NAV-18-split', label: 'Open the list and detail');
  }
}

/// NAV-18-split: a list and its detail side by side when wide, a pushed page when narrow.
class Nav18Split extends StatefulWidget {
  const Nav18Split({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav18Split> createState() => _Nav18SplitState();
}

class _Nav18SplitState extends State<Nav18Split> {
  static const String _id = 'NAV-18-split';
  bool _wide = false;
  int? _selected;

  String _order(int index) => 'Order ${1001 + index}';

  void _open(BuildContext context, int index, bool twoPanes) {
    setState(() => _selected = index);
    if (twoPanes) {
      return;
    }
    final page = PageFrame(
      title: _order(index),
      child: _Detail(order: _order(index)),
    );
    Navigator.of(context).push(switch (widget.set) {
      CatalogSet.material => m.MaterialPageRoute<void>(builder: (_) => page),
      CatalogSet.cupertino => c.CupertinoPageRoute<void>(builder: (_) => page),
    });
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final body = LayoutBuilder(
      builder: (context, constraints) {
        final width = _wide ? 900.0 : constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
              child: RowSwitch(
                key: const Key('NAV-18-two-panes'),
                label: 'Lay out as a wide window',
                value: _wide,
                onChanged: (value) => setState(() => _wide = value),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Readout(
                'Panes: ${width >= 600 ? 'two' : 'one'}, '
                'selected: ${_selected == null ? 'none' : _order(_selected!)}',
              ),
            ),
            Expanded(
              child: ClipRect(
                child: WidthFrame(
                  width: width,
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        _panes(context, constraints.maxWidth >= 600),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    return switch (set) {
      CatalogSet.material => m.Scaffold(
        appBar: m.AppBar(
          leading: DemoCloseButton(set: set, id: _id),
          title: const Text('Orders'),
        ),
        body: body,
      ),
      CatalogSet.cupertino => c.CupertinoPageScaffold(
        navigationBar: c.CupertinoNavigationBar(
          leading: DemoCloseButton(set: set, id: _id),
          middle: const Text('Orders'),
        ),
        child: SafeArea(child: body),
      ),
    };
  }

  Widget _panes(BuildContext context, bool twoPanes) {
    final palette = Palette.of(context);
    final list = ListView.builder(
      key: const Key('NAV-18-list-pane'),
      itemCount: 20,
      itemBuilder: (context, index) => NavigationRow(
        key: Key('NAV-18-order-${1001 + index}'),
        title: _order(index),
        caption: index == _selected ? 'Selected' : 'Two items',
        onTap: () => _open(context, index, twoPanes),
      ),
    );
    if (!twoPanes) {
      return list;
    }
    return Row(
      children: <Widget>[
        SizedBox(width: 320, child: list),
        SizedBox(width: 1, child: ColoredBox(color: palette.outlineVariant)),
        Expanded(
          child: KeyedSubtree(
            key: const Key('NAV-18-detail-pane'),
            child: _selected == null
                ? const Center(child: ScreenText('Pick an order.'))
                : _Detail(order: _order(_selected!)),
          ),
        ),
      ],
    );
  }
}

/// The detail of one order: the same in the side pane and on a pushed page.
class _Detail extends StatelessWidget {
  const _Detail({required this.order});

  final String order;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        ScreenText(order, style: AppType.titleLarge),
        const SizedBox(height: 8),
        const ScreenText('Two items, shipped on Monday.'),
        const SizedBox(height: 4),
        const ScreenText('Linen shirt, size M'),
        const ScreenText('Canvas tote'),
      ],
    );
  }
}
