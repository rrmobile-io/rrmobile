import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';
import 'package:rrmobile_demo/shop/details/size_guide_screen.dart';
import 'package:rrmobile_demo/shop/shop_routes.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

/// Scrolls the details page until [finder] shows.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find
        .descendant(of: _key('SHP-07'), matching: find.byType(Scrollable))
        .last,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

/// The number the quantity stepper shows.
String _quantity(WidgetTester tester) => tester
    .widget<Text>(
      find
          .descendant(
            of: _key('SHP-07-quantity-value'),
            matching: find.byType(Text),
          )
          .last,
    )
    .data!;

void main() {
  for (final set in CatalogSet.values) {
    group('details in ${set.label}', () {
      testWidgets('builds with every part', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/7',
          session: ShopSession.signedIn,
        );
        expect(tester.takeException(), isNull);
        expect(_key('SHP-07'), findsOneWidget);
        expect(_key('SHP-07-photos'), findsOneWidget);
        expect(_key('SHP-07-photo-0'), findsOneWidget);
        expect(_key('SHP-07-photo-dots'), findsOneWidget);
        expect(_key('SHP-07-bottom-bar'), findsOneWidget);
        expect(_key('SHP-07-favorite'), findsOneWidget);
        expect(_key('SHP-07-bag'), findsOneWidget);
        expect(find.text('Scarlet Corset Gown'), findsWidgets);
        expect(find.text('\$219.00'), findsWidgets);
        // The first photo carries the tag the listing's photo grows from.
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Hero && widget.tag == productHeroTag(7, 'link'),
          ),
          findsOneWidget,
        );
        await _scrollTo(tester, _key('SHP-07-video'));
        // A test has no video player, so the box says so.
        expect(_key('SHP-07-video-note'), findsOneWidget);
        await _scrollTo(tester, _key('SHP-07-reviews'));
        expect(find.text('Better than the photos'), findsOneWidget);
        await _scrollTo(tester, _key('SHP-07-related'));
        expect(_key('SHP-07-related-product-1'), findsOneWidget);
        expect(shop.screenName, 'shop/details');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.close();
      });

      testWidgets('asks for a size, then adds to the bag with Undo', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/7',
          session: ShopSession.signedIn,
        );
        final before = shop.state.bagCount;
        await tester.tap(_key('SHP-07-add'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Choose a size first.'), findsOneWidget);
        expect(shop.state.bagCount, before);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await tester.pump(const Duration(seconds: 3));

        await _scrollTo(tester, _key('SHP-07-size-M'));
        await tester.tap(_key('SHP-07-size-M'));
        await tester.pump();
        await tester.tap(_key('SHP-07-quantity-plus'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(_quantity(tester), '2');
        expect(find.text('\$438.00'), findsOneWidget);
        await tester.tap(_key('SHP-07-add'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(shop.state.bagCount, before + 2);
        expect(
          find.text('Added 2 × Scarlet Corset Gown (M) to your bag.'),
          findsOneWidget,
        );
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await shop.settle();
        await tester.tap(_key('SHOP-snackbar-action'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(shop.state.bagCount, before);
        await shop.close();
      });

      testWidgets('a product with one size adds at once, and the bag counts', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/15',
          session: ShopSession.signedIn,
        );
        final before = shop.state.bagCount;
        await tester.tap(_key('SHP-07-add'));
        await tester.pump();
        expect(shop.state.bagCount, before + 1);
        expect(shop.state.bag.last.size, 'One size');
        // The bag button opens the bag tab.
        await tester.tap(_key('SHP-07-bag'));
        await shop.settle();
        expect(shop.location, contains('/shop/bag'));
        await shop.close();
      });

      testWidgets('picks a colour, keeps the quantity in bounds', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/3',
          session: ShopSession.signedIn,
        );
        await _scrollTo(tester, _key('SHP-07-color-1'));
        expect(find.text('Colour: Oat'), findsOneWidget);
        await tester.tap(_key('SHP-07-color-1'));
        await tester.pump();
        expect(find.text('Colour: Ink'), findsOneWidget);
        await _scrollTo(tester, _key('SHP-07-quantity-minus'));
        await tester.tap(_key('SHP-07-quantity-minus'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(_quantity(tester), '1');
        for (var i = 0; i < 12; i += 1) {
          await tester.tap(_key('SHP-07-quantity-plus'));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(_quantity(tester), '${ShopState.maxQuantity}');
        await tester.ensureVisible(_key('SHP-07-size-L'));
        await tester.pump();
        await tester.tap(_key('SHP-07-size-L'));
        await tester.pump();
        await tester.tap(_key('SHP-07-add'));
        await tester.pump();
        final line = shop.state.bag.last;
        expect(line.productNumber, 3);
        expect(line.color, 'Ink');
        expect(line.size, 'L');
        await shop.close();
      });

      testWidgets('the care notes open and close', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/1',
          session: ShopSession.signedIn,
        );
        await _scrollTo(tester, _key('SHP-07-description-toggle'));
        expect(_key('SHP-07-description'), findsOneWidget);
        await tester.tap(find.text('Details and care'));
        await shop.settle();
        expect(find.text('• Do not tumble dry'), findsOneWidget);
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await tester.tap(find.text('Details and care'));
        await shop.settle();
        expect(find.text('• Do not tumble dry'), findsNothing);
        await shop.close();
      });

      testWidgets('the photos turn and a double tap resets a zoom', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/1',
          session: ShopSession.signedIn,
        );
        await tester.fling(_key('SHP-07-photos'), const Offset(-300, 0), 1000);
        await shop.settle();
        expect(_key('SHP-07-photo-1'), findsOneWidget);
        expect(tester.getTopLeft(_key('SHP-07-photo-1')).dx, lessThan(50));
        // A pinch with two fingers zooms the photo, and a double tap puts it back.
        final center = tester.getCenter(_key('SHP-07-photo-1'));
        final one = await tester.startGesture(center - const Offset(20, 0));
        final two = await tester.startGesture(
          center + const Offset(20, 0),
          pointer: 7,
        );
        await tester.pump();
        for (var step = 1; step <= 5; step += 1) {
          await one.moveBy(const Offset(-15, 0));
          await two.moveBy(const Offset(15, 0));
          await tester.pump();
        }
        await one.up();
        await two.up();
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.tap(_key('SHP-07-photo-1'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(_key('SHP-07-photo-1'));
        await shop.settle();
        expect(tester.takeException(), isNull);
        await shop.close();
      });

      testWidgets('related products open another details screen', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/7',
          session: ShopSession.signedIn,
        );
        await _scrollTo(tester, _key('SHP-07-related-product-1'));
        await tester.tap(_key('SHP-07-related-product-1'));
        await shop.settle();
        expect(shop.location, contains('/details/1'));
        expect(shop.location, contains('from=details-related'));
        expect(find.text('Polka Bloom Dress'), findsWidgets);
        await shop.close();
      });

      testWidgets('the size guide opens and closes', (tester) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/1',
          session: ShopSession.signedIn,
        );
        await _scrollTo(tester, _key('SHP-07-size-guide-open'));
        await tester.tap(_key('SHP-07-size-guide-open'));
        await shop.settle();
        expect(find.byType(SizeGuideScreen), findsOneWidget);
        expect(shop.location, endsWith('/size-guide'));
        expect(shop.screenName, 'shop/details');
        if (set == CatalogSet.cupertino) expectNoMaterial();
        await tester.tap(_key('SHP-07-size-guide-close'));
        await shop.settle();
        expect(find.byType(SizeGuideScreen), findsNothing);
        await shop.close();
      });

      testWidgets('keeps its choices through theme, text size and direction', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop/details/3',
          session: ShopSession.signedIn,
        );
        await _scrollTo(tester, _key('SHP-07-quantity-plus'));
        await tester.ensureVisible(_key('SHP-07-color-1'));
        await tester.pump();
        await tester.tap(_key('SHP-07-color-1'));
        await tester.ensureVisible(_key('SHP-07-size-S'));
        await tester.pump();
        await tester.tap(_key('SHP-07-size-S'));
        await tester.ensureVisible(_key('SHP-07-quantity-plus'));
        await tester.pump();
        await tester.tap(_key('SHP-07-quantity-plus'));
        await tester.pump(const Duration(milliseconds: 300));
        final settings = tester
            .widget<SettingsScope>(find.byType(SettingsScope))
            .notifier!;
        settings
          ..theme = ThemeChoice.dark
          ..textScale = 1.3
          ..direction = DirectionChoice.rtl;
        await shop.settle();
        expect(tester.takeException(), isNull);
        expect(find.text('Colour: Ink'), findsOneWidget);
        expect(_quantity(tester), '2');
        await tester.tap(_key('SHP-07-add'));
        await tester.pump();
        final line = shop.state.bag.last;
        expect(line.color, 'Ink');
        expect(line.size, 'S');
        expect(line.quantity, 2);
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
              'shop/details/2',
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
            expect(_key('SHP-07'), findsOneWidget);
            await _scrollTo(tester, _key('SHP-07-related'));
            expect(tester.takeException(), isNull);
            await shop.close();
          },
        );
      }
    });
  }
}
