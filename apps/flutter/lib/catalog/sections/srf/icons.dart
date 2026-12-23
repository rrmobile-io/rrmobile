import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:material_symbols_icons/symbols.dart';

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'surfaces.dart' show Labeled;

// SRF-07 and SRF-08: badges and icons.

/// SRF-07: badges: a dot, a number and 99+, on an icon and on a tab.
class Srf07 extends StatefulWidget {
  const Srf07({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Srf07> createState() => _Srf07State();
}

class _Srf07State extends State<Srf07> {
  int _tab = 0;

  static const List<String> _tabs = <String>['Home', 'Bag', 'Inbox'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        Readout('Tab: ${_tabs[_tab]}'),
      ],
    );
  }

  List<Widget> _material() {
    return <Widget>[
      const Caption('Badge: a dot, a number, 99+ and a label, on icons'),
      SampleRow(
        spacing: 28,
        children: <Widget>[
          const m.Badge(
            key: Key('SRF-07-dot'),
            child: Icon(m.Icons.notifications_none),
          ),
          m.Badge.count(
            key: const Key('SRF-07-number'),
            count: 3,
            child: Icon(m.Icons.shopping_bag_outlined),
          ),
          m.Badge.count(
            key: const Key('SRF-07-overflow'),
            count: 120,
            maxCount: 99,
            child: Icon(m.Icons.mail_outline),
          ),
          const m.Badge(
            key: Key('SRF-07-label'),
            label: Text('New'),
            child: Icon(m.Icons.local_offer_outlined),
          ),
        ],
      ),
      const Caption('On a tab'),
      m.DefaultTabController(
        length: _tabs.length,
        initialIndex: _tab,
        child: m.TabBar(
          key: const Key('SRF-07-tabs'),
          onTap: (index) => setState(() => _tab = index),
          tabs: <Widget>[
            const m.Tab(
              icon: m.Badge(child: Icon(m.Icons.home_outlined)),
              text: 'Home',
            ),
            m.Tab(
              icon: m.Badge.count(
                count: 4,
                child: Icon(m.Icons.shopping_bag_outlined),
              ),
              text: 'Bag',
            ),
            m.Tab(
              icon: m.Badge.count(
                count: 250,
                maxCount: 99,
                child: Icon(m.Icons.inbox_outlined),
              ),
              text: 'Inbox',
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _cupertino() {
    return <Widget>[
      const Caption(
        'A badge made by the app with a Stack: a dot, a number, 99+',
      ),
      const SampleRow(
        spacing: 28,
        children: <Widget>[
          _AppBadge(key: Key('SRF-07-dot'), child: Icon(c.CupertinoIcons.bell)),
          _AppBadge(
            key: Key('SRF-07-number'),
            label: '3',
            child: Icon(c.CupertinoIcons.bag),
          ),
          _AppBadge(
            key: Key('SRF-07-overflow'),
            label: '99+',
            child: Icon(c.CupertinoIcons.mail),
          ),
        ],
      ),
      const Caption('On a tab'),
      c.CupertinoTabBar(
        key: const Key('SRF-07-tabs'),
        currentIndex: _tab,
        onTap: (index) => setState(() => _tab = index),
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: _AppBadge(child: Icon(c.CupertinoIcons.house)),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: _AppBadge(label: '4', child: Icon(c.CupertinoIcons.bag)),
            label: 'Bag',
          ),
          BottomNavigationBarItem(
            icon: _AppBadge(label: '99+', child: Icon(c.CupertinoIcons.tray)),
            label: 'Inbox',
          ),
        ],
      ),
    ];
  }
}

/// A red dot or pill over the top end corner of its child.
class _AppBadge extends StatelessWidget {
  const _AppBadge({super.key, this.label, required this.child});

  /// The text in the pill, or null for a dot.
  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFFF3B30);
    final badge = label == null
        ? const SizedBox(
            width: 8,
            height: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(color: red, shape: BoxShape.circle),
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: red,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              child: Text(
                label!,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        child,
        PositionedDirectional(
          top: label == null ? -2 : -6,
          end: label == null ? -2 : -10,
          child: badge,
        ),
      ],
    );
  }
}

/// SRF-08: icons from several icon fonts, at sizes and in colors, and the ways an icon can be
/// changed.
class Srf08 extends StatelessWidget {
  const Srf08({super.key, required this.set});

  final CatalogSet set;

  static const List<IconData> _materialIcons = <IconData>[
    m.Icons.home,
    m.Icons.search,
    m.Icons.favorite,
    m.Icons.shopping_bag,
    m.Icons.person,
    m.Icons.settings,
    m.Icons.notifications,
    m.Icons.star,
    m.Icons.delete,
    m.Icons.share,
    m.Icons.camera_alt,
    m.Icons.lock,
  ];

  static const List<IconData> _cupertinoIcons = <IconData>[
    c.CupertinoIcons.house,
    c.CupertinoIcons.search,
    c.CupertinoIcons.heart_fill,
    c.CupertinoIcons.bag,
    c.CupertinoIcons.person,
    c.CupertinoIcons.settings,
    c.CupertinoIcons.bell,
    c.CupertinoIcons.star_fill,
    c.CupertinoIcons.delete,
    c.CupertinoIcons.share,
    c.CupertinoIcons.camera,
    c.CupertinoIcons.lock,
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final material = set == CatalogSet.material;
    final icons = material ? _materialIcons : _cupertinoIcons;
    final sample = icons[3];
    final forward = material ? m.Icons.arrow_forward : c.CupertinoIcons.forward;
    final fontName = material ? 'Icons' : 'CupertinoIcons';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Caption('Twelve icons of $fontName'),
        Wrap(
          key: const Key('SRF-08-twelve'),
          spacing: 14,
          runSpacing: 10,
          children: <Widget>[for (final icon in icons) Icon(icon)],
        ),
        SampleRow(
          spacing: 24,
          children: <Widget>[
            Labeled(
              'Sizes 16, 24, 40',
              child: Row(
                key: const Key('SRF-08-sizes'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Icon(sample, size: 16),
                  const SizedBox(width: 8),
                  Icon(sample, size: 24),
                  const SizedBox(width: 8),
                  Icon(sample, size: 40),
                ],
              ),
            ),
            Labeled(
              'Three colors',
              child: Row(
                key: const Key('SRF-08-colors'),
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(sample, color: palette.onSurface),
                  const SizedBox(width: 8),
                  Icon(sample, color: palette.accent),
                  const SizedBox(width: 8),
                  Icon(sample, color: const Color(0xFF2E7D32)),
                ],
              ),
            ),
            Labeled(
              'IconTheme: accent, 32',
              child: IconTheme(
                key: const Key('SRF-08-theme'),
                data: IconThemeData(color: palette.accent, size: 32),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(icons[0]),
                    Icon(icons[1]),
                    Icon(icons[2]),
                  ],
                ),
              ),
            ),
          ],
        ),
        SampleRow(
          spacing: 24,
          children: <Widget>[
            Labeled(
              'font_awesome_flutter',
              child: Row(
                key: const Key('SRF-08-font-awesome'),
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const FaIcon(FontAwesomeIcons.heart),
                  const SizedBox(width: 12),
                  const FaIcon(FontAwesomeIcons.mugHot),
                  const SizedBox(width: 12),
                  FaIcon(FontAwesomeIcons.github, color: palette.accent),
                ],
              ),
            ),
            Labeled(
              'ImageIcon from a picture',
              child: ImageIcon(
                const AssetImage('assets/catalog/gfx/catalog_bag.png'),
                key: const Key('SRF-08-image'),
                size: 32,
                color: palette.accent,
              ),
            ),
            Labeled(
              'Icon with shadows',
              child: Icon(
                icons[7],
                key: const Key('SRF-08-shadows'),
                size: 32,
                color: palette.accent,
                shadows: const <Shadow>[
                  Shadow(
                    color: Color(0x66000000),
                    offset: Offset(2, 2),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
          ],
        ),
        Labeled(
          'Mirrors in right to left: as the screen reads, then forced left to right and right to left',
          child: Row(
            key: const Key('SRF-08-mirror'),
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(forward),
              const SizedBox(width: 16),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Icon(forward),
              ),
              const SizedBox(width: 16),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Icon(forward),
              ),
            ],
          ),
        ),
        if (material) ..._symbols(palette),
      ],
    );
  }

  /// Material Symbols, a variable icon font: fill, weight, grade and optical size.
  List<Widget> _symbols(Palette palette) {
    Widget symbol(
      String name, {
      double? fill,
      double? weight,
      double? grade,
      double? opticalSize,
    }) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Symbols.favorite,
            key: Key('SRF-08-symbols-$name'),
            size: 32,
            fill: fill,
            weight: weight,
            grade: grade,
            opticalSize: opticalSize,
          ),
          Caption(name),
        ],
      );
    }

    return <Widget>[
      const Caption('Material Symbols: fill, weight, grade and optical size'),
      SampleRow(
        key: const Key('SRF-08-symbols'),
        spacing: 14,
        children: <Widget>[
          symbol('fill 0', fill: 0),
          symbol('fill 1', fill: 1),
          symbol('weight 100', weight: 100),
          symbol('weight 700', weight: 700),
          symbol('grade -25', grade: -25),
          symbol('grade 200', grade: 200),
          symbol('size 20', opticalSize: 20),
          symbol('size 48', opticalSize: 48),
        ],
      ),
    ];
  }
}
