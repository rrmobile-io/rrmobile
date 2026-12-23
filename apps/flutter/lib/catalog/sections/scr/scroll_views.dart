import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-06 and SCR-07: scroll views that are not lazy, and a bar that collapses over a list.

/// SCR-06: a tall column and a wide row, each in a box of a fixed size, one of them reversed,
/// with padding inside the scroll view.
class Scr06ScrollViews extends StatelessWidget {
  const Scr06ScrollViews({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final lineStyle = AppType.bodyMedium.copyWith(color: palette.onSurface);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Horizontal, 20 blocks in a Row, padding 12'),
        ScrFrame(
          height: 72,
          child: SingleChildScrollView(
            key: const Key('SCR-06-horizontal'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: <Widget>[
                for (var i = 1; i <= 20; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ScrBlock(
                      key: Key('SCR-06-block-$i'),
                      label: '$i',
                      tone: i,
                      width: 64,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Caption('Vertical, 30 lines in a Column, padding 16'),
        ScrFrame(
          height: 160,
          child: SingleChildScrollView(
            key: const Key('SCR-06-vertical'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var i = 1; i <= 30; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Line $i of 30',
                      key: Key('SCR-06-line-$i'),
                      style: lineStyle,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Caption('Vertical with reverse: it starts at the bottom'),
        ScrFrame(
          height: 120,
          child: SingleChildScrollView(
            key: const Key('SCR-06-reverse'),
            reverse: true,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var i = 1; i <= 20; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('Reversed line $i', style: lineStyle),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The screen of SCR-07: a bar that collapses over a list, with tabs under it.
class Scr07NestedScroll extends StatelessWidget {
  const Scr07NestedScroll({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    return switch (set) {
      CatalogSet.material => const _MaterialNestedScroll(),
      CatalogSet.cupertino => const _CupertinoNestedScroll(),
    };
  }
}

const List<String> _tabs = <String>['Open', 'Past'];

class _MaterialNestedScroll extends StatelessWidget {
  const _MaterialNestedScroll();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return m.DefaultTabController(
      length: _tabs.length,
      child: m.Scaffold(
        body: NestedScrollView(
          key: const Key('SCR-07-nested'),
          headerSliverBuilder: (context, innerBoxIsScrolled) => <Widget>[
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: m.SliverAppBar(
                key: const Key('SCR-07-bar'),
                leading: const m.BackButton(key: Key('SCR-07-back')),
                title: const Text('Orders'),
                pinned: true,
                expandedHeight: 220,
                forceElevated: innerBoxIsScrolled,
                flexibleSpace: m.FlexibleSpaceBar(
                  background: ColoredBox(
                    color: palette.accentContainer,
                    child: Center(
                      child: Text(
                        'A banner that collapses',
                        style: AppType.titleMedium.copyWith(
                          color: palette.onAccentContainer,
                        ),
                      ),
                    ),
                  ),
                ),
                bottom: m.TabBar(
                  key: const Key('SCR-07-tabs'),
                  tabs: <Widget>[for (final tab in _tabs) m.Tab(text: tab)],
                ),
              ),
            ),
          ],
          body: m.TabBarView(
            children: <Widget>[
              for (final tab in _tabs)
                Builder(
                  builder: (context) => CustomScrollView(
                    key: PageStorageKey<String>('SCR-07-$tab'),
                    slivers: <Widget>[
                      SliverOverlapInjector(
                        handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                          context,
                        ),
                      ),
                      SliverList.builder(
                        itemCount: 40,
                        itemBuilder: (context, index) => ScrLine(
                          key: Key('SCR-07-$tab-${index + 1}'),
                          label: '$tab order ${index + 1}',
                          tone: index,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CupertinoNestedScroll extends StatefulWidget {
  const _CupertinoNestedScroll();

  @override
  State<_CupertinoNestedScroll> createState() => _CupertinoNestedScrollState();
}

class _CupertinoNestedScrollState extends State<_CupertinoNestedScroll> {
  String _tab = _tabs.first;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return c.CupertinoPageScaffold(
      child: CustomScrollView(
        key: const Key('SCR-07-nested'),
        slivers: <Widget>[
          c.CupertinoSliverNavigationBar(
            key: const Key('SCR-07-bar'),
            largeTitle: const Text('Orders'),
            leading: c.CupertinoNavigationBarBackButton(
              key: const Key('SCR-07-back'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          // The tabs stay under the bar once the large title has collapsed.
          PinnedHeaderSliver(
            child: ColoredBox(
              color: palette.background,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: c.CupertinoSlidingSegmentedControl<String>(
                  key: const Key('SCR-07-tabs'),
                  groupValue: _tab,
                  children: <String, Widget>{
                    for (final tab in _tabs)
                      tab: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(tab),
                      ),
                  },
                  onValueChanged: (tab) {
                    if (tab != null) {
                      setState(() => _tab = tab);
                    }
                  },
                ),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: 40,
            itemBuilder: (context, index) => ScrLine(
              key: Key('SCR-07-$_tab-${index + 1}'),
              label: '$_tab order ${index + 1}',
              tone: index,
            ),
          ),
        ],
      ),
    );
  }
}
