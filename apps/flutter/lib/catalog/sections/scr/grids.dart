import 'package:flutter/widgets.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../row.dart';
import 'kit.dart';

// SCR-04 and SCR-05: grids. Every grid here is made of base widgets, or of the staggered grid
// package, which is made of base widgets too, so both catalogs show the same grids.

/// SCR-04: a grid with a fixed count, one with a largest extent, a horizontal grid and a
/// sliver grid.
class Scr04Grids extends StatelessWidget {
  const Scr04Grids({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption(
          'GridView.count: 3 columns, childAspectRatio 1.5, spacing 8',
        ),
        ScrFrame(
          height: 180,
          child: GridView.count(
            key: const Key('SCR-04-count'),
            crossAxisCount: 3,
            childAspectRatio: 1.5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: const EdgeInsets.all(8),
            children: <Widget>[
              for (var i = 1; i <= 30; i++)
                ScrBlock(
                  key: Key('SCR-04-count-$i'),
                  label: 'Cell $i',
                  tone: i,
                ),
            ],
          ),
        ),
        const Caption('GridView.extent: cells at most 90 wide'),
        ScrFrame(
          height: 180,
          child: GridView.extent(
            key: const Key('SCR-04-extent'),
            maxCrossAxisExtent: 90,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            padding: const EdgeInsets.all(8),
            children: <Widget>[
              for (var i = 1; i <= 40; i++)
                ScrBlock(
                  key: Key('SCR-04-extent-$i'),
                  label: '$i',
                  tone: i + 1,
                ),
            ],
          ),
        ),
        const Caption('GridView.builder, horizontal: 2 rows of 200 cells'),
        ScrFrame(
          height: 150,
          child: GridView.builder(
            key: const Key('SCR-04-horizontal'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.8,
            ),
            itemCount: 200,
            itemBuilder: (context, index) => ScrBlock(
              key: Key('SCR-04-horizontal-${index + 1}'),
              label: 'Cell ${index + 1}',
              tone: index,
            ),
          ),
        ),
        const Caption('SliverGrid in a CustomScrollView, under a header'),
        ScrFrame(
          height: 180,
          child: CustomScrollView(
            key: const Key('SCR-04-sliver'),
            slivers: <Widget>[
              const SliverToBoxAdapter(child: ScrHeader(label: 'SliverGrid')),
              SliverPadding(
                padding: const EdgeInsets.all(8),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 120,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 56,
                  ),
                  itemCount: 60,
                  itemBuilder: (context, index) => ScrBlock(
                    key: Key('SCR-04-sliver-${index + 1}'),
                    label: 'Cell ${index + 1}',
                    tone: index + 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The heights of the staggered tiles: each tile keeps its own, so the columns do not line up.
const List<double> _heights = <double>[90, 140, 70, 120, 100, 160, 80, 130];

/// SCR-05: tiles of different heights in two and three columns, and a fixed staggered layout.
class Scr05Staggered extends StatelessWidget {
  const Scr05Staggered({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('MasonryGridView.count: 2 columns'),
        ScrFrame(
          height: 240,
          child: MasonryGridView.count(
            key: const Key('SCR-05-masonry-2'),
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: const EdgeInsets.all(8),
            itemCount: 40,
            itemBuilder: (context, index) => ScrBlock(
              key: Key('SCR-05-masonry-2-${index + 1}'),
              label: 'Tile ${index + 1}',
              tone: index,
              height: _heights[index % _heights.length],
            ),
          ),
        ),
        const Caption('MasonryGridView.count: 3 columns'),
        ScrFrame(
          height: 240,
          child: MasonryGridView.count(
            key: const Key('SCR-05-masonry-3'),
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            padding: const EdgeInsets.all(8),
            itemCount: 60,
            itemBuilder: (context, index) => ScrBlock(
              key: Key('SCR-05-masonry-3-${index + 1}'),
              label: '${index + 1}',
              tone: index + 2,
              height: _heights[(index * 3) % _heights.length] * 0.7,
            ),
          ),
        ),
        const Caption('StaggeredGrid.count: tiles that span cells, not lazy'),
        StaggeredGrid.count(
          key: const Key('SCR-05-staggered'),
          crossAxisCount: 4,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: const <Widget>[
            StaggeredGridTile.count(
              crossAxisCellCount: 2,
              mainAxisCellCount: 2,
              child: ScrBlock(
                key: Key('SCR-05-staggered-1'),
                label: '2 by 2',
                tone: 2,
              ),
            ),
            StaggeredGridTile.count(
              crossAxisCellCount: 2,
              mainAxisCellCount: 1,
              child: ScrBlock(
                key: Key('SCR-05-staggered-2'),
                label: '2 by 1',
                tone: 1,
              ),
            ),
            StaggeredGridTile.count(
              crossAxisCellCount: 1,
              mainAxisCellCount: 1,
              child: ScrBlock(
                key: Key('SCR-05-staggered-3'),
                label: '1',
                tone: 3,
              ),
            ),
            StaggeredGridTile.count(
              crossAxisCellCount: 1,
              mainAxisCellCount: 1,
              child: ScrBlock(
                key: Key('SCR-05-staggered-4'),
                label: '1',
                tone: 4,
              ),
            ),
            StaggeredGridTile.count(
              crossAxisCellCount: 4,
              mainAxisCellCount: 1,
              child: ScrBlock(
                key: Key('SCR-05-staggered-5'),
                label: '4 by 1',
                tone: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
