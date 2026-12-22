import 'package:flutter/widgets.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'bag_parts.dart';
import 'bag_row.dart';

/// SHP-08: the bag, the first screen of the bag tab. For a recorder: a list whose rows slide
/// open both ways, rows that leave and come back with Undo, numbers that change, a bar that
/// fills, a field whose text is not private (the promo code, in `RRUnmask`), the totals, a bar
/// with the total and Check out, and a state with nothing in it.
///
/// The same in both sets, apart from the widgets each set picks: the Material screen follows
/// the Android app and the Cupertino screen the iOS app, whose rows are
/// `CupertinoListTile`s.
class BagScreen extends StatelessWidget {
  const BagScreen({super.key});

  /// Takes a row out of the bag, into the wishlist when it is saved, and offers Undo.
  static void _takeOut(
    BuildContext context,
    BagLine line, {
    required bool saved,
  }) {
    final shop = ShopScope.read(context);
    final removed = shop.removeFromBag(line.id);
    if (removed == null) {
      return;
    }
    final wasFavorite = shop.isFavorite(line.productNumber);
    if (saved && !wasFavorite) {
      shop.toggleFavorite(line.productNumber);
    }
    final name = line.product.name;
    showShopToast(
      context,
      saved ? 'Saved $name for later.' : 'Removed $name.',
      actionLabel: 'Undo',
      onAction: () {
        shop.restoreToBag(removed.index, removed.line);
        if (saved && !wasFavorite) {
          shop.toggleFavorite(line.productNumber);
        }
      },
      duration: const Duration(seconds: 6),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final shop = ShopScope.of(context);
    final totals = shop.totals();
    final empty = shop.bag.isEmpty;
    return ShopPage(
      key: const Key('SHP-08'),
      keyPrefix: 'SHP-08',
      title: 'Bag',
      actions: const <Widget>[ShopSettingsButton()],
      bottomBar: empty
          ? null
          : ShopBottomBar(
              key: const Key('SHP-08-bar'),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FittedBox(
                      // The Material bar has a fixed height, so a large text size shrinks
                      // the total to fit.
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Total',
                            style: AppType.labelMedium.copyWith(
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            formatPrice(totals.total),
                            key: const Key('SHP-08-bar-total'),
                            maxLines: 1,
                            style: AppType.titleLarge.copyWith(
                              color: palette.onSurface,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: ShopPrimaryButton(
                      key: const Key('SHP-08-checkout'),
                      label: 'Check out',
                      expand: false,
                      onPressed: () => openCheckout(context),
                    ),
                  ),
                ],
              ),
            ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: empty
            ? Center(
                key: const Key('SHP-08-empty'),
                child: SingleChildScrollView(
                  child: ShopEmptyState(
                    icon: ShopIcons.bag,
                    title: 'Your bag is empty',
                    text: 'Things you add to your bag show up here.',
                    action: ShopPrimaryButton(
                      key: const Key('SHP-08-start-shopping'),
                      label: 'Start shopping',
                      expand: false,
                      onPressed: () => showShopTab(context, ShopTab.home),
                    ),
                  ),
                ),
              )
            : SlidableAutoCloseBehavior(
                child: ListView(
                  key: const Key('SHP-08-list'),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(top: 8, bottom: 24),
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: Text(
                        shop.bagCount == 1
                            ? '1 item'
                            : '${shop.bagCount} items',
                        key: const Key('SHP-08-count'),
                        style: AppType.bodyMedium.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                    for (final line in shop.bag)
                      SwipeableBagRow(
                        key: ValueKey<int>(line.id),
                        line: line,
                        onSave: () => _takeOut(context, line, saved: true),
                        onRemove: () => _takeOut(context, line, saved: false),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          FreeDeliveryHint(
                            amount: totals.subtotal - totals.discount,
                          ),
                          const PromoCodeField(),
                          const SizedBox(height: 8),
                          TotalsTable(
                            keyPrefix: 'SHP-08-totals',
                            totals: totals,
                            discountLabel: shop.promoCode?.code,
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
