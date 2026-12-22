import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/components/components.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

/// Brings a part into view and taps it.
Future<void> _tap(ShopHarness shop, String key) async {
  final finder = find.byKey(Key(key));
  await shop.tester.ensureVisible(finder);
  await shop.tester.pump();
  await shop.tester.tap(finder);
  await shop.settle();
}

Future<void> _type(ShopHarness shop, String key, String text) async {
  final finder = find.byKey(Key(key));
  await shop.tester.ensureVisible(finder);
  await shop.tester.enterText(finder, text);
  await shop.tester.pump();
}

bool _obscured(WidgetTester tester, String key) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(EditableText),
      ),
    )
    .obscureText;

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
    group('login in ${set.label}', () {
      testWidgets('shows the form', (tester) async {
        final shop = await openShop(tester, set, 'shop/login');
        expect(find.byKey(const Key('SHP-01')), findsOneWidget);
        expect(find.text('Welcome\nback.'), findsOneWidget);
        for (final part in <String>[
          'SHP-01-back',
          'SHP-01-email',
          'SHP-01-password',
          'SHP-01-password-toggle',
          'SHP-01-remember',
          'SHP-01-forgot',
          'SHP-01-submit',
          'SHP-01-guest',
          'SHP-01-sign-up',
        ]) {
          expect(find.byKey(Key(part)), findsOneWidget, reason: part);
        }
        expect(shop.screenName, 'shop/login');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('checks the fields, then logs in', (tester) async {
        final shop = await openShop(tester, set, 'shop/login');
        await _tap(shop, 'SHP-01-submit');
        expect(find.text('Enter a valid email address'), findsOneWidget);
        expect(find.text('Use at least 6 characters'), findsOneWidget);
        expect(shop.state.session, ShopSession.none);

        await _type(shop, 'SHP-01-email', 'sam@example.com');
        expect(find.text('Enter a valid email address'), findsNothing);
        await _type(shop, 'SHP-01-password', 'abc');
        await _tap(shop, 'SHP-01-submit');
        expect(find.text('Use at least 6 characters'), findsOneWidget);

        await _type(shop, 'SHP-01-password', 'abcdef1');
        expect(_obscured(tester, 'SHP-01-password'), isTrue);
        await _tap(shop, 'SHP-01-password-toggle');
        expect(_obscured(tester, 'SHP-01-password'), isFalse);
        await _tap(shop, 'SHP-01-password-toggle');
        expect(_obscured(tester, 'SHP-01-password'), isTrue);

        await tester.tap(find.byKey(const Key('SHP-01-submit')));
        await tester.pump();
        // The same wait as the other apps, with the button's spinner.
        expect(shop.state.session, ShopSession.none);
        expect(find.byType(ShopLoadingIndicator), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        await shop.settle();
        expect(shop.state.session, ShopSession.signedIn);
        expect(shop.location, '/${set.name}/shop/home');
        await shop.close();
      });

      testWidgets('remember me and continue as a guest', (tester) async {
        final shop = await openShop(tester, set, 'shop/login');
        await _tap(shop, 'SHP-01-remember-row');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await _tap(shop, 'SHP-01-guest');
        expect(shop.state.session, ShopSession.guest);
        expect(shop.location, '/${set.name}/shop/home');
        await shop.close();
      });

      testWidgets('opens sign-up and forgot password', (tester) async {
        final shop = await openShop(tester, set, 'shop/login');
        await _tap(shop, 'SHP-01-sign-up');
        expect(find.byKey(const Key('SHP-02')), findsOneWidget);
        await shop.go('shop/login');
        await _tap(shop, 'SHP-01-forgot');
        expect(find.byKey(const Key('SHP-03')), findsOneWidget);
        await shop.close();
      });

      testWidgets('fits 360 points, both ways', (tester) async {
        final shop = await openShop(tester, set, 'shop/login');
        await _type(shop, 'SHP-01-email', 'sam@example.com');
        tester.view.physicalSize = const Size(360, 800);
        await shop.settle();
        final settings = SettingsScope.of(
          tester.element(find.byKey(const Key('SHP-01'))),
        );
        await _rightToLeft(shop, settings);
        expect(find.byKey(const Key('SHP-01')), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byKey(const Key('SHP-01')))),
          TextDirection.rtl,
        );
        // What was typed stays when the direction changes.
        expect(find.text('sam@example.com'), findsOneWidget);
        settings.direction = DirectionChoice.ltr;
        await shop.settle();
        expect(tester.takeException(), isNull);
        await shop.close();
      });
    });
  }
}
