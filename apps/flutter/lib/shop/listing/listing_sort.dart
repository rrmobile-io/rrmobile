import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_data.dart';

/// The orders the listing can show its products in, with the ids the other apps key them by.
enum ListingSort {
  recommended('recommended', 'Recommended'),
  newest('newest', 'Newest'),
  priceLow('pricelow', 'Price: low to high'),
  priceHigh('pricehigh', 'Price: high to low'),
  rating('rating', 'Top rated');

  const ListingSort(this.id, this.label);

  final String id;
  final String label;

  /// [items] in this order. The sorts are stable, so equal products keep the list's order.
  List<Product> apply(List<Product> items) {
    final sorted = <Product>[...items];
    int byIndex(Product a, Product b) =>
        items.indexOf(a).compareTo(items.indexOf(b));
    switch (this) {
      case ListingSort.recommended:
        return sorted;
      case ListingSort.newest:
        return <Product>[
          ...items.where((item) => item.isNew),
          ...items.where((item) => !item.isNew),
        ];
      case ListingSort.priceLow:
        sorted.sort((a, b) {
          final order = a.price.compareTo(b.price);
          return order != 0 ? order : byIndex(a, b);
        });
      case ListingSort.priceHigh:
        sorted.sort((a, b) {
          final order = b.price.compareTo(a.price);
          return order != 0 ? order : byIndex(a, b);
        });
      case ListingSort.rating:
        sorted.sort((a, b) {
          final order = b.rating.compareTo(a.rating);
          return order != 0 ? order : byIndex(a, b);
        });
    }
    return sorted;
  }
}

/// What the sort choice gave back: an order, or the reset of the filters and the order.
@immutable
class SortPick {
  const SortPick.sort(ListingSort this.sort) : reset = false;
  const SortPick.reset() : sort = null, reset = true;

  final ListingSort? sort;
  final bool reset;
}

/// Asks for an order. Under Material a modal bottom sheet with one radio row per order and a
/// reset under a rule, as the React Native app has on Android; under Cupertino a
/// [c.CupertinoActionSheet], with the reset in red and a Cancel. Null when it was closed
/// without a choice. Keyed `SHP-05-sort-menu`, its rows `SHP-05-sort-<id>` and the reset
/// `SHP-05-sort-reset`.
Future<SortPick?> showSortChoice(BuildContext context, ListingSort current) {
  switch (SettingsScope.setOf(context)) {
    case CatalogSet.material:
      return m.showModalBottomSheet<SortPick>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        builder: (context) => _MaterialSortSheet(current: current),
      );
    case CatalogSet.cupertino:
      return c.showCupertinoModalPopup<SortPick>(
        context: context,
        builder: (context) => _CupertinoSortSheet(current: current),
      );
  }
}

class _MaterialSortSheet extends StatelessWidget {
  const _MaterialSortSheet({required this.current});

  final ListingSort current;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SafeArea(
      key: const Key('SHP-05-sort-menu'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Semantics(
                header: true,
                child: Text(
                  'Sort by',
                  style: AppType.titleLarge.copyWith(color: palette.onSurface),
                ),
              ),
            ),
            for (final sort in ListingSort.values)
              m.ListTile(
                key: Key('SHP-05-sort-${sort.id}'),
                selected: sort == current,
                leading: Icon(
                  sort == current
                      ? m.Icons.radio_button_checked
                      : m.Icons.radio_button_unchecked,
                  color: sort == current ? palette.primary : palette.outline,
                ),
                title: Text(
                  sort.label,
                  style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                ),
                onTap: () => Navigator.of(context).pop(SortPick.sort(sort)),
              ),
            const m.Divider(),
            m.ListTile(
              key: const Key('SHP-05-sort-reset'),
              leading: Icon(m.Icons.close, color: palette.onSurfaceVariant),
              title: Text(
                'Reset filters and sort',
                style: AppType.bodyLarge.copyWith(color: palette.onSurface),
              ),
              onTap: () => Navigator.of(context).pop(const SortPick.reset()),
            ),
          ],
        ),
      ),
    );
  }
}

class _CupertinoSortSheet extends StatelessWidget {
  const _CupertinoSortSheet({required this.current});

  final ListingSort current;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return c.CupertinoActionSheet(
      key: const Key('SHP-05-sort-menu'),
      title: const Text('Sort by'),
      actions: <Widget>[
        for (final sort in ListingSort.values)
          c.CupertinoActionSheetAction(
            key: Key('SHP-05-sort-${sort.id}'),
            isDefaultAction: sort == current,
            onPressed: () => Navigator.of(context).pop(SortPick.sort(sort)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // The order in force has a tick, as the iOS app's menu has.
                if (sort == current) ...<Widget>[
                  Icon(
                    ShopIcons.check.cupertino,
                    size: 18,
                    color: palette.primary,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(child: Text(sort.label)),
              ],
            ),
          ),
        c.CupertinoActionSheetAction(
          key: const Key('SHP-05-sort-reset'),
          isDestructiveAction: true,
          onPressed: () => Navigator.of(context).pop(const SortPick.reset()),
          child: const Text('Reset filters and sort'),
        ),
      ],
      cancelButton: c.CupertinoActionSheetAction(
        key: const Key('SHP-05-sort-cancel'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
    );
  }
}
