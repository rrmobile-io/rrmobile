import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';
import 'package:rrmobile_demo/shop/details/product_details_screen.dart';
import 'package:rrmobile_demo/shop/details/size_guide_screen.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

void main() {
  for (final set in CatalogSet.values) {
    group('size guide in ${set.label}', () {
      testWidgets('opens from a link and says it has no web view here', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/home/details/7/size-guide',
          session: ShopSession.signedIn,
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(SizeGuideScreen), findsOneWidget);
        expect(_key('SHP-07-size-guide'), findsOneWidget);
        expect(find.text('Size guide'), findsWidgets);
        // A test has no web view, so a plain box says so.
        expect(_key('SHP-07-size-guide-note'), findsOneWidget);
        expect(_key('SHP-07-size-guide-web'), findsNothing);
        expect(shop.screenName, 'shop/details');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('close goes back to the details', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/home/details/7/size-guide',
          session: ShopSession.signedIn,
        );
        await tester.tap(_key('SHP-07-size-guide-close'));
        await shop.settle();
        expect(find.byType(SizeGuideScreen), findsNothing);
        expect(find.byType(ProductDetailsScreen), findsOneWidget);
        expect(shop.location, endsWith('/shop/home/details/7'));
        await shop.close();
      });

      testWidgets('survives a change of theme', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/home/details/7/size-guide',
          session: ShopSession.signedIn,
        );
        final settings = tester
            .widget<SettingsScope>(find.byType(SettingsScope))
            .notifier!;
        settings.theme = settings.theme == ThemeChoice.dark
            ? ThemeChoice.light
            : ThemeChoice.dark;
        await shop.settle();
        expect(tester.takeException(), isNull);
        expect(_key('SHP-07-size-guide'), findsOneWidget);
        await shop.close();
      });

      for (final rtl in <bool>[false, true]) {
        testWidgets(
          'fits 360 points ${rtl ? 'right to left' : 'left to right'}',
          (tester) async {
            final shop = await openShop(
              tester,
              set,
              'shop/home/details/7/size-guide',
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
            expect(_key('SHP-07-size-guide'), findsOneWidget);
            expect(tester.takeException(), isNull);
            await shop.close();
          },
        );
      }
    });
  }
}
