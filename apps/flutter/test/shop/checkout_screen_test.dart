import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(_key(key)).data!;

/// Brings a part into view and taps it.
Future<void> _tap(WidgetTester tester, String key) async {
  final finder = _key(key);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(_key(key), text);
  await tester.pump();
}

/// The button at the bottom: on to the next step, or the question before placing.
Future<void> _continue(WidgetTester tester) => _tap(tester, 'SHP-09-continue');

/// Answers the question with Place order and waits out the fake payment.
Future<void> _place(WidgetTester tester, ShopHarness shop) async {
  await _continue(tester);
  expect(_key('SHP-09-dialog'), findsOneWidget);
  if (shop.set == CatalogSet.cupertino) expectNoMaterial();
  await _tap(tester, 'SHP-09-confirm');
  expect(_key('SHP-09-placing'), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1300));
  await shop.settle();
}

void main() {
  for (final set in CatalogSet.values) {
    group('checkout in ${set.label}', () {
      testWidgets('builds on the address step', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/bag/checkout',
          session: ShopSession.signedIn,
        );
        expect(tester.takeException(), isNull);
        expect(_key('SHP-09'), findsOneWidget);
        expect(_key('SHP-09-steps'), findsOneWidget);
        expect(_key('SHP-09-address'), findsOneWidget);
        expect(find.text('Where should it go?'), findsOneWidget);
        expect(find.text('Continue to delivery'), findsOneWidget);
        expect(shop.screenName, 'shop/checkout');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('a signed-in customer places an order with the saved '
          'address and the test card', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/bag/checkout',
          session: ShopSession.signedIn,
        );
        await _tap(tester, 'SHP-09-saved-address');
        await _continue(tester);
        expect(_key('SHP-09-delivery'), findsOneWidget);
        // Standard delivery is free over $100: the bag holds $158.00.
        expect(find.text('Free'), findsWidgets);
        await _continue(tester);
        expect(_key('SHP-09-payment'), findsOneWidget);
        await _tap(tester, 'SHP-09-test-card');
        expect(
          _text(tester, 'SHP-09-card-preview-number'),
          '4242 4242 4242 4242',
        );
        await _continue(tester);
        expect(_key('SHP-09-review'), findsOneWidget);
        expect(find.text('Ship to'), findsOneWidget);
        expect(find.text('Robin Ashby'), findsOneWidget);
        expect(find.text('Card ending in 4242'), findsOneWidget);
        expect(find.text('Expires 12/34 · Robin Ashby'), findsOneWidget);
        expect(_text(tester, 'SHP-09-totals-total'), '\$158.00');
        expect(find.text('Place order · \$158.00'), findsOneWidget);

        await _place(tester, shop);
        expect(tester.takeException(), isNull);
        expect(_key('SHP-09-confirmation'), findsOneWidget);
        expect(_key('SHP-09-animation'), findsOneWidget);
        expect(find.text('Order placed'), findsOneWidget);
        expect(find.text('Thank you, Robin'), findsOneWidget);
        expect(
          _text(tester, 'SHP-09-order-number'),
          'Order RR-10501 is confirmed: 2 items, \$158.00.',
        );
        expect(shop.state.bag, isEmpty);
        expect(shop.state.orders.first.number, 'RR-10501');
        expect(_key('SHP-09-view-orders'), findsOneWidget);
        if (set == CatalogSet.cupertino) expectNoMaterial();

        await _tap(tester, 'SHP-09-continue-shopping');
        await shop.settle();
        expect(shop.location, endsWith('/shop/home'));
        // The bag tab is back at its first screen.
        await shop.go('shop/bag');
        expect(_key('SHP-09'), findsNothing);
        await shop.close();
      });

      testWidgets('a guest types everything, picks up at a store, and says '
          'Not yet once', (tester) async {
        final shop = await openShop(tester, set, 'shop/checkout');
        expect(shop.state.session, ShopSession.guest);
        expect(_key('SHP-09-saved-address'), findsNothing);

        // Nothing typed: the step does not go on, and says what is missing.
        await _continue(tester);
        expect(_key('SHP-09-address'), findsOneWidget);
        expect(_text(tester, 'SHP-09-address-name-error'), 'Required');
        expect(_text(tester, 'SHP-09-address-zip-error'), 'Required');

        await _type(tester, 'SHP-09-address-name', 'Sam Lee');
        expect(_key('SHP-09-address-name-error'), findsNothing);
        await _type(tester, 'SHP-09-address-street', '5 Elm Row');
        await _type(tester, 'SHP-09-address-city', 'Brightwater');
        await _type(tester, 'SHP-09-address-state', 'ca');
        await _type(tester, 'SHP-09-address-zip', '940');
        await _type(tester, 'SHP-09-address-phone', '+1 555 0100');
        await _continue(tester);
        expect(_key('SHP-09-address'), findsOneWidget);
        expect(
          _text(tester, 'SHP-09-address-zip-error'),
          set == CatalogSet.material ? 'Required' : 'Use 5 digits',
        );
        await _type(tester, 'SHP-09-address-zip', '94000');
        await _continue(tester);

        // Pick-up with no store does not go on.
        await _tap(tester, 'SHP-09-delivery-pickup');
        expect(_text(tester, 'SHP-09-store'), 'No store chosen yet');
        await _continue(tester);
        expect(_key('SHP-09-delivery'), findsOneWidget);

        // The store locator chooses the store and comes back.
        await _tap(tester, 'SHP-09-choose-store');
        await shop.settle();
        expect(_key('SHP-11'), findsOneWidget);
        expect(find.text('Choose a store'), findsOneWidget);
        await _tap(tester, 'SHP-11-store-harbour');
        await _tap(tester, 'SHP-11-choose-harbour');
        await shop.settle();
        expect(_key('SHP-11'), findsNothing);
        expect(shop.state.pickUpStoreId, 'harbour');
        expect(_text(tester, 'SHP-09-store'), 'Shop Harbour Street');
        expect(find.text('Change'), findsOneWidget);
        await _continue(tester);

        // The card: missing, then too short, then whole.
        expect(_key('SHP-09-payment'), findsOneWidget);
        await _continue(tester);
        expect(_text(tester, 'SHP-09-card-number-error'), 'Required');
        expect(_text(tester, 'SHP-09-card-name-error'), 'Required');
        await _type(tester, 'SHP-09-card-number', '42424242');
        await _continue(tester);
        expect(
          _text(tester, 'SHP-09-card-number-error'),
          'Enter all 16 digits.',
        );
        await _type(tester, 'SHP-09-card-number', '4000056655665556');
        await _type(tester, 'SHP-09-card-expiry', '1129');
        await _type(tester, 'SHP-09-card-cvv', '321');
        await _type(tester, 'SHP-09-card-name', 'Sam Lee');
        expect(
          _text(tester, 'SHP-09-card-preview-number'),
          '4000 0566 5566 5556',
        );
        await _tap(tester, 'SHP-09-card-save');
        await _continue(tester);

        expect(_key('SHP-09-review'), findsOneWidget);
        expect(find.text('Billing address'), findsOneWidget);
        expect(find.text('Brightwater, CA 94000'), findsOneWidget);
        expect(find.text('Pick up in store'), findsOneWidget);
        expect(find.text('Shop Harbour Street'), findsOneWidget);
        expect(find.text('Card ending in 5556'), findsOneWidget);
        expect(find.text('Expires 11/29 · Sam Lee'), findsOneWidget);

        // A finished step can be opened again, with what was typed kept.
        await _tap(tester, 'SHP-09-step-0');
        expect(_key('SHP-09-address'), findsOneWidget);
        expect(find.text('Sam Lee'), findsOneWidget);
        await _continue(tester);
        await _continue(tester);
        await _continue(tester);
        expect(_key('SHP-09-review'), findsOneWidget);

        // Not yet keeps the order.
        await _continue(tester);
        expect(_key('SHP-09-dialog'), findsOneWidget);
        await _tap(tester, 'SHP-09-not-yet');
        await shop.settle();
        expect(_key('SHP-09-dialog'), findsNothing);
        expect(shop.state.bag, isNotEmpty);

        await _place(tester, shop);
        expect(tester.takeException(), isNull);
        expect(find.text('Thank you'), findsOneWidget);
        expect(find.text('Keep the order number to track it.'), findsOneWidget);
        expect(_key('SHP-09-view-orders'), findsNothing);
        // A guest's order is not kept in the account.
        expect(shop.state.orders, isEmpty);
        expect(shop.state.lastOrder?.number, 'RR-10501');
        await shop.close();
      });

      testWidgets('the back button goes a step back', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/bag/checkout',
          session: ShopSession.signedIn,
        );
        await _tap(tester, 'SHP-09-saved-address');
        await _continue(tester);
        expect(_key('SHP-09-delivery'), findsOneWidget);
        await _tap(tester, 'SHP-09-back');
        expect(_key('SHP-09-address'), findsOneWidget);
        await _tap(tester, 'SHP-09-back');
        await shop.settle();
        expect(_key('SHP-09'), findsNothing);
        expect(shop.location, endsWith('/shop/bag'));
        await shop.close();
      });

      testWidgets('an empty bag has nothing to check out', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/bag/checkout',
          session: ShopSession.signedIn,
        );
        for (final line in shop.state.bag.toList()) {
          shop.state.removeFromBag(line.id);
        }
        await shop.settle();
        expect(find.text('Nothing to check out'), findsOneWidget);
        expect(find.text('Your bag is empty.'), findsOneWidget);
        expect(_key('SHP-09-continue'), findsNothing);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      for (final rtl in <bool>[false, true]) {
        testWidgets(
          'fits 360 points ${rtl ? 'right to left' : 'left to right'}',
          (tester) async {
            final shop = await openShop(
              tester,
              set,
              'shop/bag/checkout',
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
            expect(tester.takeException(), isNull);
            await _tap(tester, 'SHP-09-saved-address');
            await _continue(tester);
            await _tap(tester, 'SHP-09-delivery-pickup');
            expect(tester.takeException(), isNull);
            await _tap(tester, 'SHP-09-delivery-express');
            await _continue(tester);
            await _tap(tester, 'SHP-09-test-card');
            expect(tester.takeException(), isNull);
            await _continue(tester);
            expect(_key('SHP-09-review'), findsOneWidget);
            expect(tester.takeException(), isNull);
            await _place(tester, shop);
            expect(_key('SHP-09-confirmation'), findsOneWidget);
            expect(tester.takeException(), isNull);
            await shop.close();
          },
        );
      }
    });
  }
}
