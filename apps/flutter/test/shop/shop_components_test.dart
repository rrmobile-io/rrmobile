import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/shop/components/components.dart';
import 'package:rrmobile_demo/shop/data/search_filters.dart';
import 'package:rrmobile_demo/shop/data/shop_account.dart';
import 'package:rrmobile_demo/shop/data/shop_data.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';

import '../support/shop_harness.dart';

/// Every shared component on one page, as a screen would put them.
class _Gallery extends StatefulWidget {
  const _Gallery();

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _quantity = 1;
  bool _checked = false;
  bool _chip = false;
  bool _swatch = false;
  bool _eye = false;
  double _low = 20;
  double _high = 200;
  String _toastAction = '';

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return ShopPage(
      key: const Key('GALLERY'),
      keyPrefix: 'GALLERY',
      titleWidget: const ShopWordmark(),
      leading: const LeaveShopButton(),
      actions: const <Widget>[BagBarButton(), ShopSettingsButton()],
      bottomBar: ShopBottomBar(
        child: ShopPrimaryButton(
          key: const Key('GALLERY-toast'),
          label: 'Show a toast',
          onPressed: () => showShopToast(
            context,
            'Added to bag',
            actionLabel: 'Undo',
            onAction: () => setState(() => _toastAction = 'undone'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text('Toast: $_toastAction'),
          ShopTextField(
            label: 'Email',
            keyPrefix: 'GALLERY-email',
            error: 'Enter an email',
            trailing: PasswordEyeButton(
              visible: _eye,
              onPressed: () => setState(() => _eye = !_eye),
            ),
          ),
          const SizedBox(height: 12),
          ShopOutlinedButton(label: 'Continue as guest', onPressed: () {}),
          ShopTextButton(
            label: 'See all',
            icon: ShopIcons.arrowForward,
            onPressed: () {},
          ),
          ShopTonalButton(label: 'Use the test card', onPressed: () {}),
          const ShopPrimaryButton(
            label: 'Wait',
            onPressed: null,
            loading: true,
          ),
          SectionHeader(
            title: 'New in',
            keyPrefix: 'GALLERY-new',
            onSeeAll: () {},
          ),
          Row(
            children: <Widget>[
              for (final number in <int>[3, 7])
                Expanded(
                  child: ProductCard(
                    product: product(number),
                    from: 'gallery',
                    keyPrefix: 'GALLERY',
                    onTap: () {},
                  ),
                ),
            ],
          ),
          ProductRow(
            product: product(11),
            from: 'gallery-row',
            keyPrefix: 'GALLERY-row',
            onTap: () {},
          ),
          const RatingStars(rating: 4.6),
          Wrap(
            spacing: 8,
            children: <Widget>[
              ShopChip(
                key: const Key('GALLERY-chip'),
                label: 'Dresses',
                selected: _chip,
                showsCheck: true,
                onTap: () => setState(() => _chip = !_chip),
              ),
              ShopColorSwatch(
                key: const Key('GALLERY-swatch'),
                color: ColorGroup.white.swatch.color,
                label: 'White',
                selected: _swatch,
                showsCheck: true,
                darkCheck: true,
                onTap: () => setState(() => _swatch = !_swatch),
              ),
            ],
          ),
          QuantityStepper(
            quantity: _quantity,
            keyPrefix: 'GALLERY-qty',
            onChanged: (value) => setState(() => _quantity = value),
          ),
          ShopCheckbox(
            value: _checked,
            keyPrefix: 'GALLERY-terms',
            label: const Text('I accept the terms'),
            onChanged: (value) => setState(() => _checked = value),
          ),
          ShopRangeSlider(
            low: _low,
            high: _high,
            min: 0,
            max: 300,
            keyPrefix: 'GALLERY-price',
            onChanged: (low, high) => setState(() {
              _low = low;
              _high = high;
            }),
          ),
          TotalsTable(
            totals: shop.totals(),
            keyPrefix: 'GALLERY-totals',
            discountLabel: shop.promoCode?.label,
          ),
          const LabeledDivider(text: 'or'),
          const ShopEmptyState(
            icon: ShopIcons.bag,
            title: 'Your bag is empty',
            text: 'Things you add show here.',
          ),
          const ShopAvatar(slot: 'avatar-01'),
          const SizedBox(height: 120, child: ShopImage(slot: 'hero-01')),
          const ShopLoadingIndicator(),
        ],
      ),
    );
  }
}

void main() {
  for (final set in CatalogSet.values) {
    group('the components in ${set.label}', () {
      testWidgets('build, and their parts are keyed', (tester) async {
        final shop = await pumpShopWidget(tester, set, const _Gallery());
        expect(tester.takeException(), isNull);
        for (final key in <String>[
          'GALLERY-bar',
          'GALLERY-email',
          'GALLERY-email-frame',
          'GALLERY-email-error',
          'GALLERY-product-3',
          'GALLERY-favorite-7',
          'GALLERY-row-product-11',
          'GALLERY-new-see-all',
          'SETTINGS-open',
        ]) {
          expect(
            find.byKey(Key(key), skipOffstage: false),
            findsOneWidget,
            reason: key,
          );
        }
        if (set == CatalogSet.cupertino) {
          expectNoMaterial();
        }
        expect(shop.favorites, isEmpty);
        await tester.tap(find.byKey(const Key('GALLERY-favorite-7')));
        await tester.pump();
        expect(shop.favorites, <int>[7]);
      });

      testWidgets('take taps and typing', (tester) async {
        final shop = await pumpShopWidget(tester, set, const _Gallery());
        await tester.enterText(
          find.byKey(const Key('GALLERY-email')),
          'robin@example.com',
        );
        await tester.pump();
        expect(find.text('robin@example.com'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('GALLERY-chip')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('GALLERY-chip')));
        await tester.pump();
        await tester.scrollUntilVisible(
          find.byKey(const Key('GALLERY-qty-plus')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('GALLERY-qty-plus')));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.descendant(
            of: find.byKey(const Key('GALLERY-qty-value')),
            matching: find.text('2'),
          ),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('GALLERY-terms-row')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('GALLERY-terms-row')));
        await tester.pump();

        shop.setPromoCode(promoCodes.first);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.scrollUntilVisible(
          find.byKey(const Key('GALLERY-totals-total')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.byKey(const Key('GALLERY-totals-discount')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<Text>(find.byKey(const Key('GALLERY-totals-total')))
              .data,
          formatPrice(shop.totals().total),
        );
        expect(tester.takeException(), isNull);
        if (set == CatalogSet.cupertino) {
          expectNoMaterial();
        }
      });

      testWidgets('show a toast with an action, which goes away', (
        tester,
      ) async {
        await pumpShopWidget(tester, set, const _Gallery());
        await tester.tap(find.byKey(const Key('GALLERY-toast')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('SHOP-snackbar')), findsOneWidget);
        expect(find.text('Added to bag'), findsOneWidget);
        if (set == CatalogSet.cupertino) {
          expectNoMaterial();
        }
        await tester.tap(find.byKey(const Key('SHOP-snackbar-action')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Toast: undone'), findsOneWidget);

        await tester.tap(find.byKey(const Key('GALLERY-toast')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(const Key('SHOP-snackbar')), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const Key('SHOP-snackbar')), findsNothing);
      });
    });
  }
}
