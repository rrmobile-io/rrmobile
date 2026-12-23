import 'package:flutter/widgets.dart';

import '../../sdk/recording.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'details_parts.dart';
import 'product_photo_pager.dart';
import 'product_video.dart';

/// SHP-07: one product. The busiest screen of the shop for a recorder: a photo pager whose
/// photos zoom and turn, a video, colour and size pickers, a quantity stepper whose number
/// rolls, a part that opens and closes, reviews, related products in a row, a bar that stays
/// at the bottom, a message with Undo, a photo that grows from the list into the screen, and
/// the size guide in a web view on a screen of its own. It covers the tab bar.
///
/// The same in both sets, apart from the widgets each set picks: the Material screen follows
/// the Android app and the Cupertino screen the iOS app.
class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.number,
    this.from = 'link',
  });

  /// The product shown, 1 to 24.
  final int number;

  /// Where the photo that opened this screen was, such as `home-grid`, for its Hero tag:
  /// `productHeroTag(number, from)`. `link` when a link opened it.
  final String from;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  static const double _padding = 20;

  late final Product _product = product(widget.number);
  int _colorIndex = 0;

  // A product with one size has it chosen from the start.
  late String? _size = _product.sizes.length == 1 ? _product.sizes.first : null;
  int _quantity = 1;

  // While a photo is zoomed, a drag moves the photo, so the page does not scroll.
  bool _photoZoomed = false;

  void _addToBag() {
    final size = _size;
    if (size == null) {
      showShopToast(
        context,
        'Choose a size first.',
        duration: const Duration(milliseconds: 2500),
      );
      return;
    }
    final shop = ShopScope.read(context);
    final added = _quantity;
    final lineId = shop.addToBag(
      _product.number,
      _product.colors[_colorIndex].name,
      size,
      added,
    );
    Recording.instance.addCustomEvent('add-to-bag', <String, Object?>{
      'productNumber': _product.number,
      'quantity': added,
    });
    showShopToast(
      context,
      'Added $added × ${_product.name} ($size) to your bag.',
      actionLabel: 'Undo',
      onAction: () => shop.takeFromBag(lineId, added),
      duration: const Duration(seconds: 6),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final item = _product;
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: _padding),
      child: child,
    );
    return ShopPage(
      key: const Key('SHP-07'),
      keyPrefix: 'SHP-07',
      title: item.name,
      actions: <Widget>[
        FavoriteButton(
          key: const Key('SHP-07-favorite'),
          productNumber: item.number,
        ),
        const BagBarButton(key: Key('SHP-07-bag')),
        const ShopSettingsButton(),
      ],
      bottomBar: ShopBottomBar(
        key: const Key('SHP-07-bottom-bar'),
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
                      formatPrice(item.price * _quantity),
                      key: const Key('SHP-07-total'),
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
                key: const Key('SHP-07-add'),
                label: 'Add to bag',
                icon: ShopIcons.bag,
                expand: false,
                onPressed: _addToBag,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        physics: _photoZoomed ? const NeverScrollableScrollPhysics() : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ProductPhotoPager(
              product: item,
              heroTag: productHeroTag(item.number, widget.from),
              onZoomChanged: (zoomed) {
                if (zoomed != _photoZoomed) {
                  setState(() => _photoZoomed = zoomed);
                }
              },
            ),
            padded(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 20),
                  ProductTags(product: item),
                  const SizedBox(height: 8),
                  Text(
                    item.brand.toUpperCase(),
                    style: AppType.labelMedium.copyWith(
                      letterSpacing: 1.5,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    item.name,
                    style: AppType.displaySmall.copyWith(
                      fontSize: 28,
                      height: 1.25,
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: PriceText(product: item, large: true),
                        ),
                      ),
                      RatingText(rating: item.rating, count: item.reviewCount),
                    ],
                  ),
                  const DetailsDivider(),
                  ColorPicker(
                    product: item,
                    selected: _colorIndex,
                    onSelect: (index) => setState(() => _colorIndex = index),
                  ),
                  const SizedBox(height: 20),
                  SizePicker(
                    product: item,
                    selected: _size,
                    onSelect: (size) => setState(() => _size = size),
                    onOpenGuide: () => openSizeGuide(context),
                  ),
                  const SizedBox(height: 20),
                  QuantityRow(
                    quantity: _quantity,
                    onChanged: (quantity) =>
                        setState(() => _quantity = quantity),
                  ),
                  const DetailsDivider(),
                  Text(
                    'See it move',
                    style: AppType.titleMedium.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const ProductVideo(),
                  const DetailsDivider(),
                ],
              ),
            ),
            DescriptionBlock(product: item, padding: _padding),
            padded(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const DetailsDivider(),
                  ReviewsBlock(product: item),
                  const DetailsDivider(),
                ],
              ),
            ),
            RelatedProducts(product: item, padding: _padding),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
