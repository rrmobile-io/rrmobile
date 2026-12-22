import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_data.dart';

// The parts of the product details screen below the photos: the pickers, the description
// with its care notes, the reviews and the related products. Each is keyed as in the other
// apps.

/// The care notes under every description. The same for every product (fake data).
const List<String> careNotes = <String>[
  'Our model is 177 cm tall and wears size S',
  'Machine wash cold on a gentle cycle',
  'Do not tumble dry',
  'Iron on low heat, inside out',
  'Free returns within 30 days',
];

/// Where a related product's photo is, for its Hero tag and its details screen.
const String relatedFrom = 'details-related';

/// A thin rule with the space the details screen puts around it.
class DetailsDivider extends StatelessWidget {
  const DetailsDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: ShopDivider(),
    );
  }
}

/// One swatch per colour, with the name of the chosen one above; one is always chosen.
class ColorPicker extends StatelessWidget {
  const ColorPicker({
    super.key,
    required this.product,
    required this.selected,
    required this.onSelect,
  });

  final Product product;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Colour: ${product.colors[selected].name}',
          style: AppType.titleMedium.copyWith(color: palette.onSurface),
        ),
        const SizedBox(height: 12),
        Wrap(
          key: const Key('SHP-07-colors'),
          spacing: 4,
          runSpacing: 4,
          children: <Widget>[
            for (var index = 0; index < product.colors.length; index += 1)
              ShopColorSwatch(
                key: Key('SHP-07-color-$index'),
                color: product.colors[index].color,
                label: product.colors[index].name,
                selected: index == selected,
                size: 32,
                onTap: () => onSelect(index),
              ),
          ],
        ),
      ],
    );
  }
}

/// The sizes as chips, with the button that opens the size guide.
class SizePicker extends StatelessWidget {
  const SizePicker({
    super.key,
    required this.product,
    required this.selected,
    required this.onSelect,
    required this.onOpenGuide,
  });

  final Product product;
  final String? selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onOpenGuide;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Size',
                style: AppType.titleMedium.copyWith(color: palette.onSurface),
              ),
            ),
            ShopTextButton(
              key: const Key('SHP-07-size-guide-open'),
              label: 'Size guide',
              onPressed: onOpenGuide,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          key: const Key('SHP-07-sizes'),
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final option in product.sizes)
              ShopChip(
                key: Key('SHP-07-size-$option'),
                label: option,
                selected: option == selected,
                onTap: () => onSelect(option),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Quantity", then minus, the number and plus.
class QuantityRow extends StatelessWidget {
  const QuantityRow({
    super.key,
    required this.quantity,
    required this.onChanged,
  });

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      key: const Key('SHP-07-quantity-stepper'),
      children: <Widget>[
        Expanded(
          child: Text(
            'Quantity',
            style: AppType.titleMedium.copyWith(color: palette.onSurface),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: QuantityStepper(
            keyPrefix: 'SHP-07-quantity',
            quantity: quantity,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// The description, then "Details and care", a part that opens and closes: an
/// [m.ExpansionTile] under Material and a [c.CupertinoExpansionTile] under Cupertino. It is
/// laid out across the whole width, so its tile lines up with the screen's padding.
class DescriptionBlock extends StatelessWidget {
  const DescriptionBlock({
    super.key,
    required this.product,
    required this.padding,
  });

  final Product product;

  /// The screen's side padding.
  final double padding;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final notes = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(padding, 0, padding, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final line in careNotes)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $line',
                style: AppType.bodyLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
    final title = Text(
      'Details and care',
      style: AppType.titleMedium.copyWith(
        color: palette.onSurface,
        fontSize: 14,
      ),
    );
    final Widget toggle = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.ExpansionTile(
        key: const Key('SHP-07-description-toggle'),
        title: title,
        tilePadding: EdgeInsetsDirectional.only(start: padding, end: padding),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: palette.primary,
        collapsedIconColor: palette.primary,
        expandedAlignment: AlignmentDirectional.centerStart,
        children: <Widget>[notes],
      ),
      CatalogSet.cupertino => c.CupertinoExpansionTile(
        key: const Key('SHP-07-description-toggle'),
        transitionMode: c.ExpansionTileTransitionMode.scroll,
        title: title,
        child: notes,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Description',
                style: AppType.titleMedium.copyWith(color: palette.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                product.description,
                key: const Key('SHP-07-description'),
                style: AppType.bodyLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        toggle,
      ],
    );
  }
}

/// "Reviews" with the average, then the four reviews with rules between them.
class ReviewsBlock extends StatelessWidget {
  const ReviewsBlock({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Reviews',
                style: AppType.titleMedium.copyWith(color: palette.onSurface),
              ),
            ),
            RatingText(rating: product.rating, count: product.reviewCount),
          ],
        ),
        const SizedBox(height: 8),
        Column(
          key: const Key('SHP-07-reviews'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var index = 0; index < reviews.length; index += 1) ...<Widget>[
              if (index > 0) const ShopDivider(),
              _ReviewRow(review: reviews[index]),
            ],
          ],
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final strong = AppType.titleMedium.copyWith(
      color: palette.onSurface,
      fontSize: 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ShopAvatar(slot: review.avatarSlot, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(review.author, style: strong),
                    Text(
                      review.date,
                      style: AppType.bodySmall.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              RatingStars(rating: review.rating.toDouble(), size: 12),
            ],
          ),
          const SizedBox(height: 8),
          Text(review.title, style: strong),
          const SizedBox(height: 2),
          Text(
            review.body,
            style: AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// "You may also like": six other products in a row that scrolls sideways, those of the same
/// category first. A tap opens one more details screen over this one.
class RelatedProducts extends StatelessWidget {
  const RelatedProducts({
    super.key,
    required this.product,
    required this.padding,
  });

  final Product product;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final others = products.where((item) => item.number != product.number);
    final related = <Product>[
      ...others.where((item) => item.categoryId == product.categoryId),
      ...others.where((item) => item.categoryId != product.categoryId),
    ].take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Text(
            'You may also like',
            style: AppType.titleMedium.copyWith(color: palette.onSurface),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          key: const Key('SHP-07-related'),
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (
                var index = 0;
                index < related.length;
                index += 1
              ) ...<Widget>[
                if (index > 0) const SizedBox(width: 12),
                // Wider than the other apps' 150 points, so the card's brand and rating
                // line still fits at a large text size.
                SizedBox(
                  width: 170,
                  child: ProductCard(
                    product: related[index],
                    from: relatedFrom,
                    keyPrefix: 'SHP-07-related',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
