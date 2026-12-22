import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

/// Opens the search, then the search by photo over it, as its camera button does.
Future<ShopHarness> _openPhotoSearch(
  WidgetTester tester,
  CatalogSet set,
) async {
  final shop = await openShop(tester, set, 'shop/search');
  await tester.tap(_key('SHP-06-photo'));
  await shop.settle();
  return shop;
}

/// Taps the camera's button and lets the camera plugin answer. Its answer comes over a
/// platform channel, which a test delivers only while real time passes; here there is no
/// plugin, so the answer is that there is none.
Future<void> _allowCamera(WidgetTester tester, ShopHarness shop) async {
  await tester.tap(_key('SHP-06-camera-allow'));
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await shop.settle();
}

void main() {
  for (final set in CatalogSet.values) {
    testWidgets('the photo search builds in ${set.label}', (tester) async {
      final shop = await _openPhotoSearch(tester, set);
      expect(_key('SHP-06-photo-screen'), findsOneWidget);
      expect(shop.location, endsWith('/shop/search/photo-search'));
      expect(shop.screenName, 'shop/photo-search');
      // The camera waits for its button: nothing asks for it when the screen opens.
      expect(_key('SHP-06-camera-permission'), findsOneWidget);
      expect(find.text('Search with your camera'), findsOneWidget);
      expect(_key('SHP-06-viewfinder'), findsNothing);
      expect(_key('SHP-tabs'), findsNothing);
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await shop.close();
    });

    testWidgets('no camera, and the pretend search, in ${set.label}', (
      tester,
    ) async {
      final shop = await _openPhotoSearch(tester, set);
      // A test has no camera plugin, so the camera says it is missing.
      await _allowCamera(tester, shop);
      expect(_key('SHP-06-no-camera'), findsOneWidget);
      expect(find.text('No camera'), findsOneWidget);
      expect(_key('SHP-06-shutter'), findsOneWidget);
      if (set == CatalogSet.cupertino) expectNoMaterial();

      await tester.tap(_key('SHP-06-shutter'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Looking for similar items…'), findsOneWidget);
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await tester.pump(const Duration(milliseconds: 1300));
      await shop.settle();
      // Back on the search, with what the photo "found".
      expect(_key('SHP-06-photo-screen'), findsNothing);
      expect(shop.location, endsWith('/shop/search'));
      expect(shop.state.photoSearchQuery, isNull);
      expect(
        tester.widget<Text>(_key('SHP-06-result-count')).data,
        endsWith('for “dress”'),
      );
      await shop.close();
    });

    testWidgets('the close button goes back in ${set.label}', (tester) async {
      final shop = await _openPhotoSearch(tester, set);
      await tester.tap(_key('SHP-06-photo-close'));
      await shop.settle();
      expect(shop.location, endsWith('/shop/search'));
      expect(_key('SHP-06-photo-screen'), findsNothing);
      await shop.close();
    });

    testWidgets('a link opens the photo search in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/photo-search');
      expect(_key('SHP-06-photo-screen'), findsOneWidget);
      await shop.close();
    });

    for (final rtl in <bool>[false, true]) {
      testWidgets('the photo search fits 360 points '
          '${rtl ? 'right to left' : 'left to right'} in ${set.label}', (
        tester,
      ) async {
        final shop = await _openPhotoSearch(tester, set);
        tester.view.physicalSize = const Size(360, 640);
        tester
            .widget<SettingsScope>(find.byType(SettingsScope))
            .notifier!
            .direction = rtl
            ? DirectionChoice.rtl
            : DirectionChoice.ltr;
        await shop.settle();
        await _allowCamera(tester, shop);
        expect(_key('SHP-06-no-camera'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await shop.close();
      });
    }
  }
}
