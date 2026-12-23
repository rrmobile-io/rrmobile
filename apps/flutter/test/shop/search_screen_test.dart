import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/settings/app_settings.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

String _title(WidgetTester tester) =>
    tester.widget<Text>(_key('SHP-06-result-count')).data!;

/// Opens the search field: the view of the search anchor, or the focus of the Cupertino
/// field.
Future<void> _openField(WidgetTester tester, ShopHarness shop) async {
  await tester.tap(_key('SHP-06-search-field'));
  await shop.settle();
}

/// The field that takes the typing while the search is open.
Finder _typingField(CatalogSet set) => switch (set) {
  CatalogSet.material => find.byType(m.TextField).last,
  CatalogSet.cupertino => find.descendant(
    of: _key('SHP-06-search-field'),
    matching: find.byType(EditableText),
  ),
};

Future<void> _type(
  WidgetTester tester,
  ShopHarness shop,
  CatalogSet set,
  String text,
) async {
  await tester.enterText(_typingField(set), text);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _pressSearch(WidgetTester tester, ShopHarness shop) async {
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await shop.settle();
}

/// Taps a part of the filter sheet, scrolling the sheet to it first: at half height the
/// sheet builds only what it shows.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find
        .descendant(
          of: _key('SHP-06-filter-sheet'),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final set in CatalogSet.values) {
    testWidgets('the search builds in ${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/search');
      expect(_key('SHP-06'), findsOneWidget);
      expect(_title(tester), 'Everything in the shop');
      expect(_key('SHP-06-grid'), findsOneWidget);
      expect(_key('SHP-06-product-1'), findsOneWidget);
      expect(shop.screenName, 'shop/search');
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await shop.close();
    });

    testWidgets('a suggestion runs a search in ${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/search');
      await _openField(tester, shop);
      expect(_key('SHP-06-suggestions'), findsOneWidget);
      expect(find.text('Recent searches'), findsOneWidget);
      expect(_key('SHP-06-suggestion-linen dress'), findsOneWidget);
      expect(find.text('Popular right now'), findsOneWidget);
      if (set == CatalogSet.cupertino) expectNoMaterial();

      await _type(tester, shop, set, 'dress');
      expect(_key('SHP-06-suggestion-Dresses'), findsOneWidget);
      await tester.tap(_key('SHP-06-suggestion-Dresses'));
      await shop.settle();
      expect(_key('SHP-06-suggestions'), findsNothing);
      expect(_title(tester), '9 results for “Dresses”');
      expect(shop.state.recentSearches.first, 'dresses');
      expect(_key('SHP-06-chip-query'), findsOneWidget);

      // The chip of the words takes them away.
      await tester.tap(_key('SHP-06-chip-query'));
      await shop.settle();
      expect(_title(tester), 'Everything in the shop');
      await shop.close();
    });

    testWidgets('typed words, the empty state and Clear in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/search');
      await _openField(tester, shop);
      await _type(tester, shop, set, 'tote');
      await _pressSearch(tester, shop);
      expect(_title(tester), '1 result for “tote”');
      expect(_key('SHP-06-product-15'), findsOneWidget);

      await _openField(tester, shop);
      await _type(tester, shop, set, 'zzz');
      expect(
        find.text('No suggestions. Press search to look anyway.'),
        findsOneWidget,
      );
      await _pressSearch(tester, shop);
      expect(_title(tester), '0 results for “zzz”');
      expect(_key('SHP-06-empty'), findsOneWidget);
      await tester.tap(_key('SHP-06-clear-all'));
      await shop.settle();
      expect(_title(tester), 'Everything in the shop');
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await shop.close();
    });

    testWidgets('recent searches are forgotten, suggestions filled in '
        '${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/search');
      await _openField(tester, shop);
      await tester.tap(_key('SHP-06-forget-linen dress'));
      await tester.pump();
      expect(shop.state.recentSearches, <String>['tote']);
      expect(_key('SHP-06-suggestion-linen dress'), findsNothing);

      await _type(tester, shop, set, 'cob');
      await tester.tap(_key('SHP-06-fill-Cobalt Tote'));
      await tester.pump();
      final field = tester.widget<EditableText>(
        find.descendant(
          of: _typingField(set),
          matching: find.byType(EditableText),
          matchRoot: true,
        ),
      );
      expect(field.controller.text, 'Cobalt Tote ');
      await shop.close();
    });

    testWidgets('the filter sheet narrows the results in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(tester, set, 'shop/search');
      await tester.tap(_key('SHP-06-filters'));
      await shop.settle();
      expect(_key('SHP-06-filter-sheet'), findsOneWidget);
      expect(find.text(r'$0 to $300'), findsOneWidget);
      if (set == CatalogSet.cupertino) expectNoMaterial();

      await _tapVisible(tester, _key('SHP-06-size-XS'));
      await _tapVisible(tester, _key('SHP-06-color-black'));
      await _tapVisible(tester, _key('SHP-06-sale'));
      expect(find.text('Show 2'), findsOneWidget);
      if (set == CatalogSet.cupertino) expectNoMaterial();
      await tester.tap(_key('SHP-06-filter-apply'));
      await shop.settle();
      expect(_key('SHP-06-filter-sheet'), findsNothing);
      expect(_title(tester), '2 results');
      expect(
        find.descendant(of: _key('SHP-06-filters'), matching: find.text('3')),
        findsOneWidget,
      );
      expect(_key('SHP-06-chip-size-XS'), findsOneWidget);
      expect(_key('SHP-06-chip-color-black'), findsOneWidget);
      expect(_key('SHP-06-product-3'), findsOneWidget);
      expect(_key('SHP-06-product-11'), findsOneWidget);

      // A chip takes its filter away without the sheet.
      await tester.tap(_key('SHP-06-chip-sale'));
      await shop.settle();
      expect(_key('SHP-06-chip-sale'), findsNothing);
      expect(_title(tester), isNot('2 results'));

      // The sheet starts from the filters in use, and Reset clears them.
      await tester.tap(_key('SHP-06-filters'));
      await shop.settle();
      await tester.tap(_key('SHP-06-filter-reset'));
      await tester.pump();
      expect(find.text('Show 24'), findsOneWidget);
      await tester.tap(_key('SHP-06-filter-apply'));
      await shop.settle();
      expect(_title(tester), 'Everything in the shop');
      await shop.close();
    });

    testWidgets('the price range moves in ${set.label}', (tester) async {
      final shop = await openShop(tester, set, 'shop/search');
      await tester.tap(_key('SHP-06-filters'));
      await shop.settle();
      final Finder low = switch (set) {
        CatalogSet.material => _key('SHP-06-price'),
        CatalogSet.cupertino => _key('SHP-06-price-low'),
      };
      final start = tester.getTopLeft(low) + const Offset(26, 20);
      await tester.dragFrom(start, const Offset(120, 0));
      await tester.pump();
      final label = tester.widget<Text>(_key('SHP-06-price-label')).data!;
      expect(label, isNot(r'$0 to $300'));
      expect(label, endsWith(r'to $300'));
      if (set == CatalogSet.cupertino) {
        expect(find.byType(c.CupertinoSlider), findsNWidgets(2));
      }
      await shop.close();
    });

    testWidgets('the home screen opens the search field in ${set.label}', (
      tester,
    ) async {
      final shop = await openShop(
        tester,
        set,
        'shop/home',
        session: ShopSession.signedIn,
      );
      await tester.tap(_key('SHP-04-search'));
      await shop.settle();
      expect(_key('SHP-06-suggestions'), findsOneWidget);
      expect(shop.state.searchExpand, isFalse);
      if (set == CatalogSet.cupertino) {
        await tester.tap(_key('SHP-06-cancel'));
        await shop.settle();
        expect(_key('SHP-06-suggestions'), findsNothing);
        expectNoMaterial();
      }
      await shop.close();
    });

    for (final rtl in <bool>[false, true]) {
      testWidgets(
        'the search fits 360 points ${rtl ? 'right to left' : 'left to right'} '
        'in ${set.label}',
        (tester) async {
          final shop = await openShop(tester, set, 'shop/search');
          tester.view.physicalSize = const Size(360, 800);
          tester
              .widget<SettingsScope>(find.byType(SettingsScope))
              .notifier!
              .direction = rtl
              ? DirectionChoice.rtl
              : DirectionChoice.ltr;
          await shop.settle();
          await _openField(tester, shop);
          await _type(tester, shop, set, 'sun');
          await _pressSearch(tester, shop);
          expect(_title(tester), '4 results for “sun”');
          await tester.tap(_key('SHP-06-filters'));
          await shop.settle();
          await _tapVisible(tester, _key('SHP-06-size-One size'));
          await _tapVisible(tester, _key('SHP-06-new'));
          await tester.tap(_key('SHP-06-filter-apply'));
          await shop.settle();
          expect(_key('SHP-06-chip-new'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await shop.close();
        },
      );
    }
  }
}
