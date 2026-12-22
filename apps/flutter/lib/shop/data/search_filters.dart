import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'shop_data.dart';

// What the search can be narrowed to, and how a product is matched against a query and the
// filters. The rules are those of the other example apps, so a search finds the same products.

/// A family of colours a search can be narrowed to. Each product colour falls in one of them.
enum ColorGroup {
  black('Black', '#1B1B1B', false),
  white('White', '#F4F1EA', true),
  neutral('Neutral', '#C9B79C', true),
  red('Red', '#C0392B', false),
  pink('Pink', '#E8A0B4', true),
  yellow('Yellow', '#E2B33C', true),
  green('Green', '#4F8A5B', false),
  blue('Blue', '#3D6FB6', false);

  const ColorGroup(this.label, this.hex, this.needsDarkCheck);

  final String label;

  /// The swatch, as `#RRGGBB`.
  final String hex;

  /// True when a tick on the swatch must be dark to be seen.
  final bool needsDarkCheck;

  /// The swatch as a product colour, for the swatch component.
  ProductColor get swatch => ProductColor(name: label, hex: hex);
}

/// The colour groups, in the order the filter sheet shows them.
const List<ColorGroup> colorGroups = ColorGroup.values;

/// Hue in degrees, saturation and brightness from 0 to 1, as UIColor gives them.
(double, double, double) _hsb(String hex) {
  double channel(int at) =>
      int.parse(hex.substring(at, at + 2), radix: 16) / 255;
  final r = channel(1);
  final g = channel(3);
  final b = channel(5);
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final delta = max - min;
  var hue = 0.0;
  if (delta > 0) {
    if (max == r) {
      hue = ((g - b) / delta).remainder(6);
    } else if (max == g) {
      hue = (b - r) / delta + 2;
    } else {
      hue = (r - g) / delta + 4;
    }
    hue *= 60;
    if (hue < 0) {
      hue += 360;
    }
  }
  return (hue, max == 0 ? 0 : delta / max, max);
}

/// The group of a colour, from its hue, saturation and brightness.
ColorGroup colorGroupOf(ProductColor color) {
  final (degrees, saturation, brightness) = _hsb(color.hex);
  if (brightness < 0.25) {
    return ColorGroup.black;
  }
  if (saturation < 0.12 && brightness > 0.85) {
    return ColorGroup.white;
  }
  if (saturation < 0.3) {
    return ColorGroup.neutral;
  }
  if (degrees < 15 || degrees >= 345) {
    return ColorGroup.red;
  }
  if (degrees >= 290) {
    return ColorGroup.pink;
  }
  if (degrees < 70) {
    return ColorGroup.yellow;
  }
  if (degrees < 170) {
    return ColorGroup.green;
  }
  return ColorGroup.blue;
}

const int priceFloor = 0;
const int priceCeiling = 300;

/// What the filter sheet sets. Prices are in whole dollars.
@immutable
class SearchFilters {
  const SearchFilters({
    this.minPrice = priceFloor,
    this.maxPrice = priceCeiling,
    this.sizes = const <String>[],
    this.colors = const <ColorGroup>[],
    this.onSaleOnly = false,
    this.newOnly = false,
  });

  final int minPrice;
  final int maxPrice;
  final List<String> sizes;
  final List<ColorGroup> colors;
  final bool onSaleOnly;
  final bool newOnly;

  SearchFilters copyWith({
    int? minPrice,
    int? maxPrice,
    List<String>? sizes,
    List<ColorGroup>? colors,
    bool? onSaleOnly,
    bool? newOnly,
  }) {
    return SearchFilters(
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      onSaleOnly: onSaleOnly ?? this.onSaleOnly,
      newOnly: newOnly ?? this.newOnly,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SearchFilters &&
      other.minPrice == minPrice &&
      other.maxPrice == maxPrice &&
      listEquals(other.sizes, sizes) &&
      listEquals(other.colors, colors) &&
      other.onSaleOnly == onSaleOnly &&
      other.newOnly == newOnly;

  @override
  int get hashCode => Object.hash(
    minPrice,
    maxPrice,
    Object.hashAll(sizes),
    Object.hashAll(colors),
    onSaleOnly,
    newOnly,
  );
}

const SearchFilters noFilters = SearchFilters();

bool priceIsSet(SearchFilters filters) =>
    filters.minPrice != priceFloor || filters.maxPrice != priceCeiling;

/// How many kinds of filter are on. The sizes count as one, however many are picked.
int activeCount(SearchFilters filters) => <bool>[
  priceIsSet(filters),
  filters.sizes.isNotEmpty,
  filters.colors.isNotEmpty,
  filters.onSaleOnly,
  filters.newOnly,
].where((on) => on).length;

String priceLabel(SearchFilters filters) =>
    '\$${filters.minPrice} to \$${filters.maxPrice}';

bool matchesFilters(SearchFilters filters, Product item) {
  final dollars = item.price ~/ 100;
  return dollars >= filters.minPrice &&
      dollars <= filters.maxPrice &&
      (filters.sizes.isEmpty ||
          item.sizes.any((size) => filters.sizes.contains(size))) &&
      (filters.colors.isEmpty ||
          item.colors.any(
            (color) => filters.colors.contains(colorGroupOf(color)),
          )) &&
      (!filters.onSaleOnly || item.onSale) &&
      (!filters.newOnly || item.isNew);
}

/// True when every word of the query is somewhere in the product's texts. A plural finds its
/// singular: the s at the end of a word is dropped before it is looked for.
bool matchesQuery(Product item, String query) {
  final words = query
      .toLowerCase()
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) {
    return true;
  }
  final text = <String>[
    item.name,
    item.brand,
    category(item.categoryId)?.name ?? '',
    item.description,
    item.colors.map((color) => color.name).join(', '),
  ].join(' ').toLowerCase();
  final trailingS = RegExp(r's+$');
  return words.every((word) => text.contains(word.replaceAll(trailingS, '')));
}

/// Up to eight categories, brands and product names that contain what was typed.
List<String> suggestionsFor(String typed) {
  final needle = typed.trim().toLowerCase();
  if (needle.isEmpty) {
    return const <String>[];
  }
  final brands = <String>{for (final item in products) item.brand};
  final candidates = <String>[
    for (final item in categories) item.name,
    ...brands,
    for (final item in products) item.name,
  ];
  final found = <String>[];
  for (final candidate in candidates) {
    if (candidate.toLowerCase().contains(needle) &&
        !found.contains(candidate)) {
      found.add(candidate);
    }
  }
  return found.take(8).toList();
}

/// Every size in the shop, in the order the products first use them.
final List<String> allSizes = List<String>.unmodifiable(<String>{
  for (final item in products) ...item.sizes,
});
