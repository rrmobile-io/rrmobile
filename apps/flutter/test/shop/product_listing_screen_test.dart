import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

String _count(WidgetTester tester) =>
    tester.widget<Text>(_key('SHP-05-count')).data!;

Finder _scrollable() => find
    .descendant(of: _key('SHP-05-scroll'), matching: find.byType(Scrollable))
    .first;

void main() {
  for (final set in CatalogSet.values) {
    testWidgets('the listing builds in ${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/listing/dresses');
      expect(_key('SHP-05'), findsOneWidget);
      expect(find.text('Dresses'), findsOneWidget);
      expect(_count(tester), '9 items');
      expect(_key('SHP-05-grid'), findsOneWidget);
      expect(_key('SHP-05-product-1'), findsOneWidget);
      expect(shop.screenName, 'shop/listing');
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await shop.close();
    });

    testWidgets('every product, a page at a time, in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/listing');
      expect(find.text('All products'), findsOneWidget);
      expect(_count(tester), '24 items');
      // The ninth product comes with the second page, once the end is reached.
      expect(_key('SHP-05-product-9'), findsNothing);
      // The end of the first page shows the spinner, and the next page comes after it.
      await tester.drag(_scrollable(), const Offset(0, -3000));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(
        tester.state<ScrollableState>(_scrollable()).position.maxScrollExtent,
        greaterThan(1500),
      );
      // At the end of the third page everything is there, and the spinner is gone.
      for (var tries = 0; tries < 8; tries += 1) {
        await tester.drag(_scrollable(), const Offset(0, -3000));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        if (_key('SHP-05-product-24').evaluate().isNotEmpty) {
          break;
        }
      }
      expect(_key('SHP-05-product-24'), findsOneWidget);
      expect(_key('SHP-05-loading-more'), findsNothing);
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await shop.close();
    });

    testWidgets('chips filter, and clear an empty result, in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/listing');
      await tester.tap(_key('SHP-05-filter-sale'));
      await tester.pump();
      expect(_count(tester), '6 items');
      await tester.tap(_key('SHP-05-filter-under100'));
      await tester.pump();
      expect(_count(tester), '5 items');
      await tester.tap(_key('SHP-05-filter-new'));
      await tester.pump();
      expect(_count(tester), '0 items');
      expect(_key('SHP-05-empty'), findsOneWidget);
      expect(find.text('Nothing matches.'), findsOneWidget);
      await tester.tap(_key('SHP-05-clear'));
      await tester.pump();
      expect(_count(tester), '24 items');
      expect(_key('SHP-05-grid'), findsOneWidget);
      await shop.close();
    });

    testWidgets('the choices survive theme, text size and direction in '
        '${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/listing');
      await tester.tap(_key('SHP-05-filter-sale'));
      await tester.tap(_key('SHP-05-layout-list'));
      await shop.settle();
      final settings = tester
          .widget<SettingsScope>(find.byType(SettingsScope))
          .notifier!;
      settings
        ..theme = ThemeChoice.dark
        ..textScale = 1.3
        ..direction = DirectionChoice.rtl;
      await shop.settle();
      expect(_count(tester), '6 items');
      expect(_key('SHP-05-list'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await shop.close();
    });

    testWidgets('the sort choice orders and resets in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/listing');
      await tester.tap(_key('SHP-05-filter-sale'));
      await tester.pump();
      await tester.tap(_key('SHP-05-sort'));
      await shop.settle();
      expect(_key('SHP-05-sort-menu'), findsOneWidget);
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await tester.tap(_key('SHP-05-sort-pricelow'));
      await shop.settle();
      expect(_key('SHP-05-sort-menu'), findsNothing);
      expect(find.text('Price: low to high'), findsOneWidget);
      // The cheapest product on sale comes first: the earrings at $39.
      final first = tester.getTopLeft(_key('SHP-05-product-24'));
      final second = tester.getTopLeft(_key('SHP-05-product-20'));
      expect(first.dy, second.dy);
      expect(first.dx, lessThan(second.dx));

      await tester.tap(_key('SHP-05-sort'));
      await shop.settle();
      await tester.ensureVisible(_key('SHP-05-sort-reset'));
      await tester.pump();
      await tester.tap(_key('SHP-05-sort-reset'));
      await shop.settle();
      expect(find.text('Recommended'), findsOneWidget);
      expect(_count(tester), '24 items');
      await shop.close();
    });

    testWidgets('the list layout, hearts and details in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/listing/dresses');
      await tester.tap(_key('SHP-05-layout-list'));
      await shop.settle();
      expect(_key('SHP-05-list'), findsOneWidget);
      expect(_key('SHP-05-row-1'), findsOneWidget);
      await tester.tap(_key('SHP-05-favorite-1'));
      await tester.pump();
      expect(shop.state.isFavorite(1), isTrue);
      await tester.tap(_key('SHP-05-layout-grid'));
      await shop.settle();
      expect(_key('SHP-05-grid'), findsOneWidget);
      await tester.tap(_key('SHP-05-product-2'));
      await shop.settle();
      expect(shop.location, contains('/shop/home/listing/dresses/details/2'));
      expect(shop.location, contains('from=listing'));
      await shop.close();
    });

    testWidgets('the bag button shows the count in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(
        tester,
        set,
        'shop/listing',
        session: ShopSession.guest,
      );
      expect(
        find.descendant(of: _key('SHP-05-bag'), matching: find.text('2')),
        findsOneWidget,
      );
      await tester.tap(_key('SHP-05-bag'));
      await shop.settle();
      expect(shop.location, contains('/shop/bag'));
      await shop.close();
    });

    testWidgets('pull to refresh in ${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/listing');
      await tester.fling(_scrollable(), const Offset(0, 400), 1000);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final Type spinner = set == CatalogSet.material
          ? m.RefreshProgressIndicator
          : c.CupertinoActivityIndicator;
      expect(find.byType(spinner), findsWidgets);
      await tester.pump(const Duration(seconds: 2));
      await shop.settle();
      expect(_count(tester), '24 items');
      expect(tester.takeException(), isNull);
      await shop.close();
    });

    for (final rtl in <bool>[false, true]) {
      testWidgets(
        'the listing fits 360 points ${rtl ? 'right to left' : 'left to right'} '
        'in ${set.label}',
        (tester) async {
          final shop = await openShop(tester, set, 'shop/listing');
          tester.view.physicalSize = const Size(360, 800);
          tester
              .widget<SettingsScope>(find.byType(SettingsScope))
              .notifier!
              .direction = rtl
              ? DirectionChoice.rtl
              : DirectionChoice.ltr;
          await shop.settle();
          await tester.tap(_key('SHP-05-sort'));
          await shop.settle();
          await tester.tap(_key('SHP-05-sort-pricehigh'));
          await shop.settle();
          expect(find.text('Price: high to low'), findsOneWidget);
          await tester.tap(_key('SHP-05-layout-list'));
          await shop.settle();
          expect(_key('SHP-05-list'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await shop.close();
        },
      );
    }
  }
}
