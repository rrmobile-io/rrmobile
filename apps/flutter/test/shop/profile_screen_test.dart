import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

/// Scrolls the profile's list until a part shows.
Future<void> _reveal(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(
    find.byKey(Key(key)),
    200,
    scrollable: find
        .descendant(
          of: find.byKey(const Key('SHP-10-list')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump();
}

Future<void> _tap(ShopHarness shop, String key) async {
  await _reveal(shop.tester, key);
  await shop.tester.tap(find.byKey(Key(key)));
  await shop.settle();
}

Future<bool> _switchValue(
  WidgetTester tester,
  CatalogSet set,
  String key,
) async {
  await _reveal(tester, key);
  final finder = find.byKey(Key(key));
  return switch (set) {
    CatalogSet.material => tester.widget<m.SwitchListTile>(finder).value,
    CatalogSet.cupertino => tester.widget<c.CupertinoSwitch>(finder).value,
  };
}

AppSettings _settings(WidgetTester tester) =>
    SettingsScope.of(tester.element(find.byKey(const Key('SHP-10'))));

/// Turns the layout right to left: the app's setting, and an Arabic locale for the screens
/// under the app's compatibility bridge, which take their direction from the locale.
Future<void> _rightToLeft(ShopHarness shop, AppSettings settings) async {
  shop.tester.platformDispatcher.localeTestValue = const Locale('ar');
  shop.tester.platformDispatcher.localesTestValue = const <Locale>[
    Locale('ar'),
  ];
  addTearDown(shop.tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(shop.tester.platformDispatcher.clearLocalesTestValue);
  settings.direction = DirectionChoice.rtl;
  await shop.settle();
}

void main() {
  for (final set in CatalogSet.values) {
    group('profile in ${set.label}', () {
      testWidgets('shows the customer, details and orders', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.signedIn,
        );
        expect(find.byKey(const Key('SHP-10')), findsOneWidget);
        expect(find.byKey(const Key('SHP-10-header')), findsOneWidget);
        expect(find.byKey(const Key('SHP-10-guest')), findsNothing);
        expect(find.text('Member since 2023'), findsOneWidget);
        expect(shop.screenName, 'shop/profile');
        for (final part in <String>[
          'SHP-10-detail-full-name',
          'SHP-10-detail-email',
          'SHP-10-detail-phone',
          'SHP-10-detail-date-of-birth',
          'SHP-10-detail-address',
          'SHP-10-detail-password',
          'SHP-10-order-RR-10482',
          'SHP-10-order-RR-10377',
          'SHP-10-order-RR-10251',
          'SHP-10-wishlist',
          'SHP-10-dark',
          'SHP-10-language',
          'SHP-10-notify-orders',
          'SHP-10-notify-new',
          'SHP-10-notify-offers',
          'SHP-10-stores',
          'SHP-10-logout',
        ]) {
          await _reveal(tester, part);
          expect(find.byKey(Key(part)), findsOneWidget, reason: part);
          if (part == 'SHP-10-wishlist') {
            expect(find.text('0 saved items'), findsOneWidget);
          }
        }
        expect(find.text('robin.ashby@example.com'), findsWidgets);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('a new order and the wishlist show', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.signedIn,
        );
        shop.state.toggleFavorite(7);
        final order = shop.state.placeOrder(5000);
        await shop.settle();
        await _reveal(tester, 'SHP-10-order-${order.number}');
        expect(find.text('Processing'.toUpperCase()), findsOneWidget);
        await _reveal(tester, 'SHP-10-wishlist');
        expect(find.text('1 saved item'), findsOneWidget);
        await shop.close();
      });

      testWidgets('the switches, the theme and the language', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.signedIn,
        );
        expect(await _switchValue(tester, set, 'SHP-10-notify-orders'), isTrue);
        expect(await _switchValue(tester, set, 'SHP-10-notify-new'), isFalse);
        await _tap(shop, 'SHP-10-notify-new');
        expect(await _switchValue(tester, set, 'SHP-10-notify-new'), isTrue);
        await _tap(shop, 'SHP-10-notify-offers');
        expect(await _switchValue(tester, set, 'SHP-10-notify-offers'), isTrue);

        expect(find.text('Following the phone'), findsOneWidget);
        await _tap(shop, 'SHP-10-dark');
        expect(_settings(tester).theme, ThemeChoice.dark);
        expect(await _switchValue(tester, set, 'SHP-10-dark'), isTrue);
        // The page's own switches stay as they were after the theme changed.
        expect(await _switchValue(tester, set, 'SHP-10-notify-new'), isTrue);

        await _tap(shop, 'SHP-10-language');
        switch (set) {
          case CatalogSet.material:
            await tester.tap(find.byKey(const Key('SHP-10-language-ar')).last);
            await shop.settle();
          case CatalogSet.cupertino:
            expect(
              find.byKey(const Key('SHP-10-language-sheet')),
              findsOneWidget,
            );
            expectNoMaterial();
            await tester.drag(
              find.byKey(const Key('SHP-10-language-picker')),
              const Offset(0, -40),
            );
            await shop.settle();
            await tester.tap(find.byKey(const Key('SHP-10-language-done')));
            await shop.settle();
            expect(
              find.byKey(const Key('SHP-10-language-sheet')),
              findsNothing,
            );
        }
        expect(_settings(tester).direction, DirectionChoice.rtl);
        if (set == CatalogSet.cupertino) {
          expect(
            find.descendant(
              of: find.byKey(const Key('SHP-10-language')),
              matching: find.text('العربية'),
            ),
            findsOneWidget,
          );
        }
        expect(await _switchValue(tester, set, 'SHP-10-notify-new'), isTrue);
        await shop.close();
      });

      testWidgets('asks before logging out', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.signedIn,
        );
        await _tap(shop, 'SHP-10-logout');
        expect(find.byKey(const Key('SHP-10-logout-dialog')), findsOneWidget);
        expect(find.text('Log out?'), findsOneWidget);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await tester.tap(find.byKey(const Key('SHP-10-logout-cancel')));
        await shop.settle();
        expect(find.byKey(const Key('SHP-10-logout-dialog')), findsNothing);
        expect(shop.state.session, ShopSession.signedIn);

        await _tap(shop, 'SHP-10-logout');
        await tester.tap(find.byKey(const Key('SHP-10-logout-confirm')));
        await shop.settle();
        expect(shop.state.session, ShopSession.none);
        expect(shop.location, '/${set.name}/shop/login');
        expect(find.byKey(const Key('SHP-01')), findsOneWidget);
        await shop.close();
      });

      testWidgets('a guest sees Log in and no account', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.guest,
        );
        expect(find.byKey(const Key('SHP-10-guest')), findsOneWidget);
        expect(find.byKey(const Key('SHP-10-details')), findsNothing);
        expect(find.byKey(const Key('SHP-10-order-RR-10482')), findsNothing);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await _reveal(tester, 'SHP-10-stores');
        expect(find.byKey(const Key('SHP-10-logout')), findsNothing);
        await tester.scrollUntilVisible(
          find.byKey(const Key('SHP-10-login')),
          -200,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('SHP-10-list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.byKey(const Key('SHP-10-login')));
        await shop.settle();
        expect(shop.location, '/${set.name}/shop/login');
        await shop.close();
      });

      testWidgets('opens the store locator', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.signedIn,
        );
        await _tap(shop, 'SHP-10-stores');
        expect(shop.location, '/${set.name}/shop/profile/stores');
        await shop.close();
      });

      testWidgets('fits 360 points, both ways', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/profile',
          session: ShopSession.signedIn,
        );
        tester.view.physicalSize = const Size(360, 800);
        await shop.settle();
        await _rightToLeft(shop, _settings(tester));
        expect(
          Directionality.of(tester.element(find.byKey(const Key('SHP-10')))),
          TextDirection.rtl,
        );
        await _reveal(tester, 'SHP-10-logout');
        _settings(tester).direction = DirectionChoice.ltr;
        await shop.settle();
        expect(tester.takeException(), isNull);
        await shop.close();
      });
    });
  }
}
