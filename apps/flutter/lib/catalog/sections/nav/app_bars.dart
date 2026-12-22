import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'parts.dart';

// NAV-01 to NAV-05: the bars at the top and the bottom of a screen. Most of them need a screen
// of their own, so their rows hold buttons that open one.

// ---------------------------------------------------------------------------------------------
// NAV-01: The navigation bar

/// The buttons that open each kind of top bar, and in Material a bare NavigationToolbar, the
/// base widget that lays out every app bar.
class Nav01 extends StatelessWidget {
  const Nav01({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DemoButton(
          id: 'NAV-01-bar',
          label: 'A title with leading and trailing buttons',
        ),
        const SizedBox(height: 8),
        DemoButton(id: 'NAV-01-centered', label: 'A centered title'),
        const SizedBox(height: 8),
        DemoButton(
          id: 'NAV-01-medium',
          label: switch (set) {
            CatalogSet.material => 'SliverAppBar.medium',
            CatalogSet.cupertino => 'A sliver bar that always shows its title',
          },
        ),
        const SizedBox(height: 8),
        DemoButton(id: 'NAV-01-large', label: 'A large title'),
        if (set == CatalogSet.material) ...<Widget>[
          const Caption('NavigationToolbar, the layout inside every AppBar'),
          SizedBox(
            key: const Key('NAV-01-toolbar'),
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surfaceContainer,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: NavigationToolbar(
                leading: const Icon(m.Icons.menu),
                middle: Text(
                  'Toolbar',
                  style: TextStyle(color: palette.onSurface),
                ),
                trailing: const Icon(m.Icons.more_vert),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// NAV-01-bar: a bar with a title, a leading button and two trailing buttons.
Widget nav01Bar(BuildContext context, CatalogSet set) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      appBar: m.AppBar(
        key: const Key('NAV-01-bar'),
        leading: DemoCloseButton(set: set, id: 'NAV-01-bar'),
        title: const Text('Inbox'),
        centerTitle: false,
        actions: <Widget>[
          m.IconButton(
            tooltip: 'Search',
            icon: const Icon(m.Icons.search),
            onPressed: () {},
          ),
          m.IconButton(
            tooltip: 'Edit',
            icon: const Icon(m.Icons.edit),
            onPressed: () {},
          ),
        ],
      ),
      body: LongList(set: set),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        key: const Key('NAV-01-bar'),
        leading: DemoCloseButton(set: set, id: 'NAV-01-bar'),
        middle: const Text('Inbox'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            c.CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {},
              child: const Icon(c.CupertinoIcons.search),
            ),
            c.CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {},
              child: const Icon(c.CupertinoIcons.pencil),
            ),
          ],
        ),
      ),
      child: SafeArea(child: LongList(set: set)),
    ),
  };
}

/// NAV-01-centered: a bar with its title in the middle.
Widget nav01Centered(BuildContext context, CatalogSet set) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      appBar: m.AppBar(
        key: const Key('NAV-01-centered'),
        leading: DemoCloseButton(set: set, id: 'NAV-01-centered'),
        title: const Text('Centered'),
        centerTitle: true,
      ),
      body: LongList(set: set),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        key: const Key('NAV-01-centered'),
        leading: DemoCloseButton(set: set, id: 'NAV-01-centered'),
        middle: const Text('Centered'),
      ),
      child: SafeArea(child: LongList(set: set)),
    ),
  };
}

/// NAV-01-medium: SliverAppBar.medium in Material; in Cupertino, a sliver bar whose small
/// title is shown even while the large one is.
Widget nav01Medium(BuildContext context, CatalogSet set) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          m.SliverAppBar.medium(
            key: const Key('NAV-01-medium'),
            leading: DemoCloseButton(set: set, id: 'NAV-01-medium'),
            title: const Text('Medium title'),
          ),
          longSliverList(set),
        ],
      ),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: <Widget>[
          c.CupertinoSliverNavigationBar(
            key: const Key('NAV-01-medium'),
            leading: DemoCloseButton(set: set, id: 'NAV-01-medium'),
            largeTitle: const Text('Always shown'),
            middle: const Text('Always shown'),
            alwaysShowMiddle: true,
          ),
          longSliverList(set),
        ],
      ),
    ),
  };
}

/// NAV-01-large: SliverAppBar.large, or a CupertinoSliverNavigationBar with a large title.
Widget nav01Large(BuildContext context, CatalogSet set) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          m.SliverAppBar.large(
            key: const Key('NAV-01-large'),
            leading: DemoCloseButton(set: set, id: 'NAV-01-large'),
            title: const Text('Large title'),
            actions: <Widget>[
              m.IconButton(
                tooltip: 'Add',
                icon: const Icon(m.Icons.add),
                onPressed: () {},
              ),
            ],
          ),
          longSliverList(set),
        ],
      ),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: <Widget>[
          c.CupertinoSliverNavigationBar(
            key: const Key('NAV-01-large'),
            leading: DemoCloseButton(set: set, id: 'NAV-01-large'),
            largeTitle: const Text('Large title'),
            trailing: c.CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {},
              child: const Icon(c.CupertinoIcons.add),
            ),
          ),
          longSliverList(set),
        ],
      ),
    ),
  };
}

// ---------------------------------------------------------------------------------------------
// NAV-02: Flexible top app bars

class Nav02 extends StatelessWidget {
  const Nav02({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DemoButton(id: 'NAV-02-photo', label: 'A photo behind the title'),
        const SizedBox(height: 8),
        DemoButton(id: 'NAV-02-subtitle', label: 'A title with a subtitle'),
        const SizedBox(height: 8),
        DemoButton(id: 'NAV-02-search', label: 'A search field under the bar'),
      ],
    );
  }
}

/// The picture behind NAV-02's bar.
Widget _photo() {
  return Image.network(
    demoImage('hero-01')!,
    key: const Key('NAV-02-photo-image'),
    fit: BoxFit.cover,
    errorBuilder: (context, error, stack) =>
        ColoredBox(color: Palette.of(context).surfaceContainerHigh),
  );
}

/// NAV-02-photo: a SliverAppBar with a FlexibleSpaceBar that shrinks as the list scrolls. In
/// Cupertino, a see-through bar over a photo at the top of the list.
Widget nav02Photo(BuildContext context, CatalogSet set) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      body: CustomScrollView(
        slivers: <Widget>[
          m.SliverAppBar(
            key: const Key('NAV-02-photo'),
            leading: DemoCloseButton(set: set, id: 'NAV-02-photo'),
            pinned: true,
            stretch: true,
            expandedHeight: 240,
            flexibleSpace: m.FlexibleSpaceBar(
              title: const Text('Summer edit'),
              background: _photo(),
            ),
          ),
          longSliverList(set),
        ],
      ),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        key: const Key('NAV-02-photo'),
        leading: DemoCloseButton(set: set, id: 'NAV-02-photo'),
        middle: const Text('Summer edit'),
        backgroundColor: const Color(0x00000000),
        border: null,
      ),
      child: ListView.builder(
        padding: EdgeInsets.zero,
        itemCount: 41,
        itemBuilder: (context, index) => index == 0
            ? SizedBox(height: 260, child: _photo())
            : listRow(set, index - 1),
      ),
    ),
  };
}

/// NAV-02-subtitle: a title of two lines.
Widget nav02Subtitle(BuildContext context, CatalogSet set) {
  final palette = Palette.of(context);
  const title = 'Order 1042';
  const subtitle = 'Shipped, arrives on Friday';
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      appBar: m.AppBar(
        key: const Key('NAV-02-subtitle'),
        leading: DemoCloseButton(set: set, id: 'NAV-02-subtitle'),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(title),
            Text(
              subtitle,
              style: m.Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.onSurfaceVariant),
            ),
          ],
        ),
      ),
      body: LongList(set: set),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        key: const Key('NAV-02-subtitle'),
        leading: DemoCloseButton(set: set, id: 'NAV-02-subtitle'),
        middle: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(title),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(child: LongList(set: set)),
    ),
  };
}

/// NAV-02-search: an AppBar with a search field in its `bottom`, or a large Cupertino bar with
/// a search field in its own `bottom`.
Widget nav02Search(BuildContext context, CatalogSet set) {
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      appBar: m.AppBar(
        key: const Key('NAV-02-search'),
        leading: DemoCloseButton(set: set, id: 'NAV-02-search'),
        title: const Text('Products'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(72),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
            child: m.SearchBar(
              key: Key('NAV-02-search-field'),
              hintText: 'Search products',
              leading: Icon(m.Icons.search),
            ),
          ),
        ),
      ),
      body: LongList(set: set),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar.large(
        key: const Key('NAV-02-search'),
        leading: DemoCloseButton(set: set, id: 'NAV-02-search'),
        largeTitle: const Text('Products'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(48),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: c.CupertinoSearchTextField(
              key: Key('NAV-02-search-field'),
              placeholder: 'Search products',
            ),
          ),
        ),
      ),
      child: SafeArea(child: LongList(set: set)),
    ),
  };
}

// ---------------------------------------------------------------------------------------------
// NAV-03: Top app bar scroll behaviors

class Nav03 extends StatelessWidget {
  const Nav03({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: switch (set) {
        CatalogSet.material => <Widget>[
          DemoButton(id: 'NAV-03-pinned', label: 'Pinned'),
          const SizedBox(height: 8),
          DemoButton(id: 'NAV-03-floating', label: 'Floating'),
          const SizedBox(height: 8),
          DemoButton(id: 'NAV-03-snap', label: 'Floating with snap'),
          const SizedBox(height: 8),
          DemoButton(id: 'NAV-03-stretch', label: 'Stretch'),
          const SizedBox(height: 8),
          DemoButton(
            id: 'NAV-03-scrolled-under',
            label: 'A shadow when the list scrolls under',
          ),
        ],
        CatalogSet.cupertino => <Widget>[
          DemoButton(
            id: 'NAV-03-pinned',
            label: 'A large title that collapses',
          ),
          const SizedBox(height: 8),
          DemoButton(
            id: 'NAV-03-stretch',
            label: 'A large title that stretches',
          ),
          const SizedBox(height: 8),
          DemoButton(
            id: 'NAV-03-scrolled-under',
            label: 'A background only when the list scrolls under',
          ),
        ],
      },
    );
  }
}

/// One screen of NAV-03: a SliverAppBar with one behavior over a long list.
Widget _materialSliverScreen(
  String id,
  CatalogSet set, {
  bool pinned = false,
  bool floating = false,
  bool snap = false,
  bool stretch = false,
}) {
  return m.Scaffold(
    body: CustomScrollView(
      key: Key('$id-list'),
      physics: stretch
          ? const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())
          : null,
      slivers: <Widget>[
        m.SliverAppBar(
          key: Key('$id-bar'),
          leading: DemoCloseButton(set: set, id: id),
          title: Text(id.substring('NAV-03-'.length)),
          pinned: pinned,
          floating: floating,
          snap: snap,
          stretch: stretch,
          expandedHeight: stretch ? 200 : null,
          flexibleSpace: stretch
              ? m.FlexibleSpaceBar(
                  stretchModes: const <m.StretchMode>[
                    m.StretchMode.zoomBackground,
                    m.StretchMode.blurBackground,
                  ],
                  background: _photo(),
                )
              : null,
        ),
        longSliverList(set, count: 60),
      ],
    ),
  );
}

/// A Cupertino sliver bar with a large title that collapses as the list scrolls.
Widget _cupertinoSliverScreen(
  String id,
  CatalogSet set, {
  bool stretch = false,
}) {
  return c.CupertinoPageScaffold(
    child: CustomScrollView(
      key: Key('$id-list'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: <Widget>[
        c.CupertinoSliverNavigationBar(
          key: Key('$id-bar'),
          leading: DemoCloseButton(set: set, id: id),
          largeTitle: Text(stretch ? 'Stretches' : 'Collapses'),
          stretch: stretch,
        ),
        longSliverList(set, count: 60),
      ],
    ),
  );
}

Widget nav03Pinned(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => _materialSliverScreen(
    'NAV-03-pinned',
    set,
    pinned: true,
  ),
  CatalogSet.cupertino => _cupertinoSliverScreen('NAV-03-pinned', set),
};

Widget nav03Floating(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => _materialSliverScreen(
    'NAV-03-floating',
    set,
    floating: true,
  ),
  CatalogSet.cupertino => const MaterialOnlyScreen(
    id: 'NAV-03-floating',
    title: 'Floating',
  ),
};

Widget nav03Snap(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => _materialSliverScreen(
    'NAV-03-snap',
    set,
    floating: true,
    snap: true,
  ),
  CatalogSet.cupertino => const MaterialOnlyScreen(
    id: 'NAV-03-snap',
    title: 'Snap',
  ),
};

Widget nav03Stretch(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => _materialSliverScreen(
    'NAV-03-stretch',
    set,
    pinned: true,
    stretch: true,
  ),
  CatalogSet.cupertino => _cupertinoSliverScreen(
    'NAV-03-stretch',
    set,
    stretch: true,
  ),
};

/// NAV-03-scrolled-under: an AppBar whose shadow and tint show only once the list scrolls
/// under it; in Cupertino, a bar whose background shows only then.
Widget nav03ScrolledUnder(BuildContext context, CatalogSet set) {
  const id = 'NAV-03-scrolled-under';
  return switch (set) {
    CatalogSet.material => m.Scaffold(
      appBar: m.AppBar(
        key: const Key('$id-bar'),
        leading: DemoCloseButton(set: set, id: id),
        title: const Text('Scrolled under'),
        scrolledUnderElevation: 6,
      ),
      body: LongList(set: set, count: 60, listKey: const Key('$id-list')),
    ),
    CatalogSet.cupertino => c.CupertinoPageScaffold(
      navigationBar: c.CupertinoNavigationBar(
        key: const Key('$id-bar'),
        leading: DemoCloseButton(set: set, id: id),
        middle: const Text('Scrolled under'),
        automaticBackgroundVisibility: true,
      ),
      child: LongList(set: set, count: 60, listKey: const Key('$id-list')),
    ),
  };
}

// ---------------------------------------------------------------------------------------------
// NAV-04: Toolbar items that overflow

/// Two actions in the bar and three more in an overflow menu, in a bar that sits in the row.
class Nav04 extends StatefulWidget {
  const Nav04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav04> createState() => _Nav04State();
}

class _Nav04State extends State<Nav04> {
  String _last = 'nothing yet';

  static const List<String> _more = <String>['Share', 'Print', 'Archive'];

  void _pick(String action) => setState(() => _last = action);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Picked: $_last', key: const Key('NAV-04-readout')),
      ],
    );
  }

  Widget _material() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 56,
          child: m.AppBar(
            key: const Key('NAV-04-bar'),
            automaticallyImplyLeading: false,
            primary: false,
            title: const Text('Note'),
            actions: <Widget>[
              m.IconButton(
                key: const Key('NAV-04-search'),
                tooltip: 'Search',
                icon: const Icon(m.Icons.search),
                onPressed: () => _pick('Search'),
              ),
              m.IconButton(
                key: const Key('NAV-04-edit'),
                tooltip: 'Edit',
                icon: const Icon(m.Icons.edit),
                onPressed: () => _pick('Edit'),
              ),
              m.PopupMenuButton<String>(
                key: const Key('NAV-04-overflow'),
                tooltip: 'More',
                onSelected: _pick,
                itemBuilder: (context) => <m.PopupMenuEntry<String>>[
                  for (final action in _more)
                    m.PopupMenuItem<String>(value: action, child: Text(action)),
                ],
              ),
            ],
          ),
        ),
        const Caption(
          'OverflowBar: buttons that wrap onto a column when the row is full',
        ),
        m.OverflowBar(
          key: const Key('NAV-04-overflow-bar'),
          spacing: 8,
          overflowSpacing: 4,
          overflowAlignment: m.OverflowBarAlignment.end,
          alignment: MainAxisAlignment.end,
          children: <Widget>[
            for (final action in <String>[
              'Discard draft',
              'Save for later',
              'Send now',
            ])
              m.TextButton(onPressed: () => _pick(action), child: Text(action)),
          ],
        ),
      ],
    );
  }

  Widget _cupertino() {
    final palette = Palette.of(context);
    return SizedBox(
      height: 44,
      child: DecoratedBox(
        key: const Key('NAV-04-bar'),
        decoration: BoxDecoration(
          color: palette.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: NavigationToolbar(
          middle: const Text('Note'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              c.CupertinoButton(
                key: const Key('NAV-04-search'),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onPressed: () => _pick('Search'),
                child: const Icon(c.CupertinoIcons.search),
              ),
              c.CupertinoButton(
                key: const Key('NAV-04-edit'),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onPressed: () => _pick('Edit'),
                child: const Icon(c.CupertinoIcons.pencil),
              ),
              c.CupertinoMenuAnchor(
                key: const Key('NAV-04-overflow'),
                menuChildren: <Widget>[
                  for (final action in _more)
                    c.CupertinoMenuItem(
                      onPressed: () => _pick(action),
                      child: Text(action),
                    ),
                ],
                builder: (context, controller, child) => c.CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  onPressed: () => controller.isOpen
                      ? controller.close()
                      : controller.open(),
                  child: const Icon(c.CupertinoIcons.ellipsis_circle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// NAV-05: The bottom bar

class Nav05 extends StatelessWidget {
  const Nav05({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        DemoButton(
          id: 'NAV-05-bar',
          label: switch (set) {
            CatalogSet.material => 'BottomAppBar with a notched button',
            CatalogSet.cupertino => 'A bottom bar with four actions',
          },
        ),
        if (set == CatalogSet.material) ...<Widget>[
          const SizedBox(height: 8),
          DemoButton(id: 'NAV-05-footer', label: 'persistentFooterButtons'),
        ],
      ],
    );
  }
}

/// NAV-05-bar: a bar of four actions under a list.
class Nav05Bar extends StatefulWidget {
  const Nav05Bar({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Nav05Bar> createState() => _Nav05BarState();
}

class _Nav05BarState extends State<Nav05Bar> {
  String _last = 'nothing yet';

  void _pick(String action) => setState(() => _last = action);

  static const String _id = 'NAV-05-bar';

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final readout = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
      child: Readout('Tapped: $_last', key: const Key('NAV-05-readout')),
    );
    switch (set) {
      case CatalogSet.material:
        return m.Scaffold(
          appBar: m.AppBar(
            leading: DemoCloseButton(set: set, id: _id),
            title: const Text('Bottom app bar'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              readout,
              Expanded(
                child: LongList(set: set, listKey: const Key('NAV-05-list')),
              ),
            ],
          ),
          floatingActionButton: m.FloatingActionButton(
            key: const Key('NAV-05-fab'),
            tooltip: 'Add',
            onPressed: () => _pick('Add'),
            child: const Icon(m.Icons.add),
          ),
          floatingActionButtonLocation:
              m.FloatingActionButtonLocation.endDocked,
          bottomNavigationBar: m.BottomAppBar(
            key: const Key('NAV-05-bottom'),
            shape: const m.CircularNotchedRectangle(),
            child: Row(
              children: <Widget>[
                for (final (label, icon) in <(String, IconData)>[
                  ('Menu', m.Icons.menu),
                  ('Search', m.Icons.search),
                  ('Favorite', m.Icons.favorite_border),
                  ('Share', m.Icons.share),
                ])
                  m.IconButton(
                    tooltip: label,
                    icon: Icon(icon),
                    onPressed: () => _pick(label),
                  ),
              ],
            ),
          ),
        );
      case CatalogSet.cupertino:
        return c.CupertinoPageScaffold(
          navigationBar: c.CupertinoNavigationBar(
            leading: DemoCloseButton(set: set, id: _id),
            middle: const Text('Bottom bar'),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                readout,
                Expanded(
                  child: LongList(set: set, listKey: const Key('NAV-05-list')),
                ),
                // Cupertino has no bottom app bar: apps make one, as here, over a surface.
                c.CupertinoPopupSurface(
                  key: const Key('NAV-05-bottom'),
                  isSurfacePainted: true,
                  child: SizedBox(
                    height: 50,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: <Widget>[
                        for (final (label, icon) in <(String, IconData)>[
                          ('Compose', c.CupertinoIcons.square_pencil),
                          ('Search', c.CupertinoIcons.search),
                          ('Favorite', c.CupertinoIcons.heart),
                          ('Share', c.CupertinoIcons.share),
                        ])
                          c.CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => _pick(label),
                            child: Icon(icon, semanticLabel: label),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }
}

/// NAV-05-footer: a row of buttons that a Scaffold keeps at the foot of the page.
class Nav05Footer extends StatefulWidget {
  const Nav05Footer({super.key});

  @override
  State<Nav05Footer> createState() => _Nav05FooterState();
}

class _Nav05FooterState extends State<Nav05Footer> {
  String _last = 'nothing yet';

  @override
  Widget build(BuildContext context) {
    const set = CatalogSet.material;
    return m.Scaffold(
      appBar: m.AppBar(
        leading: const DemoCloseButton(set: set, id: 'NAV-05-footer'),
        title: const Text('Footer buttons'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Readout(
              'Tapped: $_last',
              key: const Key('NAV-05-footer-readout'),
            ),
          ),
          const Expanded(child: LongList(set: set)),
        ],
      ),
      persistentFooterButtons: <Widget>[
        m.TextButton(
          key: const Key('NAV-05-footer-cancel'),
          onPressed: () => setState(() => _last = 'Cancel'),
          child: const Text('Cancel'),
        ),
        m.FilledButton(
          key: const Key('NAV-05-footer-save'),
          onPressed: () => setState(() => _last = 'Save'),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

Widget nav05Footer(BuildContext context, CatalogSet set) => switch (set) {
  CatalogSet.material => const Nav05Footer(),
  CatalogSet.cupertino => const MaterialOnlyScreen(
    id: 'NAV-05-footer',
    title: 'Footer buttons',
  ),
};
