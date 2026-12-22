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

/// Opens the date of birth and takes the date it opens on, 1 January 2000.
Future<void> _pickDate(ShopHarness shop, CatalogSet set) async {
  await _tap(shop, 'SHP-02-birth-date');
  expect(find.byKey(const Key('SHP-02-date-picker')), findsOneWidget);
  switch (set) {
    case CatalogSet.material:
      await shop.tester.tap(find.text('OK'));
    case CatalogSet.cupertino:
      expect(find.byKey(const Key('SHP-02-date-sheet')), findsOneWidget);
      expectNoMaterial();
      await shop.tester.tap(find.byKey(const Key('SHP-02-date-picker-ok')));
  }
  await shop.settle();
  expect(find.byKey(const Key('SHP-02-date-picker')), findsNothing);
}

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
    group('sign-up in ${set.label}', () {
      testWidgets('shows the form', (tester) async {
        final shop = await openShop(tester, set, 'shop/sign-up');
        expect(find.byKey(const Key('SHP-02')), findsOneWidget);
        expect(find.text('Create your\naccount.'), findsOneWidget);
        for (final part in <String>[
          'SHP-02-name',
          'SHP-02-email',
          'SHP-02-password',
          'SHP-02-password-toggle',
          'SHP-02-strength',
          'SHP-02-confirm',
          'SHP-02-birth-date',
          'SHP-02-notes',
          'SHP-02-agree-all',
          'SHP-02-terms',
          'SHP-02-news',
          'SHP-02-club',
          'SHP-02-submit',
        ]) {
          expect(
            find.byKey(Key(part), skipOffstage: false),
            findsOneWidget,
            reason: part,
          );
        }
        expect(shop.screenName, 'shop/sign-up');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('shows the errors, then makes the account', (tester) async {
        final shop = await openShop(tester, set, 'shop/sign-up');
        await _tap(shop, 'SHP-02-submit');
        for (final error in <String>[
          'Enter your name',
          'Enter a valid email address',
          'Use at least 8 characters',
          'Choose your date of birth',
          'Accept the terms to continue',
        ]) {
          expect(
            find.text(error, skipOffstage: false),
            findsOneWidget,
            reason: error,
          );
        }
        expect(shop.state.session, ShopSession.none);

        await _type(shop, 'SHP-02-name', 'Sam Lee');
        expect(find.text('Enter your name'), findsNothing);
        await _type(shop, 'SHP-02-email', 'sam@example.com');
        await _type(shop, 'SHP-02-password', 'abc');
        expect(find.text('Weak'), findsOneWidget);
        await _type(shop, 'SHP-02-password', 'Secret12!');
        expect(find.text('Strong'), findsOneWidget);
        expect(find.text('Use at least 8 characters'), findsNothing);
        await _type(shop, 'SHP-02-confirm', 'Secret12');
        expect(find.text('The passwords do not match'), findsOneWidget);
        await _type(shop, 'SHP-02-confirm', 'Secret12!');
        expect(find.text('The passwords do not match'), findsNothing);

        await _pickDate(shop, set);
        expect(find.text('1 January 2000'), findsOneWidget);
        expect(find.text('Choose your date of birth'), findsNothing);

        await _type(shop, 'SHP-02-notes', 'Soft colours');
        expect(find.text('12 / 160'), findsOneWidget);

        await _tap(shop, 'SHP-02-terms-row');
        expect(find.text('Accept the terms to continue'), findsNothing);
        expect(
          tester
              .widget<ShopCheckbox>(
                find.ancestor(
                  of: find.byKey(const Key('SHP-02-agree-all')),
                  matching: find.byType(ShopCheckbox),
                ),
              )
              .value,
          isNull,
        );
        await _tap(shop, 'SHP-02-agree-all-row');
        expect(
          tester
              .widget<ShopCheckbox>(
                find.ancestor(
                  of: find.byKey(const Key('SHP-02-news')),
                  matching: find.byType(ShopCheckbox),
                ),
              )
              .value,
          isTrue,
        );
        if (set == CatalogSet.cupertino) expectNoMaterial();

        final submit = find.byKey(const Key('SHP-02-submit'));
        await tester.ensureVisible(submit);
        await tester.pump();
        await tester.tap(submit);
        await tester.pump();
        expect(find.byType(ShopLoadingIndicator), findsOneWidget);
        expect(shop.state.session, ShopSession.none);
        await tester.pump(const Duration(milliseconds: 1300));
        await shop.settle();
        expect(shop.state.session, ShopSession.signedIn);
        expect(shop.location, '/${set.name}/shop/home');
        await shop.close();
      });

      testWidgets('the date picker can be cancelled', (tester) async {
        final shop = await openShop(tester, set, 'shop/sign-up');
        await _tap(shop, 'SHP-02-birth-date');
        switch (set) {
          case CatalogSet.material:
            await tester.tap(find.text('Cancel'));
          case CatalogSet.cupertino:
            expectNoMaterial();
            await tester.tap(
              find.byKey(const Key('SHP-02-date-picker-cancel')),
            );
        }
        await shop.settle();
        expect(find.text('Choose a date'), findsOneWidget);
        await shop.close();
      });

      testWidgets('Back goes to the login', (tester) async {
        final shop = await openShop(tester, set, 'shop/sign-up');
        await _tap(shop, 'SHP-02-back');
        expect(find.byKey(const Key('SHP-01')), findsOneWidget);
        await shop.close();
      });

      testWidgets('fits 360 points, both ways', (tester) async {
        final shop = await openShop(tester, set, 'shop/sign-up');
        await _type(shop, 'SHP-02-name', 'Sam Lee');
        tester.view.physicalSize = const Size(360, 800);
        await shop.settle();
        await _tap(shop, 'SHP-02-submit');
        final settings = SettingsScope.of(
          tester.element(find.byKey(const Key('SHP-02'))),
        );
        await _rightToLeft(shop, settings);
        expect(
          Directionality.of(tester.element(find.byKey(const Key('SHP-02')))),
          TextDirection.rtl,
        );
        expect(find.byKey(const Key('SHP-02')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('SHP-02-club')));
        await tester.pump();
        settings.direction = DirectionChoice.ltr;
        await shop.settle();
        expect(find.text('Sam Lee', skipOffstage: false), findsOneWidget);
        expect(tester.takeException(), isNull);
        await shop.close();
      });
    });
  }
}
