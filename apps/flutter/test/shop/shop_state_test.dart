import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/shop/data/birth_date.dart';
import 'package:rrmobile_demo/shop/data/search_filters.dart';
import 'package:rrmobile_demo/shop/data/shop_account.dart';
import 'package:rrmobile_demo/shop/data/shop_data.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

/// Empties the bag the state starts with.
void _emptyBag(ShopState shop) {
  for (final line in List<BagLine>.of(shop.bag)) {
    shop.removeFromBag(line.id);
  }
}

void main() {
  group('the data', () {
    test('is the same shop as the other apps', () {
      expect(products, hasLength(24));
      expect(
        products.map((item) => item.number),
        List<int>.generate(24, (i) => i + 1),
      );
      expect(categories.map((item) => item.id), <String>[
        'dresses',
        'shirts',
        'shoes',
        'bags',
        'sunglasses',
        'jewellery',
      ]);
      expect(product(7).name, 'Scarlet Corset Gown');
      expect(product(7).oldPrice, 27900);
      expect(product(99).number, 1);
      expect(reviews, hasLength(4));
      expect(stores, hasLength(6));
      expect(featured.first.isNew, isTrue);
      expect(featured, hasLength(24));
      expect(productPhotos(product(7)), hasLength(3));
      expect(productPhotos(product(7)).first, contains('corset-leather'));
    });

    test('writes prices in dollars and cents', () {
      expect(formatPrice(12900), r'$129.00');
      expect(formatPrice(495), r'$4.95');
      expect(formatPrice(5), r'$0.05');
    });

    test('reads a swatch as a color', () {
      expect(
        const ProductColor(name: 'Ink', hex: '#1B1B1B').color.toARGB32(),
        0xFF1B1B1B,
      );
    });
  });

  group('the bag', () {
    test('starts with the two things a customer left in it', () {
      final shop = ShopState();
      expect(shop.bag.map((line) => line.productNumber), <int>[3, 19]);
      expect(shop.bag.first.color, 'Oat');
      expect(shop.bag.first.size, 'M');
      expect(shop.bagCount, 2);
      expect(shop.subtotal, 9900 + 5900);
      expect(shop.session, ShopSession.none);
    });

    test('joins a row of the same product, colour and size, up to nine', () {
      final shop = ShopState();
      final id = shop.addToBag(3, 'Oat', 'M', 4);
      expect(id, shop.bag.first.id);
      expect(shop.bag, hasLength(2));
      expect(shop.bag.first.quantity, 5);
      shop.addToBag(3, 'Oat', 'M', 7);
      expect(shop.bag.first.quantity, ShopState.maxQuantity);
      final other = shop.addToBag(3, 'Ink', 'M', 1);
      expect(other, isNot(id));
      expect(shop.bag, hasLength(3));
      expect(shop.bag.last.color, 'Ink');
    });

    test('takes an addition back, and the row goes when nothing is left', () {
      final shop = ShopState();
      final id = shop.addToBag(7, 'Scarlet', 'S', 2);
      shop.takeFromBag(id, 1);
      expect(shop.bag.last.quantity, 1);
      shop.takeFromBag(id, 1);
      expect(shop.bag.map((line) => line.productNumber), <int>[3, 19]);
      shop.takeFromBag(999, 1);
      expect(shop.bag, hasLength(2));
    });

    test('keeps a quantity between one and nine', () {
      final shop = ShopState();
      final id = shop.bag.first.id;
      shop.setQuantity(id, 0);
      expect(shop.bag.first.quantity, 1);
      shop.setQuantity(id, 12);
      expect(shop.bag.first.quantity, 9);
      shop.setQuantity(id, 4);
      expect(shop.bagCount, 5);
      expect(shop.subtotal, 9900 * 4 + 5900);
    });

    test('puts a removed row back where it was, with a new id', () {
      final shop = ShopState();
      final first = shop.bag.first;
      final removed = shop.removeFromBag(first.id)!;
      expect(removed.index, 0);
      expect(removed.line.productNumber, 3);
      expect(shop.bag.map((line) => line.productNumber), <int>[19]);
      expect(shop.removeFromBag(first.id), isNull);
      shop.restoreToBag(removed.index, removed.line);
      expect(shop.bag.map((line) => line.productNumber), <int>[3, 19]);
      expect(shop.bag.first.id, isNot(first.id));
    });

    test('tells its listeners of every change', () {
      final shop = ShopState();
      var heard = 0;
      shop.addListener(() => heard += 1);
      shop.addToBag(1, 'Chalk', 'S', 1);
      shop.toggleFavorite(1);
      shop.setPromoCode(promoCodes.first);
      shop.recordSearch('tote bag');
      shop.setPickUpStore('mill');
      shop.enter(signedIn: false);
      expect(heard, 6);
    });
  });

  group('the totals', () {
    test('deliver free from \$100, and cost \$4.95 below it', () {
      final shop = ShopState();
      expect(
        shop.totals(),
        const Totals(subtotal: 15800, discount: 0, delivery: 0),
      );
      shop.removeFromBag(shop.bag.first.id);
      expect(
        shop.totals(),
        const Totals(subtotal: 5900, discount: 0, delivery: standardFee),
      );
      expect(shop.totals().total, 5900 + 495);
    });

    test('take the promo code off before free delivery is decided', () {
      final shop = ShopState();
      _emptyBag(shop);
      shop.addToBag(9, 'Chalk', 'M', 1);
      expect(shop.totals().delivery, 0);
      shop.setPromoCode(findPromoCode('welcome10'));
      final totals = shop.totals();
      expect(totals.discount, 1090);
      expect(totals.delivery, standardFee);
      expect(totals.total, 10900 - 1090 + 495);
    });

    test('give \$20 off from \$150 with SAVE20', () {
      final shop = ShopState();
      shop.setPromoCode(findPromoCode(' save20 '));
      expect(shop.totals().discount, 2000);
      expect(shop.totals().total, 15800 - 2000);
      shop.removeFromBag(shop.bag.last.id);
      expect(shop.totals().discount, 0);
    });

    test(
      'cost the same for express at any subtotal, and nothing to pick up',
      () {
        final shop = ShopState();
        expect(shop.totals(DeliveryOption.express).delivery, 1200);
        expect(shop.totals(DeliveryOption.pickUp).delivery, 0);
        _emptyBag(shop);
        expect(shop.totals(DeliveryOption.express).total, 1200);
        expect(shop.totals().total, standardFee);
      },
    );

    test('know only the two promo codes', () {
      expect(findPromoCode('WELCOME10')?.label, '10% off');
      expect(findPromoCode('nope'), isNull);
      expect(promoCodes.first.discount(12345), 1234);
    });
  });

  group('the order', () {
    test('empties the bag and drops the promo code', () {
      final shop = ShopState()..enter(signedIn: true);
      shop.setPromoCode(promoCodes.first);
      final total = shop.totals().total;
      final order = shop.placeOrder(total, now: DateTime(2026, 12, 23));
      expect(order.number, 'RR-10501');
      expect(order.date, '23 Dec 2026');
      expect(order.status, OrderStatus.processing);
      expect(order.itemCount, 2);
      expect(order.total, total);
      expect(shop.bag, isEmpty);
      expect(shop.promoCode, isNull);
      expect(shop.lastOrder, order);
      expect(shop.orders, <Order>[order]);
      final second = shop.placeOrder(100, now: DateTime(2026, 12, 24));
      expect(second.number, 'RR-10502');
      expect(shop.orders.first, second);
    });

    test('of a guest is not kept in the account', () {
      final shop = ShopState()..enter(signedIn: false);
      final order = shop.placeOrder(shop.totals().total);
      expect(shop.orders, isEmpty);
      expect(shop.lastOrder, order);
    });
  });

  group('the session', () {
    test('enters, leaves, and lets a link in as a guest', () async {
      final shop = ShopState();
      expect(shop.entered, isFalse);
      shop.enter(signedIn: true);
      expect(shop.signedIn, isTrue);
      shop.leave();
      expect(shop.session, ShopSession.none);
      var heard = 0;
      shop.addListener(() => heard += 1);
      shop.enterFromLink();
      expect(shop.session, ShopSession.guest);
      expect(heard, 0);
      await Future<void>.delayed(Duration.zero);
      expect(heard, 1);
      shop.enter(signedIn: true);
      shop.enterFromLink();
      expect(shop.signedIn, isTrue);
    });
  });

  group('favorites and searches', () {
    test('toggle a product on and off the wishlist', () {
      final shop = ShopState();
      shop.toggleFavorite(4);
      shop.toggleFavorite(9);
      expect(shop.favorites, <int>[4, 9]);
      expect(shop.isFavorite(4), isTrue);
      shop.toggleFavorite(4);
      expect(shop.favorites, <int>[9]);
    });

    test('keep five recent searches, newest first, in lower case', () {
      final shop = ShopState();
      expect(shop.recentSearches, <String>['linen dress', 'tote']);
      shop.recordSearch('  Tote ');
      expect(shop.recentSearches, <String>['tote', 'linen dress']);
      shop.recordSearch('   ');
      for (final query in <String>['a', 'b', 'c', 'd']) {
        shop.recordSearch(query);
      }
      expect(shop.recentSearches, <String>['d', 'c', 'b', 'a', 'tote']);
      shop.forgetSearch('b');
      expect(shop.recentSearches, <String>['d', 'c', 'a', 'tote']);
    });
  });

  group('the search filters', () {
    test('group colours by hue', () {
      expect(
        colorGroupOf(const ProductColor(name: 'Ink', hex: '#1B1B1B')),
        ColorGroup.black,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Chalk', hex: '#F1EEE8')),
        ColorGroup.white,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Scarlet', hex: '#C4161C')),
        ColorGroup.red,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Pink', hex: '#E8A0B4')),
        ColorGroup.pink,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Rose', hex: '#E5B7BE')),
        ColorGroup.neutral,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Cobalt', hex: '#233A8B')),
        ColorGroup.blue,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Ochre', hex: '#D9A441')),
        ColorGroup.yellow,
      );
      expect(
        colorGroupOf(const ProductColor(name: 'Emerald', hex: '#1F6B4A')),
        ColorGroup.green,
      );
    });

    test('match every word, a plural finding its singular', () {
      expect(matchesQuery(product(7), 'corset gowns'), isTrue);
      expect(matchesQuery(product(7), 'scarlet shirt'), isFalse);
      expect(matchesQuery(product(10), ''), isTrue);
      expect(
        products.where((item) => matchesQuery(item, 'dresses')).length,
        greaterThan(0),
      );
    });

    test('narrow by price, size, colour, sale and newness', () {
      expect(activeCount(noFilters), 0);
      const cheapNew = SearchFilters(maxPrice: 60, newOnly: true);
      expect(activeCount(cheapNew), 2);
      expect(priceLabel(cheapNew), r'$0 to $60');
      final found = products.where((item) => matchesFilters(cheapNew, item));
      expect(found.map((item) => item.number), <int>[12, 19, 23]);
      const sizes = SearchFilters(sizes: <String>['38', 'XL']);
      expect(activeCount(sizes), 1);
      expect(products.where((item) => matchesFilters(sizes, item)).length, 14);
      expect(noFilters.copyWith(onSaleOnly: true).onSaleOnly, isTrue);
      expect(noFilters, const SearchFilters());
    });

    test('suggest categories, brands and names', () {
      expect(suggestionsFor(''), isEmpty);
      expect(suggestionsFor('sh').first, 'Shirts');
      expect(suggestionsFor('e').length, 8);
      expect(allSizes.first, 'XS');
      expect(allSizes, contains('One size'));
    });
  });

  test('a date of birth is kept as a key and written out', () {
    expect(dateKey(DateTime(2000, 1, 31)), '2000-01-31');
    expect(dateFromKey('1991-03-14'), DateTime(1991, 3, 14));
    expect(longDate('2000-01-31'), '31 January 2000');
    expect(BirthDateRange.start, DateTime(2000));
    expect(shortDate(DateTime(2026, 11, 2)), '2 Nov 2026');
  });
}
