import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../components/components.dart';
import '../data/shop_data.dart';
import 'listing_parts.dart';
import 'listing_sort.dart';
import 'product_grid.dart';

/// Where the listing's photos fly from when they open the details screen.
const String _from = 'listing';

/// How many products show at first, and how many more each time the end is reached.
const int _pageSize = 8;

/// How long a pull to refresh takes, as in the other apps.
const Duration _refreshTime = Duration(milliseconds: 1200);

/// SHP-05: the products of one category, or of every product.
///
/// For a recorder: a grid that becomes a list, a sort choice in a sheet, chips that filter,
/// wishlist hearts, pull to refresh, and more products that load when the end is reached.
///
/// Under Material the chips and the toolbar sit over a [m.RefreshIndicator] around the
/// products, as the Android app has them; under Cupertino they scroll with the products, under
/// a [c.CupertinoSliverRefreshControl], as the iOS app has them. Both are one
/// [CustomScrollView] with a [SliverGrid] or a [SliverList].
class ProductListingScreen extends StatefulWidget {
  const ProductListingScreen({super.key, this.categoryId});

  /// The category shown, or null for every product.
  final String? categoryId;

  @override
  State<ProductListingScreen> createState() => _ProductListingScreenState();
}

class _ProductListingScreenState extends State<ProductListingScreen> {
  Set<ListingFilter> _filters = const <ListingFilter>{};
  ListingSort _sort = ListingSort.recommended;
  bool _grid = true;
  int _shown = _pageSize;

  Timer? _refreshTimer;
  Completer<void>? _refreshing;

  @override
  void dispose() {
    _refreshTimer?.cancel();
    final refreshing = _refreshing;
    if (refreshing != null && !refreshing.isCompleted) {
      refreshing.complete();
    }
    super.dispose();
  }

  /// Everything that matches the category and the chips, in the order chosen.
  List<Product> get _matches {
    final id = widget.categoryId;
    final filtered = products.where((item) {
      return (id == null || item.categoryId == id) &&
          (!_filters.contains(ListingFilter.sale) || item.onSale) &&
          (!_filters.contains(ListingFilter.isNew) || item.isNew) &&
          (!_filters.contains(ListingFilter.under100) || item.price < 10000);
    }).toList();
    return _sort.apply(filtered);
  }

  void _toggle(ListingFilter filter) {
    setState(() {
      _filters = _filters.contains(filter)
          ? (<ListingFilter>{..._filters}..remove(filter))
          : <ListingFilter>{..._filters, filter};
      _shown = _pageSize;
    });
  }

  void _clearFilters() {
    setState(() {
      _filters = const <ListingFilter>{};
      _shown = _pageSize;
    });
  }

  Future<void> _chooseSort() async {
    final pick = await showSortChoice(context, _sort);
    if (pick == null || !mounted) {
      return;
    }
    setState(() {
      if (pick.reset) {
        _filters = const <ListingFilter>{};
        _sort = ListingSort.recommended;
      } else {
        _sort = pick.sort!;
      }
      _shown = _pageSize;
    });
  }

  void _loadMore() {
    if (mounted) {
      setState(() => _shown += _pageSize);
    }
  }

  /// A fake reload: the filters and the order stay, and the list starts again at eight.
  Future<void> _refresh() {
    final done = Completer<void>();
    _refreshing = done;
    _refreshTimer?.cancel();
    _refreshTimer = Timer(_refreshTime, () {
      if (mounted) {
        setState(() => _shown = _pageSize);
      }
      if (!done.isCompleted) {
        done.complete();
      }
    });
    return done.future;
  }

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    final matches = _matches;
    final chips = ListingFilterChips(filters: _filters, onToggle: _toggle);
    final toolbar = ListingToolbar(
      count: matches.length,
      sort: _sort,
      onSort: _chooseSort,
      grid: _grid,
      onGrid: (grid) => setState(() => _grid = grid),
    );
    return ShopPage(
      key: const Key('SHP-05'),
      keyPrefix: 'SHP-05',
      title: category(widget.categoryId)?.name ?? 'All products',
      actions: const <Widget>[
        BagBarButton(key: Key('SHP-05-bag')),
        ShopSettingsButton(),
      ],
      body: LayoutBuilder(
        builder: (context, constraints) {
          final content = _products(context, matches, constraints.maxWidth);
          switch (set) {
            case CatalogSet.material:
              return Column(
                children: <Widget>[
                  chips,
                  toolbar,
                  Expanded(
                    child: m.RefreshIndicator(
                      key: const Key('SHP-05-refresh'),
                      onRefresh: _refresh,
                      color: Palette.of(context).accent,
                      backgroundColor: Palette.of(context).surfaceContainerHigh,
                      child: CustomScrollView(
                        key: const Key('SHP-05-scroll'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: content,
                      ),
                    ),
                  ),
                ],
              );
            case CatalogSet.cupertino:
              return CustomScrollView(
                key: const Key('SHP-05-scroll'),
                // Pulling past the top works on every platform, as it does on iOS.
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: <Widget>[
                  c.CupertinoSliverRefreshControl(
                    key: const Key('SHP-05-refresh'),
                    onRefresh: _refresh,
                  ),
                  SliverToBoxAdapter(child: chips),
                  SliverToBoxAdapter(child: toolbar),
                  ...content,
                ],
              );
          }
        },
      ),
    );
  }

  /// The products as slivers: the grid or the list, the spinner while more come, or the
  /// empty state.
  List<Widget> _products(
    BuildContext context,
    List<Product> matches,
    double width,
  ) {
    if (matches.isEmpty) {
      return <Widget>[SliverToBoxAdapter(child: _empty(context))];
    }
    final visible = matches.take(_shown).toList();
    final hasMore = visible.length < matches.length;
    return <Widget>[
      if (_grid)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverGrid(
            key: const Key('SHP-05-grid'),
            gridDelegate: productGridDelegate(context, width - 32),
            delegate: SliverChildBuilderDelegate(
              (context, index) => Align(
                alignment: AlignmentDirectional.topStart,
                child: ProductCard(
                  product: visible[index],
                  from: _from,
                  keyPrefix: 'SHP-05',
                ),
              ),
              childCount: visible.length,
            ),
          ),
        )
      else
        SliverList(
          key: const Key('SHP-05-list'),
          delegate: SliverChildBuilderDelegate((context, index) {
            final item = visible[index];
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                KeyedSubtree(
                  key: Key('SHP-05-row-${item.number}'),
                  child: ProductRow(
                    product: item,
                    from: _from,
                    keyPrefix: 'SHP-05',
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: ShopDivider(),
                ),
              ],
            );
          }, childCount: visible.length),
        ),
      if (hasMore)
        SliverToBoxAdapter(
          child: LoadingMore(
            key: ValueKey<String>('loading-$_shown'),
            onLoad: _loadMore,
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
    ];
  }

  Widget _empty(BuildContext context) {
    final action = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => ShopOutlinedButton(
        key: const Key('SHP-05-clear'),
        label: 'Clear filters',
        expand: false,
        onPressed: _clearFilters,
      ),
      CatalogSet.cupertino => ShopTonalButton(
        key: const Key('SHP-05-clear'),
        label: 'Clear filters',
        onPressed: _clearFilters,
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: ShopEmptyState(
        key: const Key('SHP-05-empty'),
        title: 'Nothing matches.',
        text: 'Try fewer filters.',
        action: action,
      ),
    );
  }
}
