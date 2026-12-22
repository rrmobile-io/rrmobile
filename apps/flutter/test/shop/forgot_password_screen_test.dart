import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/components/components.dart';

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
  await shop.tester.enterText(find.byKey(Key(key)), text);
  await shop.tester.pump();
  await shop.tester.pump(const Duration(milliseconds: 200));
}

bool _enabled(WidgetTester tester, String key) =>
    tester.widget<ShopPrimaryButton>(find.byKey(Key(key))).onPressed != null;

String _digit(WidgetTester tester, int index) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(Key('SHP-03-code-$index')),
        matching: find.byType(Text),
      ),
    )
    .last
    .data!;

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
    group('forgot password in ${set.label}', () {
      testWidgets('goes through every step to the success state', (
        tester,
      ) async {
        final shop = await openShop(tester, set, 'shop/forgot-password');
        expect(find.byKey(const Key('SHP-03')), findsOneWidget);
        expect(find.byKey(const Key('SHP-03-progress')), findsOneWidget);
        expect(shop.screenName, 'shop/forgot-password');
        if (set == CatalogSet.cupertino) expectNoMaterial();

        // The email.
        await _tap(shop, 'SHP-03-send');
        expect(find.text('Enter a valid email address'), findsOneWidget);
        await _type(shop, 'SHP-03-email', 'sam@example.com');
        expect(find.text('Enter a valid email address'), findsNothing);
        await _tap(shop, 'SHP-03-send');

        // The code, with its countdown.
        expect(find.text('Check your\ninbox.'), findsOneWidget);
        expect(
          find.textContaining('We sent a code to sam@example.com'),
          findsOneWidget,
        );
        String resend() => tester
            .widget<ShopTextButton>(find.byKey(const Key('SHP-03-resend')))
            .label;
        final before = resend();
        expect(before, startsWith('Resend in 0:'));
        expect(_enabled(tester, 'SHP-03-verify'), isFalse);
        await tester.pump(const Duration(seconds: 3));
        expect(resend(), isNot(before));
        expect(resend(), startsWith('Resend in 0:2'));
        await _type(shop, 'SHP-03-code', '12a3');
        expect(_digit(tester, 0), '1');
        expect(_digit(tester, 2), '3');
        expect(_digit(tester, 3), '');
        expect(_enabled(tester, 'SHP-03-verify'), isFalse);
        await _type(shop, 'SHP-03-code', '1234567');
        expect(_digit(tester, 5), '6');
        expect(_enabled(tester, 'SHP-03-verify'), isTrue);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await _tap(shop, 'SHP-03-verify');

        // The new password, always masked until the eye is on.
        expect(find.text('Set a new\npassword.'), findsOneWidget);
        await _type(shop, 'SHP-03-new-password', 'short');
        expect(find.text('5 characters'), findsOneWidget);
        expect(_enabled(tester, 'SHP-03-save'), isFalse);
        final field = find.byKey(const Key('SHP-03-new-password'));
        expect(tester.widget<EditableText>(field).obscureText, isTrue);
        await _tap(shop, 'SHP-03-password-toggle');
        expect(tester.widget<EditableText>(field).obscureText, isFalse);
        await _type(shop, 'SHP-03-new-password', 'long enough');
        expect(_enabled(tester, 'SHP-03-save'), isTrue);
        await _tap(shop, 'SHP-03-save');

        // The success state.
        expect(find.byKey(const Key('SHP-03-done')), findsOneWidget);
        expect(find.text('Password changed.'), findsOneWidget);
        expect(find.byKey(const Key('SHP-03-progress')), findsNothing);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await _tap(shop, 'SHP-03-back-to-login');
        expect(find.byKey(const Key('SHP-01')), findsOneWidget);
        expect(shop.location, '/${set.name}/shop/login');
        await shop.close();
      });

      testWidgets('the code step goes back to change the email', (
        tester,
      ) async {
        final shop = await openShop(tester, set, 'shop/forgot-password');
        await _type(shop, 'SHP-03-email', 'sam@example.com');
        await _tap(shop, 'SHP-03-send');
        await _tap(shop, 'SHP-03-change-email');
        expect(find.text('Forgot your\npassword?'), findsOneWidget);
        expect(find.text('sam@example.com'), findsOneWidget);
        await _tap(shop, 'SHP-03-back');
        expect(find.byKey(const Key('SHP-01')), findsOneWidget);
        await shop.close();
      });

      testWidgets('fits 360 points, both ways', (tester) async {
        final shop = await openShop(tester, set, 'shop/forgot-password');
        await _type(shop, 'SHP-03-email', 'sam@example.com');
        await _tap(shop, 'SHP-03-send');
        await _type(shop, 'SHP-03-code', '123');
        tester.view.physicalSize = const Size(360, 800);
        await shop.settle();
        final settings = SettingsScope.of(
          tester.element(find.byKey(const Key('SHP-03'))),
        );
        await _rightToLeft(shop, settings);
        expect(
          Directionality.of(tester.element(find.byKey(const Key('SHP-03')))),
          TextDirection.rtl,
        );
        // The code keeps its order and what was typed.
        expect(_digit(tester, 0), '1');
        expect(_digit(tester, 2), '3');
        settings.direction = DirectionChoice.ltr;
        await shop.settle();
        expect(tester.takeException(), isNull);
        await shop.close();
      });
    });
  }
}
