import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = _key(key);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

/// Drags the sheet up to its full height, so every store shows.
Future<void> _openSheet(WidgetTester tester) async {
  await tester.drag(_key('SHP-11-list'), const Offset(0, -500));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  for (final set in CatalogSet.values) {
    group('store locator in ${set.label}', () {
      testWidgets('shows the map and the sheet of stores', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile/stores',
          session: ShopSession.signedIn,
        );
        expect(tester.takeException(), isNull);
        expect(_key('SHP-11'), findsOneWidget);
        expect(_key('SHP-11-map'), findsOneWidget);
        expect(_key('SHP-11-sheet'), findsOneWidget);
        expect(find.text('Stores'), findsOneWidget);
        expect(find.text('6 stores near you'), findsOneWidget);
        expect(find.text('4 open now'), findsOneWidget);
        expect(_key('SHP-11-marker-harbour'), findsOneWidget);
        expect(_key('SHP-11-store-harbour'), findsOneWidget);
        expect(find.text('Open now · 10:00 to 20:00'), findsWidgets);
        expect(shop.screenName, 'shop/store-locator');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('the sheet stays over the map and opens to full height', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile/stores',
          session: ShopSession.signedIn,
        );
        final before = tester.getTopLeft(_key('SHP-11-sheet')).dy;
        await _openSheet(tester);
        final opened = tester.getTopLeft(_key('SHP-11-sheet')).dy;
        expect(opened, lessThan(before));
        expect(opened, lessThan(before - 200));
        // Dragged down, it comes back to its peek and no lower.
        await tester.drag(_key('SHP-11-list'), const Offset(0, 1200));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.getTopLeft(_key('SHP-11-sheet')).dy, closeTo(before, 1));
        expect(tester.takeException(), isNull);
        await shop.close();
      });

      testWidgets('without a maps app, directions say so', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile/stores',
          session: ShopSession.signedIn,
        );
        await _tap(tester, 'SHP-11-directions-harbour');
        // The plugin's answer comes from outside the test's clock.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(_key('SHOP-snackbar'), findsOneWidget);
        expect(find.text('No maps app on this phone.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await shop.close();
      });

      testWidgets('a marker and a row select a store; outside the checkout '
          'there is nothing to choose', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile/stores',
          session: ShopSession.signedIn,
        );
        await _tap(tester, 'SHP-11-marker-mill');
        expect(tester.takeException(), isNull);
        await _tap(tester, 'SHP-11-store-harbour');
        expect(_key('SHP-11-choose-harbour'), findsNothing);
        expect(shop.state.pickUpStoreId, isNull);
        await shop.close();
      });

      testWidgets('the checkout chooses an open store and goes back', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/bag/checkout/stores',
          session: ShopSession.signedIn,
        );
        expect(find.text('Choose a store'), findsOneWidget);
        // A tap on its marker selects a store.
        await _tap(tester, 'SHP-11-marker-harbour');
        await _openSheet(tester);
        expect(find.text('Pick up at Shop Harbour Street'), findsOneWidget);
        // A closed store cannot be chosen.
        await _tap(tester, 'SHP-11-store-riverside');
        expect(_key('SHP-11-choose-harbour'), findsNothing);
        expect(find.text('Closed today, choose another store'), findsOneWidget);
        await _tap(tester, 'SHP-11-choose-riverside');
        expect(shop.state.pickUpStoreId, isNull);
        expect(_key('SHP-11'), findsOneWidget);
        await _tap(tester, 'SHP-11-store-harbour');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await _tap(tester, 'SHP-11-choose-harbour');
        await shop.settle();
        expect(shop.state.pickUpStoreId, 'harbour');
        expect(_key('SHP-11'), findsNothing);
        expect(shop.location, endsWith('/shop/bag/checkout'));
        await shop.close();
      });

      for (final rtl in <bool>[false, true]) {
        testWidgets(
          'fits 360 points ${rtl ? 'right to left' : 'left to right'}',
          (tester) async {
            final shop = await openShop(
              tester,
              set,
              'shop/bag/checkout/stores',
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
            expect(_key('SHP-11'), findsOneWidget);
            await _openSheet(tester);
            await _tap(tester, 'SHP-11-store-station');
            expect(_key('SHP-11-choose-station'), findsOneWidget);
            expect(tester.takeException(), isNull);
            await shop.close();
          },
        );
      }
    });
  }
}
