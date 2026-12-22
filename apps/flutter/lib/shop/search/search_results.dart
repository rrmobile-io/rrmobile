import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/search_filters.dart';
import '../data/shop_data.dart';
import '../listing/product_grid.dart';

/// Where the search's photos fly from when they open the details screen.
const String _from = 'search';

/// One chip of what narrows the search, and how to take it away.
@immutable
class _ActiveChip {
  const _ActiveChip(this.id, this.title, this.remove);

  final String id;
  final String title;
  final VoidCallback remove;
}

/// The search's results: a line that says what is shown, a chip for each thing that narrows
/// it (tapping one takes it away, without the sheet), and the products in a grid, or the
/// empty state. Keyed `SHP-06-results`, the line `SHP-06-result-count`, a chip
/// `SHP-06-chip-<id>` and the empty state `SHP-06-empty`, as in the other apps.
class SearchResults extends StatelessWidget {
  const SearchResults({
    super.key,
    required this.query,
    required this.filters,
    required this.results,
    required this.onFilters,
    required this.onClearQuery,
    required this.onClearAll,
  });

  final String query;
  final SearchFilters filters;
  final List<Product> results;
  final ValueChanged<SearchFilters> onFilters;
  final VoidCallback onClearQuery;
  final VoidCallback onClearAll;

  String get _title {
    final found = results.length == 1
        ? '1 result'
        : '${results.length} results';
    if (query.isEmpty) {
      return activeCount(filters) == 0 ? 'Everything in the shop' : found;
    }
    return '$found for “$query”';
  }

  List<_ActiveChip> get _chips {
    return <_ActiveChip>[
      if (query.isNotEmpty) _ActiveChip('query', '“$query”', onClearQuery),
      if (priceIsSet(filters))
        _ActiveChip(
          'price',
          priceLabel(filters),
          () => onFilters(
            filters.copyWith(minPrice: priceFloor, maxPrice: priceCeiling),
          ),
        ),
      for (final size in allSizes.where(filters.sizes.contains))
        _ActiveChip(
          'size-$size',
          'Size $size',
          () => onFilters(
            filters.copyWith(
              sizes: filters.sizes.where((item) => item != size).toList(),
            ),
          ),
        ),
      for (final group in colorGroups.where(filters.colors.contains))
        _ActiveChip(
          'color-${group.name}',
          group.label,
          () => onFilters(
            filters.copyWith(
              colors: filters.colors.where((item) => item != group).toList(),
            ),
          ),
        ),
      if (filters.onSaleOnly)
        _ActiveChip(
          'sale',
          'On sale',
          () => onFilters(filters.copyWith(onSaleOnly: false)),
        ),
      if (filters.newOnly)
        _ActiveChip(
          'new',
          'New in',
          () => onFilters(filters.copyWith(newOnly: false)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final chips = _chips;
    return LayoutBuilder(
      builder: (context, constraints) => CustomScrollView(
        key: const Key('SHP-06-results'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            sliver: SliverToBoxAdapter(
              child: Text(
                _title,
                key: const Key('SHP-06-result-count'),
                style: AppType.titleLarge.copyWith(color: palette.onSurface),
              ),
            ),
          ),
          if (chips.isNotEmpty)
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                key: const Key('SHP-06-chips'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: <Widget>[
                    for (final chip in chips) ...<Widget>[
                      if (chip != chips.first) const SizedBox(width: 8),
                      _RemoveChip(chip: chip),
                    ],
                  ],
                ),
              ),
            ),
          if (results.isEmpty)
            SliverToBoxAdapter(child: _empty(context))
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              sliver: SliverGrid(
                key: const Key('SHP-06-grid'),
                gridDelegate: productGridDelegate(
                  context,
                  constraints.maxWidth - 32,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Align(
                    alignment: AlignmentDirectional.topStart,
                    child: ProductCard(
                      product: results[index],
                      from: _from,
                      keyPrefix: 'SHP-06',
                    ),
                  ),
                  childCount: results.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context) {
    const label = 'Clear search and filters';
    final action = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => ShopOutlinedButton(
        key: const Key('SHP-06-clear-all'),
        label: label,
        expand: false,
        onPressed: onClearAll,
      ),
      CatalogSet.cupertino => ShopTonalButton(
        key: const Key('SHP-06-clear-all'),
        label: label,
        onPressed: onClearAll,
      ),
    };
    return ShopEmptyState(
      key: const Key('SHP-06-empty'),
      icon: ShopIcons.search,
      title: 'Nothing matches',
      text: 'Try fewer words or fewer filters.',
      action: action,
    );
  }
}

/// A chip that takes its filter away: an [m.InputChip] under Material, as the Android app
/// has; under Cupertino, which has no chip, a pill made of base widgets, as the iOS app has.
class _RemoveChip extends StatelessWidget {
  const _RemoveChip({required this.chip});

  final _ActiveChip chip;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final key = Key('SHP-06-chip-${chip.id}');
    final text = Text(
      chip.title,
      style: AppType.labelLarge.copyWith(color: palette.onSecondaryContainer),
    );
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.InputChip(
          key: key,
          selected: true,
          showCheckmark: false,
          label: text,
          tooltip: 'Remove ${chip.title}',
          selectedColor: palette.secondaryContainer,
          side: BorderSide.none,
          onPressed: chip.remove,
          onDeleted: chip.remove,
          deleteIcon: ShopIcon(
            ShopIcons.close,
            size: 16,
            color: palette.onSecondaryContainer,
          ),
        );
      case CatalogSet.cupertino:
        return Semantics(
          key: key,
          button: true,
          label: 'Remove ${chip.title}',
          excludeSemantics: true,
          child: ShopTappable(
            onTap: chip.remove,
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: palette.secondaryContainer,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  text,
                  const SizedBox(width: 6),
                  ShopIcon(
                    ShopIcons.close,
                    size: 12,
                    color: palette.onSecondaryContainer,
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
