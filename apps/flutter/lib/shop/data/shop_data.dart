import 'package:flutter/widgets.dart';

import '../../data/demo_images.dart';

// All shop data: fixed and fake, so every run shows the same content. Brand and product names
// are invented. Photos come from lib/data/demo_images.dart, by slot. The values are those of
// the Android, iOS and React Native example apps, so every app shows the same shop.

/// A category of products, with the photo slot of its chip.
@immutable
class ShopCategory {
  const ShopCategory({
    required this.id,
    required this.name,
    required this.imageSlot,
  });

  final String id;
  final String name;

  /// Image slot for the category chip, such as `category-01`.
  final String imageSlot;
}

/// A color a product comes in: a name and a swatch.
@immutable
class ProductColor {
  const ProductColor({required this.name, required this.hex});

  final String name;

  /// The swatch, as `#RRGGBB`.
  final String hex;

  /// The swatch as a color.
  Color get color => Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

/// One product of the shop.
@immutable
class Product {
  const Product({
    required this.number,
    required this.name,
    required this.brand,
    required this.categoryId,
    required this.price,
    this.oldPrice,
    required this.rating,
    required this.reviewCount,
    required this.isNew,
    required this.colors,
    required this.sizes,
    required this.description,
  });

  /// 1 to 24. Also picks the product's photos: product-001-a and so on.
  final int number;
  final String name;
  final String brand;
  final String categoryId;

  /// Price in cents, to avoid floating-point money.
  final int price;

  /// The price before a sale, in cents, when the product is on sale.
  final int? oldPrice;
  final double rating;
  final int reviewCount;
  final bool isNew;
  final List<ProductColor> colors;
  final List<String> sizes;
  final String description;

  bool get onSale => oldPrice != null;

  /// The three photo angles of the product, as URLs.
  List<String> get photos => productPhotos(this);
}

/// A review. The same four appear on every product; the reviewers are invented.
@immutable
class Review {
  const Review({
    required this.author,
    required this.avatarSlot,
    required this.rating,
    required this.date,
    required this.title,
    required this.body,
  });

  final String author;
  final String avatarSlot;
  final int rating;
  final String date;
  final String title;
  final String body;
}

/// Formats cents as a price, such as `$129.00`.
String formatPrice(int cents) {
  final dollars = cents ~/ 100;
  final rest = (cents % 100).toString().padLeft(2, '0');
  return '\$$dollars.$rest';
}

bool onSale(Product item) => item.oldPrice != null;

/// The three photo angles of a product, as URLs.
List<String> productPhotos(Product item) => <String>[
  for (final angle in const <String>['a', 'b', 'c'])
    productImage(item.number, angle) ?? '',
];

/// The URL of an image slot that the shop knows exists.
String shopImage(String slot) => demoImage(slot) ?? '';

const List<ShopCategory> categories = <ShopCategory>[
  ShopCategory(id: 'dresses', name: 'Dresses', imageSlot: 'category-01'),
  ShopCategory(id: 'shirts', name: 'Shirts', imageSlot: 'category-02'),
  ShopCategory(id: 'shoes', name: 'Shoes', imageSlot: 'category-03'),
  ShopCategory(id: 'bags', name: 'Bags', imageSlot: 'category-04'),
  ShopCategory(id: 'sunglasses', name: 'Sunglasses', imageSlot: 'category-05'),
  ShopCategory(id: 'jewellery', name: 'Jewellery', imageSlot: 'category-06'),
];

const List<String> _clothingSizes = <String>['XS', 'S', 'M', 'L', 'XL'];
const List<String> _shoeSizes = <String>['36', '37', '38', '39', '40', '41'];
const List<String> _oneSize = <String>['One size'];

const ProductColor _ink = ProductColor(name: 'Ink', hex: '#1B1B1B');
const ProductColor _chalk = ProductColor(name: 'Chalk', hex: '#F1EEE8');
const ProductColor _sand = ProductColor(name: 'Sand', hex: '#D9C7A7');

const List<Product> products = <Product>[
  Product(
    number: 1,
    name: 'Polka Bloom Dress',
    brand: 'Velloro',
    categoryId: 'dresses',
    price: 8900,
    rating: 4.6,
    reviewCount: 128,
    isNew: true,
    colors: <ProductColor>[
      ProductColor(name: 'Cornflower', hex: '#8FA6E0'),
      _chalk,
    ],
    sizes: _clothingSizes,
    description: 'A full-skirted day dress in crisp cotton poplin, printed with oversized dots. Cap sleeves, a fitted bodice and an invisible zip at the back. Lined to the hem.',
  ),
  Product(
    number: 2,
    name: 'Palm Shadow Maxi Dress',
    brand: 'Velloro',
    categoryId: 'dresses',
    price: 11900,
    rating: 4.4,
    reviewCount: 76,
    isNew: false,
    colors: <ProductColor>[
      ProductColor(name: 'Monochrome', hex: '#3A3A3A'),
      _sand,
    ],
    sizes: _clothingSizes,
    description: 'An off-shoulder maxi in a fluid viscose crepe with a tonal palm print. Elasticated neckline, tie waist and a split at the side for an easy stride.',
  ),
  Product(
    number: 3,
    name: 'Linen Button Midi',
    brand: 'Oakmere',
    categoryId: 'dresses',
    price: 9900,
    oldPrice: 13900,
    rating: 4.7,
    reviewCount: 212,
    isNew: false,
    colors: <ProductColor>[
      ProductColor(name: 'Oat', hex: '#CFC8B4'),
      _ink,
    ],
    sizes: _clothingSizes,
    description: 'A sleeveless midi in washed linen, buttoned from neck to hem. Patch pockets, a self-tie belt and a relaxed shape that softens with every wash.',
  ),
  Product(
    number: 4,
    name: 'Sage Tiered Mini',
    brand: 'Larkline',
    categoryId: 'dresses',
    price: 7900,
    rating: 4.3,
    reviewCount: 54,
    isNew: true,
    colors: <ProductColor>[
      ProductColor(name: 'Sage', hex: '#8DB3A6'),
      ProductColor(name: 'Blush', hex: '#E8C4C0'),
    ],
    sizes: _clothingSizes,
    description: 'A strapless mini with two soft tiers and a wrap tie at the waist. Boned bodice, silicone grip at the neckline and a full cotton lining.',
  ),
  Product(
    number: 5,
    name: 'Check Bow Dress',
    brand: 'Larkline',
    categoryId: 'dresses',
    price: 8400,
    rating: 4.5,
    reviewCount: 63,
    isNew: false,
    colors: <ProductColor>[
      ProductColor(name: 'Grey check', hex: '#9A9A9A'),
      _ink,
    ],
    sizes: _clothingSizes,
    description: 'A sleeveless fit-and-flare dress in brushed check with a black satin bow. Pleated skirt, round neck and a concealed side zip.',
  ),
  Product(
    number: 6,
    name: 'Night Garden Gown',
    brand: 'Quillon',
    categoryId: 'dresses',
    price: 24900,
    rating: 4.9,
    reviewCount: 41,
    isNew: true,
    colors: <ProductColor>[
      ProductColor(name: 'Midnight floral', hex: '#1E2333'),
    ],
    sizes: _clothingSizes,
    description: 'A floor-length off-shoulder gown in printed duchess satin. Structured bodice, deep hem and a hidden pocket in each side seam.',
  ),
  Product(
    number: 7,
    name: 'Scarlet Corset Gown',
    brand: 'Quillon',
    categoryId: 'dresses',
    price: 21900,
    oldPrice: 27900,
    rating: 4.6,
    reviewCount: 37,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Scarlet', hex: '#C4161C')],
    sizes: _clothingSizes,
    description: 'A corset bodice in glazed faux leather over a full skirt of soft jersey. Lace-up back for an adjustable fit.',
  ),
  Product(
    number: 8,
    name: 'Noir Corset Gown',
    brand: 'Quillon',
    categoryId: 'dresses',
    price: 21900,
    rating: 4.8,
    reviewCount: 52,
    isNew: false,
    colors: <ProductColor>[_ink],
    sizes: _clothingSizes,
    description: 'The corset gown in black: glazed bodice, fluid skirt and a lace-up back.',
  ),
  Product(
    number: 9,
    name: 'Pin Dot Prom Dress',
    brand: 'Velloro',
    categoryId: 'dresses',
    price: 10900,
    rating: 4.2,
    reviewCount: 29,
    isNew: false,
    colors: <ProductColor>[
      _chalk,
      ProductColor(name: 'Rose', hex: '#E5B7BE'),
    ],
    sizes: _clothingSizes,
    description: 'A strapless prom dress in dotted organza over a tulle underskirt, with a bow at the hip.',
  ),
  Product(
    number: 10,
    name: 'Gingham Oxford Shirt',
    brand: 'Tesselmark',
    categoryId: 'shirts',
    price: 6900,
    rating: 4.5,
    reviewCount: 301,
    isNew: false,
    colors: <ProductColor>[
      ProductColor(name: 'Sky check', hex: '#7E9CCB'),
      _chalk,
    ],
    sizes: _clothingSizes,
    description: 'A button-down shirt in soft oxford cotton with a small blue check. Chest pocket, curved hem and mother-of-pearl buttons.',
  ),
  Product(
    number: 11,
    name: 'Buffalo Check Overshirt',
    brand: 'Brunnow',
    categoryId: 'shirts',
    price: 7900,
    oldPrice: 9900,
    rating: 4.6,
    reviewCount: 188,
    isNew: false,
    colors: <ProductColor>[
      ProductColor(name: 'Red check', hex: '#B3202A'),
      _ink,
    ],
    sizes: _clothingSizes,
    description: 'A heavyweight brushed flannel overshirt in a bold buffalo check. Wear it buttoned or open over a tee.',
  ),
  Product(
    number: 12,
    name: 'Hibiscus Camp Shirt',
    brand: 'Tesselmark',
    categoryId: 'shirts',
    price: 5900,
    rating: 4.4,
    reviewCount: 97,
    isNew: true,
    colors: <ProductColor>[
      ProductColor(name: 'Lagoon', hex: '#2F5FA6'),
      _sand,
    ],
    sizes: _clothingSizes,
    description: 'A short-sleeved camp-collar shirt in airy viscose with a hibiscus print. Straight hem, made to be worn untucked.',
  ),
  Product(
    number: 13,
    name: 'Moss Plaid Shirt',
    brand: 'Brunnow',
    categoryId: 'shirts',
    price: 6900,
    rating: 4.3,
    reviewCount: 84,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Moss', hex: '#5E7A6A')],
    sizes: _clothingSizes,
    description: 'A long-sleeved shirt in a muted green plaid, cut from midweight cotton twill.',
  ),
  Product(
    number: 14,
    name: 'Cherry Patent Pumps',
    brand: 'Oakmere',
    categoryId: 'shoes',
    price: 12900,
    rating: 4.5,
    reviewCount: 143,
    isNew: true,
    colors: <ProductColor>[
      ProductColor(name: 'Cherry', hex: '#E0383E'),
      _ink,
    ],
    sizes: _shoeSizes,
    description: 'Pointed pumps in high-shine patent leather on a 9 cm stiletto heel. Cushioned insole and a leather lining.',
  ),
  Product(
    number: 15,
    name: 'Cobalt Tote',
    brand: 'Larkline',
    categoryId: 'bags',
    price: 15900,
    rating: 4.7,
    reviewCount: 66,
    isNew: false,
    colors: <ProductColor>[
      ProductColor(name: 'Cobalt', hex: '#233A8B'),
      _ink,
    ],
    sizes: _oneSize,
    description: 'A structured tote in smooth leather with twin handles and a magnetic closure. Fits a 13-inch laptop.',
  ),
  Product(
    number: 16,
    name: 'Cloud Drawstring Backpack',
    brand: 'Brunnow',
    categoryId: 'bags',
    price: 8900,
    oldPrice: 11900,
    rating: 4.4,
    reviewCount: 109,
    isNew: false,
    colors: <ProductColor>[_chalk, _sand],
    sizes: _oneSize,
    description: 'A soft faux-leather backpack with a drawstring top, a flap closure and adjustable straps.',
  ),
  Product(
    number: 17,
    name: 'City Satchel',
    brand: 'Quillon',
    categoryId: 'bags',
    price: 18900,
    rating: 4.8,
    reviewCount: 58,
    isNew: false,
    colors: <ProductColor>[_ink],
    sizes: _oneSize,
    description: 'A compact satchel with a belted front, gold-tone hardware and a detachable strap.',
  ),
  Product(
    number: 18,
    name: 'Browline Sunglasses',
    brand: 'Tesselmark',
    categoryId: 'sunglasses',
    price: 4900,
    rating: 4.3,
    reviewCount: 211,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Tortoise', hex: '#6B3E26')],
    sizes: _oneSize,
    description: 'Half-rim sunglasses with a tortoiseshell brow and green lenses. UV400 protection.',
  ),
  Product(
    number: 19,
    name: 'Gradient Aviators',
    brand: 'Tesselmark',
    categoryId: 'sunglasses',
    price: 5900,
    rating: 4.6,
    reviewCount: 174,
    isNew: true,
    colors: <ProductColor>[ProductColor(name: 'Gold and blue', hex: '#6C8FB8')],
    sizes: _oneSize,
    description:
        'Classic aviators with a thin gold frame and blue gradient lenses.',
  ),
  Product(
    number: 20,
    name: 'Mint Pilot Sunglasses',
    brand: 'Larkline',
    categoryId: 'sunglasses',
    price: 4400,
    oldPrice: 5900,
    rating: 4.1,
    reviewCount: 48,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Mint', hex: '#7CC9A8')],
    sizes: _oneSize,
    description:
        'Light pilot frames with mint-tinted lenses and a double bridge.',
  ),
  Product(
    number: 21,
    name: 'Ice Shield Sunglasses',
    brand: 'Velloro',
    categoryId: 'sunglasses',
    price: 6400,
    rating: 4.0,
    reviewCount: 22,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Clear', hex: '#E6EBEE')],
    sizes: _oneSize,
    description: 'Oversized square shields in a clear frame with silver studs at the temples.',
  ),
  Product(
    number: 22,
    name: 'Emerald Drop Earrings',
    brand: 'Quillon',
    categoryId: 'jewellery',
    price: 7400,
    rating: 4.7,
    reviewCount: 35,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Emerald', hex: '#1F6B4A')],
    sizes: _oneSize,
    description:
        'Faceted glass drops on gold-plated hoops. Hypoallergenic posts.',
  ),
  Product(
    number: 23,
    name: 'Checkerboard Hoop Earrings',
    brand: 'Velloro',
    categoryId: 'jewellery',
    price: 3400,
    rating: 4.5,
    reviewCount: 61,
    isNew: true,
    colors: <ProductColor>[
      ProductColor(name: 'Mint and cream', hex: '#7DBE9B'),
    ],
    sizes: _oneSize,
    description: 'Statement hoops in lightweight resin with a hand-painted checkerboard.',
  ),
  Product(
    number: 24,
    name: 'Monstera Leaf Earrings',
    brand: 'Larkline',
    categoryId: 'jewellery',
    price: 3900,
    oldPrice: 4900,
    rating: 4.4,
    reviewCount: 44,
    isNew: false,
    colors: <ProductColor>[ProductColor(name: 'Ochre', hex: '#D9A441')],
    sizes: _oneSize,
    description:
        'Leaf-shaped drops in brushed ochre acrylic on gold-tone studs.',
  ),
];

/// The same four reviews appear on every product. The reviewers are invented.
const List<Review> reviews = <Review>[
  Review(
    author: 'Amara L.',
    avatarSlot: 'review-01',
    rating: 5,
    date: '2 Nov 2026',
    title: 'Better than the photos',
    body: 'The fabric feels expensive and the fit is spot on. I took my usual size.',
  ),
  Review(
    author: 'Theo M.',
    avatarSlot: 'review-02',
    rating: 4,
    date: '18 Oct 2026',
    title: 'Great, runs a little long',
    body: 'Love the colour. I am on the short side, so I had it taken up a couple of centimetres.',
  ),
  Review(
    author: 'Noor H.',
    avatarSlot: 'review-03',
    rating: 5,
    date: '3 Oct 2026',
    title: 'Bought a second one',
    body: 'Wore it to a wedding and got asked where it was from all evening.',
  ),
  Review(
    author: 'Kit O.',
    avatarSlot: 'review-04',
    rating: 4,
    date: '21 Sep 2026',
    title: 'Lovely, delivery was slow',
    body: 'Took nine days to arrive, but it was worth the wait. Packaging was plastic-free.',
  ),
];

/// The product with this number; product 1 for a number that does not exist.
Product product(int number) {
  for (final item in products) {
    if (item.number == number) {
      return item;
    }
  }
  return products.first;
}

/// The category with this id, if there is one.
ShopCategory? category(String? id) {
  for (final item in categories) {
    if (item.id == id) {
      return item;
    }
  }
  return null;
}

/// The order the home grid uses: new products first, then the rest, each in list order.
final List<Product> featured = List<Product>.unmodifiable(<Product>[
  ...products.where((item) => item.isNew),
  ...products.where((item) => !item.isNew),
]);
