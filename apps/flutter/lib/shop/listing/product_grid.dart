import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/type.dart';

// The sizes of a grid of product cards, shared by the home screen, the listing and the search
// results. A card's photo has a fixed shape and its text a few lines, so a grid cell can be
// given the exact height the card needs at the text size in force.

/// The space between two cards side by side.
const double productGridSpacing = 12;

/// The space between two rows of cards.
const double productGridRunSpacing = 4;

/// The narrowest a card may be before the grid takes one column less, as in the other apps.
const double productCardMinWidth = 156;

/// How many columns a grid [width] wide holds: two at least, more on a wide screen.
int productGridColumns(double width) => math.max(
  2,
  ((width + productGridSpacing) / (productCardMinWidth + productGridSpacing))
      .floor(),
);

/// The height a product card needs at [width]: its photo, then the brand and rating, the
/// name and the price, each line grown with the text size.
double productCardExtent(BuildContext context, double width) {
  final scaler = MediaQuery.textScalerOf(context);
  double line(TextStyle style) =>
      scaler.scale(style.fontSize!) * (style.height ?? 1.2);
  final brandRow = math.max(
    line(AppType.labelSmall),
    math.max(line(AppType.labelMedium), scaler.scale(14)),
  );
  return width / 0.8 +
      8 +
      brandRow +
      2 +
      line(AppType.bodyMedium) +
      2 +
      line(AppType.titleMedium) +
      8 +
      // A little room for the baseline of the price and the old price.
      6;
}

/// The layout of a grid of product cards [width] wide, with [columns] columns.
SliverGridDelegate productGridDelegate(
  BuildContext context,
  double width, {
  int? columns,
}) {
  final count = columns ?? productGridColumns(width);
  final cardWidth = (width - productGridSpacing * (count - 1)) / count;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: count,
    crossAxisSpacing: productGridSpacing,
    mainAxisSpacing: productGridRunSpacing,
    mainAxisExtent: productCardExtent(context, cardWidth),
  );
}
