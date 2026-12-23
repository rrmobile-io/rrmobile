import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'product_photo.dart';
import 'shop_icons.dart';

/// The price, and the old price struck through when the product is on sale. A sale price is
/// in the accent. Made of base widgets. Used by the product card and row, the details screen
/// and the bag.
class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.product, this.large = false});

  final Product product;

  /// The details screen's size.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final old = product.oldPrice;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Flexible(
          child: Text(
            formatPrice(product.price),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.fade,
            style: (large ? AppType.titleLarge : AppType.titleMedium).copyWith(
              color: product.onSale ? palette.accent : palette.onSurface,
            ),
          ),
        ),
        if (old != null) ...<Widget>[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              formatPrice(old),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              semanticsLabel: 'Was ${formatPrice(old)}',
              style: AppType.bodySmall.copyWith(
                color: palette.onSurfaceVariant,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A star and the average rating, such as "4.6 (128)". Made of base widgets. Used by the
/// product card and row and the details screen.
class RatingText extends StatelessWidget {
  const RatingText({super.key, required this.rating, required this.count});

  final double rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      label: 'Rated ${rating.toStringAsFixed(1)} by $count people',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ShopIcon(ShopIcons.star, size: 14, color: palette.accent),
          const SizedBox(width: 3),
          Text(
            '${rating.toStringAsFixed(1)} ($count)',
            maxLines: 1,
            style: AppType.labelMedium.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Five stars, as many filled as [rating] rounds to. Made of base widgets. Used by the
/// details screen's reviews.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 16});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final filled = rating.round();
    return Semantics(
      label: '$filled of 5 stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var star = 1; star <= 5; star += 1)
            ShopIcon(
              star <= filled ? ShopIcons.star : ShopIcons.starEmpty,
              size: size,
              color: star <= filled ? palette.accent : palette.outline,
            ),
        ],
      ),
    );
  }
}

/// The wishlist heart: a toggle drawn as a button, filled in the accent when the product is
/// saved. It reads and changes the shop's state itself. Under Material an [m.IconButton] with
/// a selected icon; under Cupertino a [c.CupertinoButton]. The key goes on the button. Used
/// by the product card and row, the details screen's bar and the profile's wishlist.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.productNumber});

  final int productNumber;

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final palette = Palette.of(context);
    final saved = shop.isFavorite(productNumber);
    final label = saved ? 'Remove from wishlist' : 'Add to wishlist';
    void toggle() => shop.toggleFavorite(productNumber);
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.IconButton(
          tooltip: label,
          isSelected: saved,
          onPressed: toggle,
          color: palette.onSurface,
          selectedIcon: ShopIcon(ShopIcons.heartFilled, color: palette.accent),
          icon: const ShopIcon(ShopIcons.heart),
        );
      case CatalogSet.cupertino:
        return Semantics(
          label: label,
          selected: saved,
          button: true,
          excludeSemantics: true,
          child: c.CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            onPressed: toggle,
            child: ShopIcon(
              saved ? ShopIcons.heartFilled : ShopIcons.heart,
              color: saved ? palette.accent : palette.onSurface,
              size: 22,
            ),
          ),
        );
    }
  }
}

/// A small label in a box, such as "NEW" or "SALE": ink, or the accent. Made of base widgets.
/// Used by [ProductTags].
class ProductTag extends StatelessWidget {
  const ProductTag({super.key, required this.text, this.accent = false});

  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent ? palette.accent : palette.primary,
        borderRadius: BorderRadius.circular(AppRadius.extraSmall),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          text.toUpperCase(),
          style: AppType.labelSmall.copyWith(
            letterSpacing: 1,
            color: accent ? palette.onAccent : palette.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// The "New" and "Sale" tags of a product, side by side. Used by the product card and row and
/// the details screen.
class ProductTags extends StatelessWidget {
  const ProductTags({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (product.isNew) const ProductTag(text: 'New'),
        if (product.isNew && product.onSale) const SizedBox(width: 4),
        if (product.onSale) const ProductTag(text: 'Sale', accent: true),
      ],
    );
  }
}

/// Something that can be tapped: an [m.InkWell] with a ripple under Material, and a
/// [GestureDetector] that dims while pressed under Cupertino.
class ShopTappable extends StatefulWidget {
  const ShopTappable({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.semanticLabel,
  });

  final VoidCallback? onTap;
  final Widget child;
  final BorderRadius borderRadius;
  final String? semanticLabel;

  @override
  State<ShopTappable> createState() => _ShopTappableState();
}

class _ShopTappableState extends State<ShopTappable> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.InkWell(
        onTap: widget.onTap,
        borderRadius: widget.borderRadius,
        child: widget.child,
      ),
      CatalogSet.cupertino => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: _pressed ? 0.7 : 1,
          child: widget.child,
        ),
      ),
    };
    return Semantics(button: true, label: widget.semanticLabel, child: child);
  }
}

/// A product in a grid: photo with its tags and the wishlist heart, brand, rating, name and
/// price. Tapping it opens the details screen with [openDetails], and the photo grows into it.
/// [from] names where the card is, such as `home-grid` or `listing`.
///
/// Its parts are keyed from [keyPrefix]: `'$keyPrefix-product-7'` (the card) and
/// `'$keyPrefix-favorite-7'` (the heart), as in the other apps. Used by the home screen,
/// the listing's grid and the search results.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.from,
    required this.keyPrefix,
    this.onTap,
  });

  final Product product;
  final String from;
  final String keyPrefix;

  /// What a tap does; opens the details screen when null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final radius = BorderRadius.circular(AppRadius.medium);
    return Stack(
      children: <Widget>[
        ShopTappable(
          key: Key('$keyPrefix-product-${product.number}'),
          semanticLabel: product.name,
          borderRadius: radius,
          onTap:
              onTap ?? () => openDetails(context, product.number, from: from),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  AspectRatio(
                    aspectRatio: 0.8,
                    child: ShopImage(
                      url: product.photos.first,
                      borderRadius: radius,
                      heroTag: productHeroTag(product.number, from),
                    ),
                  ),
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: ProductTags(product: product),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        product.brand.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.labelSmall.copyWith(
                          letterSpacing: 1,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                    RatingText(
                      rating: product.rating,
                      count: product.reviewCount,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
                child: Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.bodyMedium.copyWith(color: palette.onSurface),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: PriceText(product: product),
              ),
            ],
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: FavoriteButton(
            key: Key('$keyPrefix-favorite-${product.number}'),
            productNumber: product.number,
          ),
        ),
      ],
    );
  }
}

/// A product in a list: a small photo, then brand, name, rating and price, and the wishlist
/// heart at the end. Tapping it opens the details screen. Keyed as [ProductCard]. Used by the
/// listing's list layout and the profile's wishlist.
class ProductRow extends StatelessWidget {
  const ProductRow({
    super.key,
    required this.product,
    required this.from,
    required this.keyPrefix,
    this.onTap,
  });

  final Product product;
  final String from;
  final String keyPrefix;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ShopTappable(
      key: Key('$keyPrefix-product-${product.number}'),
      semanticLabel: product.name,
      onTap: onTap ?? () => openDetails(context, product.number, from: from),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 88,
              height: 110,
              child: ShopImage(
                url: product.photos.first,
                padding: 8,
                borderRadius: BorderRadius.circular(AppRadius.small),
                heroTag: productHeroTag(product.number, from),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ProductTags(product: product),
                  if (product.isNew || product.onSale)
                    const SizedBox(height: 6),
                  Text(
                    product.brand.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.labelSmall.copyWith(
                      letterSpacing: 1,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.bodyLarge.copyWith(color: palette.onSurface),
                  ),
                  const SizedBox(height: 4),
                  RatingText(
                    rating: product.rating,
                    count: product.reviewCount,
                  ),
                  const SizedBox(height: 4),
                  PriceText(product: product),
                ],
              ),
            ),
            FavoriteButton(
              key: Key('$keyPrefix-favorite-${product.number}'),
              productNumber: product.number,
            ),
          ],
        ),
      ),
    );
  }
}

/// A chip that is on or off, such as a category, a size or a filter. Under Material an
/// [m.FilterChip]; under Cupertino, which has no chip, a pill made of base widgets. On, it is
/// filled with ink. [leading] is a small picture before the label, such as a category's
/// [ShopAvatar]. The key goes on the chip. Used by the home screen's categories, the listing's
/// and the search's filters, and the details screen's sizes.
class ShopChip extends StatelessWidget {
  const ShopChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showsCheck = false,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// A tick before the label while the chip is on.
  final bool showsCheck;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final content = selected ? palette.onPrimary : palette.onSurface;
    final text = Text(
      label,
      style: AppType.labelLarge.copyWith(color: content),
    );
    switch (set) {
      case CatalogSet.material:
        return m.FilterChip(
          label: text,
          selected: selected,
          onSelected: onTap == null ? null : (_) => onTap!(),
          showCheckmark: showsCheck,
          checkmarkColor: palette.onPrimary,
          avatar: leading,
          selectedColor: palette.primary,
          backgroundColor: palette.background,
          side: BorderSide(color: selected ? palette.primary : palette.outline),
          shape: const StadiumBorder(),
        );
      case CatalogSet.cupertino:
        return Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              constraints: const BoxConstraints(minHeight: 36),
              padding: EdgeInsetsDirectional.only(
                start: leading == null ? 14 : 6,
                end: 14,
              ),
              decoration: BoxDecoration(
                color: selected ? palette.primary : palette.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? palette.primary : palette.outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (showsCheck && selected) ...<Widget>[
                    Icon(ShopIcons.check.cupertino, size: 14, color: content),
                    const SizedBox(width: 6),
                  ],
                  if (leading != null) ...<Widget>[
                    leading!,
                    const SizedBox(width: 6),
                  ],
                  text,
                ],
              ),
            ),
          ),
        );
    }
  }
}

/// A round colour swatch that can be picked: a ring around it while picked, and a tick in
/// the middle when [showsCheck] is on. Made of base widgets, the same in both sets. Used by
/// the details screen's colours and the search filter's colour groups.
class ShopColorSwatch extends StatelessWidget {
  const ShopColorSwatch({
    super.key,
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showsCheck = false,
    this.darkCheck = false,
    this.size = 36,
  });

  final Color color;

  /// The colour's name, for a screen reader.
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool showsCheck;

  /// A dark tick, for a light swatch.
  final bool darkCheck;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size + 8,
          height: size + 8,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? palette.primary : const Color(0x00000000),
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: palette.outlineVariant),
            ),
            child: showsCheck && selected
                ? Center(
                    child: ShopIcon(
                      ShopIcons.check,
                      size: size * 0.45,
                      color: darkCheck
                          ? const Color(0xFF121212)
                          : const Color(0xFFFFFFFF),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// A minus, the quantity and a plus. The number slides up or down as it changes. Its parts
/// are keyed from [keyPrefix]: `'$keyPrefix-minus'`, `'$keyPrefix-value'` (the box the number
/// rolls in; read the number as the [Text] inside it) and `'$keyPrefix-plus'`, as in the
/// other apps. The buttons are the set's icon buttons. Used by
/// the details screen and the bag rows.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
    required this.keyPrefix,
    this.max = ShopState.maxQuantity,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final String keyPrefix;
  final int max;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      key: Key(keyPrefix),
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _StepButton(
          key: Key('$keyPrefix-minus'),
          icon: ShopIcons.remove,
          label: 'One less',
          onPressed: quantity > 1 ? () => onChanged(quantity - 1) : null,
        ),
        SizedBox(
          key: Key('$keyPrefix-value'),
          width: 28,
          height: 28,
          child: ClipRect(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, animation) {
                final incoming = child.key == ValueKey<int>(quantity);
                final offset = Tween<Offset>(
                  begin: Offset(0, incoming ? 0.8 : -0.8),
                  end: Offset.zero,
                ).animate(animation);
                return SlideTransition(
                  position: offset,
                  child: FadeTransition(opacity: animation, child: child),
                );
              },
              child: Center(
                key: ValueKey<int>(quantity),
                child: Text(
                  '$quantity',
                  style: AppType.titleMedium.copyWith(
                    color: palette.onSurface,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _StepButton(
          key: Key('$keyPrefix-plus'),
          icon: ShopIcons.add,
          label: 'One more',
          onPressed: quantity < max ? () => onChanged(quantity + 1) : null,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final ShopIcons icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    return switch (set) {
      CatalogSet.material => m.IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon.material, size: 18),
      ),
      CatalogSet.cupertino => Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        child: c.CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(40, 40),
          onPressed: onPressed,
          child: Icon(
            icon.cupertino,
            size: 18,
            color: onPressed == null
                ? palette.onSurface.withValues(alpha: 0.35)
                : palette.onSurface,
          ),
        ),
      ),
    };
  }
}

/// A section's title with a "See all" button beside it. The row is keyed [keyPrefix], such
/// as `SHP-04-new`, and the button `'$keyPrefix-see-all'`. Used by the home screen.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.keyPrefix,
    this.onSeeAll,
  });

  final String title;
  final String keyPrefix;

  /// Null hides the button.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      key: Key(keyPrefix),
      children: <Widget>[
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppType.titleLarge.copyWith(color: palette.onSurface),
            ),
          ),
        ),
        if (onSeeAll != null)
          _SeeAll(
            key: Key('$keyPrefix-see-all'),
            title: title,
            onTap: onSeeAll!,
          ),
      ],
    );
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ShopTappable(
      onTap: onTap,
      semanticLabel: 'See all $title',
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'See all',
              style: AppType.labelLarge.copyWith(color: palette.primary),
            ),
            const SizedBox(width: 4),
            ShopIcon(ShopIcons.arrowForward, size: 14, color: palette.primary),
          ],
        ),
      ),
    );
  }
}
