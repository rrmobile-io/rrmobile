import 'package:flutter/widgets.dart';

import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../listing/product_grid.dart';
import '../shop_routes.dart';
import 'hero_carousel.dart';
import 'promo_banner.dart';

/// Where the home screen's photos fly from when they open the details screen.
const String _gridFrom = 'home-grid';
const String _shelfFrom = 'home-shelf';

/// The width of a card on the "New in" shelf, as in the other apps.
const double _shelfCardWidth = 150;

/// The products of the "New in" shelf.
final List<Product> _newIn = products.where((item) => item.isNew).toList();

/// SHP-04: the shop's home, the first screen of the home tab.
///
/// For a recorder: a carousel of pages, a row of chips that filters the grid below, a shelf
/// that scrolls sideways inside a page that scrolls down, a badge that counts, and many network
/// photos. The page is one [CustomScrollView]: everything above the grid is in boxes, and the
/// grid is a [SliverGrid]. The widgets are the same in both sets but for the chips, the
/// buttons and the frame, which take the set's own.
class ShopHomeScreen extends StatefulWidget {
  const ShopHomeScreen({super.key});

  @override
  State<ShopHomeScreen> createState() => _ShopHomeScreenState();
}

class _ShopHomeScreenState extends State<ShopHomeScreen> {
  /// The category whose chip is on; null for "All".
  String? _selected;

  void _select(String? categoryId) => setState(() => _selected = categoryId);

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    return ShopPage(
      key: const Key('SHP-04'),
      keyPrefix: 'SHP-04',
      titleWidget: const ShopWordmark(),
      leading: const LeaveShopButton(key: Key('SHP-04-leave')),
      actions: <Widget>[
        ShopBarButton(
          key: const Key('SHP-04-search'),
          icon: ShopIcons.search.of(set),
          label: 'Search',
          onPressed: () => openSearch(context, expand: true),
        ),
        const BagBarButton(key: Key('SHP-04-bag')),
        const ShopSettingsButton(),
      ],
      body: LayoutBuilder(
        builder: (context, constraints) => _body(context, constraints.maxWidth),
      ),
    );
  }

  Widget _body(BuildContext context, double width) {
    final shop = ShopScope.of(context);
    final palette = Palette.of(context);
    final selected = _selected;
    final grid = featured
        .where((item) => selected == null || item.categoryId == selected)
        .toList();
    const padded = EdgeInsets.symmetric(horizontal: 16);
    return CustomScrollView(
      key: const Key('SHP-04-scroll'),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              shop.signedIn ? 'Hello, ${customer.firstName}.' : 'Hello, guest.',
              key: const Key('SHP-04-greeting'),
              style: AppType.displaySmall.copyWith(
                fontSize: 28,
                height: 1.25,
                color: palette.onSurface,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: HeroCarousel(
            onOpen: (categoryId) => openListing(context, categoryId),
          ),
        ),
        SliverToBoxAdapter(
          child: _CategoryChips(selected: selected, onSelect: _select),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: padded,
            child: SectionHeader(
              title: 'New in',
              keyPrefix: 'SHP-04-new',
              onSeeAll: () => openListing(context),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: productCardExtent(context, _shelfCardWidth),
            child: ListView.separated(
              key: const Key('SHP-04-new-in'),
              scrollDirection: Axis.horizontal,
              padding: padded,
              itemCount: _newIn.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: _shelfCardWidth,
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: ProductCard(
                    product: _newIn[index],
                    from: _shelfFrom,
                    keyPrefix: 'SHP-04-new',
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: PromoBanner(onTap: () => openListing(context, 'shirts')),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: padded,
            child: SectionHeader(
              title: category(selected)?.name ?? 'For you',
              keyPrefix: 'SHP-04-grid-header',
              onSeeAll: () => openListing(context, selected),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          sliver: SliverGrid(
            key: const Key('SHP-04-grid'),
            gridDelegate: productGridDelegate(context, width - 32, columns: 2),
            delegate: SliverChildBuilderDelegate(
              (context, index) => Align(
                alignment: AlignmentDirectional.topStart,
                child: ProductCard(
                  key: ValueKey<int>(grid[index].number),
                  product: grid[index],
                  from: _gridFrom,
                  keyPrefix: 'SHP-04-grid',
                ),
              ),
              childCount: grid.length,
              findChildIndexCallback: (key) {
                final number = (key as ValueKey<int>).value;
                final index = grid.indexWhere((item) => item.number == number);
                return index < 0 ? null : index;
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The category chips: "All", then one per category with its small photo. They narrow the
/// grid below; tapping the chip that is on goes back to "All", as in the other apps.
class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('SHP-04-categories'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: <Widget>[
          ShopChip(
            key: const Key('SHP-04-category-all'),
            label: 'All',
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final item in categories) ...<Widget>[
            const SizedBox(width: 8),
            ShopChip(
              key: Key('SHP-04-category-${item.id}'),
              label: item.name,
              selected: selected == item.id,
              onTap: () => onSelect(selected == item.id ? null : item.id),
              leading: ShopAvatar(slot: item.imageSlot, size: 22),
            ),
          ],
        ],
      ),
    );
  }
}
