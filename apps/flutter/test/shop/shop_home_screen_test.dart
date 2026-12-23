import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

/// Scrolls the home page until [finder] shows: down, or up with a [delta] below zero.
Future<void> _scrollTo(
  WidgetTester tester,
  Finder finder, {
  double delta = 300,
}) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find
        .descendant(
          of: _key('SHP-04-scroll'),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final set in CatalogSet.values) {
    testWidgets('home builds in ${set.label}', (tester) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      expect(_key('SHP-04'), findsOneWidget);
      expect(find.text('Hello, Robin.'), findsOneWidget);
      expect(_key('SHP-04-hero'), findsOneWidget);
      expect(_key('SHP-04-hero-0'), findsOneWidget);
      expect(_key('SHP-04-categories'), findsOneWidget);
      expect(_key('SHP-04-bag'), findsOneWidget);
      expect(shop.screenName, 'shop/home');
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await shop.close();
    });

    testWidgets('a guest is greeted as a guest in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.guest,
      );
      expect(find.text('Hello, guest.'), findsOneWidget);
      await shop.close();
    });

    testWidgets('the chips filter the grid in ${set.label}', (tester) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      await tester.ensureVisible(_key('SHP-04-category-bags'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(_key('SHP-04-category-bags'));
      await shop.settle();
      expect(find.text('Bags'), findsWidgets);
      await _scrollTo(tester, _key('SHP-04-grid-product-15'));
      expect(_key('SHP-04-grid-product-15'), findsOneWidget);
      expect(_key('SHP-04-grid-product-1'), findsNothing);
      // The favorite heart on a card changes the shop's state.
      await tester.tap(_key('SHP-04-grid-favorite-15'));
      await tester.pump();
      expect(shop.state.isFavorite(15), isTrue);
      if (set == CatalogSet.cupertino) expectNoMaterial();
      // Tapping the chip that is on goes back to everything.
      await _scrollTo(tester, _key('SHP-04-category-bags'), delta: -300);
      await tester.ensureVisible(_key('SHP-04-category-bags'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(_key('SHP-04-category-bags'));
      await shop.settle();
      await _scrollTo(tester, _key('SHP-04-grid-product-1'));
      expect(_key('SHP-04-grid-product-1'), findsOneWidget);
      await shop.close();
    });

    testWidgets('a grid card opens the details in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      await _scrollTo(tester, _key('SHP-04-grid-product-1'));
      await tester.tap(_key('SHP-04-grid-product-1'));
      await shop.settle();
      expect(shop.location, contains('/shop/home/details/1'));
      expect(shop.location, contains('from=home-grid'));
      await shop.close();
    });

    testWidgets('the shelf, the hero and the banner open in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      await tester.tap(_key('SHP-04-hero-0'));
      await shop.settle();
      expect(shop.location, endsWith('/shop/home/listing/dresses'));

      await shop.go('shop/home');
      await _scrollTo(tester, _key('SHP-04-new-product-1'));
      await tester.tap(_key('SHP-04-new-product-1'));
      await shop.settle();
      expect(shop.location, contains('from=home-shelf'));

      await shop.go('shop/home');
      await _scrollTo(tester, _key('SHP-04-banner'));
      await tester.tap(_key('SHP-04-banner'));
      await shop.settle();
      expect(shop.location, endsWith('/shop/home/listing/shirts'));
      await shop.close();
    });

    testWidgets('the carousel turns by a swipe only in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      final first = tester.getTopLeft(_key('SHP-04-hero-0'));
      await tester.pump(const Duration(seconds: 5));
      expect(tester.getTopLeft(_key('SHP-04-hero-0')), first);
      await tester.fling(_key('SHP-04-hero'), const Offset(-300, 0), 1000);
      await shop.settle();
      expect(_key('SHP-04-hero-1'), findsOneWidget);
      expect(tester.getTopLeft(_key('SHP-04-hero-1')).dx, lessThan(100));
      await shop.close();
    });

    testWidgets('search and bag buttons work in ${set.label}', (tester) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      await tester.tap(_key('SHP-04-search'));
      await shop.settle();
      expect(shop.location, contains('/shop/search'));
      await shop.go('shop/home');
      await tester.tap(_key('SHP-04-bag'));
      await shop.settle();
      expect(shop.location, contains('/shop/bag'));
      await shop.close();
    });

    for (final rtl in <bool>[false, true]) {
      testWidgets(
        'home fits 360 points ${rtl ? 'right to left' : 'left to right'} in '
        '${set.label}',
        (tester) async {
          final shop = await openShop(
            tester,
            set,
            'shop/home',
            session: ShopSession.signedIn,
          );
          tester.view.physicalSize = const Size(360, 800);
          tester
              .widget<SettingsScope>(find.byType(SettingsScope))
              .notifier!
              .direction = rtl
              ? DirectionChoice.rtl
              : DirectionChoice.ltr;
          await shop.settle();
          expect(_key('SHP-04'), findsOneWidget);
          await _scrollTo(tester, _key('SHP-04-grid-product-1'));
          expect(tester.takeException(), isNull);
          await shop.close();
        },
      );
    }
  }
}
