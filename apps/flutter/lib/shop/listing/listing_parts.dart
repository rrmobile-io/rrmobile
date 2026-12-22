import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import 'listing_sort.dart';

/// The quick filters of the listing, as chips. Keyed `SHP-05-filter-<id>`.
enum ListingFilter {
  sale('sale', 'On sale'),
  isNew('new', 'New in'),
  under100('under100', 'Under \$100');

  const ListingFilter(this.id, this.label);

  final String id;
  final String label;
}

/// The row of filter chips over the products. It scrolls sideways on a narrow screen.
class ListingFilterChips extends StatelessWidget {
  const ListingFilterChips({
    super.key,
    required this.filters,
    required this.onToggle,
  });

  final Set<ListingFilter> filters;
  final ValueChanged<ListingFilter> onToggle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('SHP-05-filters'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: <Widget>[
          for (final filter in ListingFilter.values) ...<Widget>[
            if (filter != ListingFilter.values.first) const SizedBox(width: 8),
            ShopChip(
              key: Key('SHP-05-filter-${filter.id}'),
              label: filter.label,
              selected: filters.contains(filter),
              showsCheck: true,
              onTap: () => onToggle(filter),
            ),
          ],
        ],
      ),
    );
  }
}

/// The line under the chips: how many products match, the sort button with the order in
/// force, and the switch between grid and list (a [m.SegmentedButton], or a
/// [c.CupertinoSlidingSegmentedControl]).
class ListingToolbar extends StatelessWidget {
  const ListingToolbar({
    super.key,
    required this.count,
    required this.sort,
    required this.onSort,
    required this.grid,
    required this.onGrid,
  });

  final int count;
  final ListingSort sort;
  final VoidCallback onSort;
  final bool grid;
  final ValueChanged<bool> onGrid;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: <Widget>[
          Text(
            '$count items',
            key: const Key('SHP-05-count'),
            style: AppType.labelLarge.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ShopTappable(
                key: const Key('SHP-05-sort'),
                onTap: onSort,
                semanticLabel: 'Sort by, ${sort.label}',
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ShopIcon(
                        ShopIcons.sort,
                        size: 18,
                        color: palette.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          sort.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.labelLarge.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          switch (set) {
            CatalogSet.material => m.SegmentedButton<bool>(
              key: const Key('SHP-05-layout'),
              showSelectedIcon: false,
              style: const m.ButtonStyle(
                visualDensity: m.VisualDensity.compact,
                tapTargetSize: m.MaterialTapTargetSize.shrinkWrap,
              ),
              segments: <m.ButtonSegment<bool>>[
                m.ButtonSegment<bool>(
                  value: true,
                  tooltip: 'Grid',
                  icon: Icon(
                    ShopIcons.grid.material,
                    key: const Key('SHP-05-layout-grid'),
                    size: 18,
                  ),
                ),
                m.ButtonSegment<bool>(
                  value: false,
                  tooltip: 'List',
                  icon: Icon(
                    ShopIcons.list.material,
                    key: const Key('SHP-05-layout-list'),
                    size: 18,
                  ),
                ),
              ],
              selected: <bool>{grid},
              onSelectionChanged: (picked) => onGrid(picked.first),
            ),
            CatalogSet.cupertino => c.CupertinoSlidingSegmentedControl<bool>(
              key: const Key('SHP-05-layout'),
              groupValue: grid,
              onValueChanged: (value) {
                if (value != null) {
                  onGrid(value);
                }
              },
              children: <bool, Widget>{
                true: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    ShopIcons.grid.cupertino,
                    key: const Key('SHP-05-layout-grid'),
                    size: 18,
                    semanticLabel: 'Grid',
                    color: palette.onSurface,
                  ),
                ),
                false: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    ShopIcons.list.cupertino,
                    key: const Key('SHP-05-layout-list'),
                    size: 18,
                    semanticLabel: 'List',
                    color: palette.onSurface,
                  ),
                ),
              },
            ),
          },
        ],
      ),
    );
  }
}

/// The set's spinner at the end of the products while more are on the way. Once it is on
/// screen it waits as long as the other apps do and then asks for the next page with
/// [onLoad]. Give each page a new key, so each page waits again.
class LoadingMore extends StatefulWidget {
  const LoadingMore({super.key, required this.onLoad});

  /// How long the next page takes to come, as in the other apps.
  static const Duration delay = Duration(milliseconds: 900);

  final VoidCallback onLoad;

  @override
  State<LoadingMore> createState() => _LoadingMoreState();
}

class _LoadingMoreState extends State<LoadingMore> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(LoadingMore.delay, () => widget.onLoad());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('SHP-05-loading-more'),
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: ShopLoadingIndicator(
          size: 32,
          color: Palette.of(context).onSurfaceVariant,
        ),
      ),
    );
  }
}
