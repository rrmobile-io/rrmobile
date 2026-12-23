import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rrmobile_demo/catalog/catalog_set.dart';
import 'package:rrmobile_demo/navigation/router.dart';
import 'package:rrmobile_demo/shop/bag/bag_screen.dart';
import 'package:rrmobile_demo/shop/checkout/checkout_screen.dart';
import 'package:rrmobile_demo/shop/components/shop_toast.dart';
import 'package:rrmobile_demo/shop/data/shop_state.dart';
import 'package:rrmobile_demo/shop/details/product_details_screen.dart';
import 'package:rrmobile_demo/shop/details/size_guide_screen.dart';
import 'package:rrmobile_demo/shop/forgot/forgot_password_screen.dart';
import 'package:rrmobile_demo/shop/home/shop_home_screen.dart';
import 'package:rrmobile_demo/shop/listing/product_listing_screen.dart';
import 'package:rrmobile_demo/shop/login/login_screen.dart';
import 'package:rrmobile_demo/shop/profile/profile_screen.dart';
import 'package:rrmobile_demo/shop/search/photo_search_screen.dart';
import 'package:rrmobile_demo/shop/search/search_screen.dart';
import 'package:rrmobile_demo/shop/shop_routes.dart';
import 'package:rrmobile_demo/shop/signup/sign_up_screen.dart';
import 'package:rrmobile_demo/shop/stores/store_locator_screen.dart';

import '../support/shop_harness.dart';

/// A shop path, the screen it must show, where it must end up, and its screen name.
class _Case {
  const _Case(this.path, this.screen, this.location, this.name);

  final String path;
  final Type screen;

  /// The location after the redirects, after the set.
  final String location;
  final String name;
}

const List<_Case> _cases = <_Case>[
  _Case('shop', LoginScreen, 'shop/login', 'shop/login'),
  _Case('shop/login', LoginScreen, 'shop/login', 'shop/login'),
  _Case('shop/sign-up', SignUpScreen, 'shop/sign-up', 'shop/sign-up'),
  _Case(
    'shop/forgot-password',
    ForgotPasswordScreen,
    'shop/forgot-password',
    'shop/forgot-password',
  ),
  _Case('shop/home', ShopHomeScreen, 'shop/home', 'shop/home'),
  _Case(
    'shop/listing',
    ProductListingScreen,
    'shop/home/listing',
    'shop/listing',
  ),
  _Case(
    'shop/listing/dresses',
    ProductListingScreen,
    'shop/home/listing/dresses',
    'shop/listing',
  ),
  _Case(
    'shop/details/7',
    ProductDetailsScreen,
    'shop/home/details/7',
    'shop/details',
  ),
  _Case(
    'shop/home/details/7/size-guide',
    SizeGuideScreen,
    'shop/home/details/7/size-guide',
    'shop/details',
  ),
  _Case('shop/search', SearchScreen, 'shop/search', 'shop/search'),
  _Case(
    'shop/photo-search',
    PhotoSearchScreen,
    'shop/search/photo-search',
    'shop/photo-search',
  ),
  _Case('shop/bag', BagScreen, 'shop/bag', 'shop/bag'),
  _Case('shop/checkout', CheckoutScreen, 'shop/bag/checkout', 'shop/checkout'),
  _Case(
    'shop/bag/checkout/stores',
    StoreLocatorScreen,
    'shop/bag/checkout/stores',
    'shop/store-locator',
  ),
  _Case('shop/profile', ProfileScreen, 'shop/profile', 'shop/profile'),
  _Case(
    'shop/stores',
    StoreLocatorScreen,
    'shop/profile/stores',
    'shop/store-locator',
  ),
];

/// The context of the screen in front of this type, for the navigation functions.
BuildContext _contextOf(WidgetTester tester, Type screen) =>
    tester.element(find.byType(screen));

void main() {
  for (final set in CatalogSet.values) {
    group('the shop in ${set.label}', () {
      for (final item in _cases) {
        testWidgets('${item.path} opens ${item.screen}', (tester) async {
          final shop = await openShop(tester, set, item.path);
          expect(tester.takeException(), isNull);
          expect(find.byType(item.screen), findsOneWidget);
          expect(shop.location, '/${set.name}/${item.location}');
          expect(shop.screenName, item.name);
          if (set == CatalogSet.cupertino) {
            expectNoMaterial();
          }
          await shop.close();
        });
      }

      testWidgets('the screens get their parameters', (tester) async {
        final shop = await openShop(tester, set, 'shop/listing/shoes');
        expect(
          tester
              .widget<ProductListingScreen>(find.byType(ProductListingScreen))
              .categoryId,
          'shoes',
        );
        await shop.go('shop/home/details/14?from=home-grid');
        final details = tester.widget<ProductDetailsScreen>(
          find.byType(ProductDetailsScreen),
        );
        expect(details.number, 14);
        expect(details.from, 'home-grid');
        await shop.go('shop/bag/checkout/stores');
        expect(
          tester
              .widget<StoreLocatorScreen>(find.byType(StoreLocatorScreen))
              .choosing,
          isTrue,
        );
        await shop.go('shop/stores');
        expect(
          tester
              .widget<StoreLocatorScreen>(find.byType(StoreLocatorScreen))
              .choosing,
          isFalse,
        );
        await shop.close();
      });

      testWidgets('a link past the login opens the shop as a guest', (
        tester,
      ) async {
        final shop = await openShop(tester, set, 'shop/login');
        expect(shop.state.session, ShopSession.none);
        await shop.go('shop/bag');
        expect(shop.state.session, ShopSession.guest);
        expect(find.byType(BagScreen), findsOneWidget);
        await shop.go('shop');
        expect(find.byType(ShopHomeScreen), findsOneWidget);
        expect(shop.screenName, 'shop/home');
        await shop.close();
      });

      testWidgets('a signed-in customer opens the shop on home', (
        tester,
      ) async {
        final shop = await openShop(
          tester,
          set,
          'shop',
          session: ShopSession.signedIn,
        );
        expect(shop.state.signedIn, isTrue);
        expect(find.byType(ShopHomeScreen), findsOneWidget);
        await shop.close();
      });

      testWidgets('a linked screen has its tab\'s first screen under it', (
        tester,
      ) async {
        final shop = await openShop(tester, set, 'shop/details/7');
        expect(find.byKey(const Key('SHP-tabs')), findsNothing);
        closeShopScreen(_contextOf(tester, ProductDetailsScreen));
        await shop.settle();
        expect(find.byType(ShopHomeScreen), findsOneWidget);
        expect(shop.screenName, 'shop/home');
        expect(find.byKey(const Key('SHP-tabs')), findsOneWidget);
        await shop.close();
      });

      testWidgets('each tab keeps its stack', (tester) async {
        final shop = await openShop(tester, set, 'shop/listing/dresses');
        await tester.tap(find.byKey(const Key('SHP-tab-bag')));
        await shop.settle();
        expect(find.byType(BagScreen), findsOneWidget);
        expect(shop.screenName, 'shop/bag');
        await tester.tap(find.byKey(const Key('SHP-tab-home')));
        await shop.settle();
        expect(find.byType(ProductListingScreen), findsOneWidget);
        expect(shop.location, '/${set.name}/shop/home/listing/dresses');
        expect(shop.screenName, 'shop/listing');
        // The tab in front, tapped again, goes back to its first screen.
        await tester.tap(find.byKey(const Key('SHP-tab-home')));
        await shop.settle();
        expect(find.byType(ShopHomeScreen), findsOneWidget);
        expect(shop.location, '/${set.name}/shop/home');
        if (set == CatalogSet.cupertino) {
          expectNoMaterial();
        }
        await shop.close();
      });

      testWidgets('the bag tab shows the number of things in the bag', (
        tester,
      ) async {
        final shop = await openShop(tester, set, 'shop/home');
        final badge = find.byKey(const Key('SHP-tab-bag-badge'));
        expect(
          find.descendant(of: badge, matching: find.text('2')),
          findsOneWidget,
        );
        shop.state.addToBag(1, 'Chalk', 'S', 3);
        await shop.settle();
        expect(
          find.descendant(of: badge, matching: find.text('5')),
          findsOneWidget,
        );
        await shop.close();
      });

      testWidgets('a screen shows a toast with its own context', (
        tester,
      ) async {
        final shop = await openShop(tester, set, 'shop/details/7');
        showShopToast(
          _contextOf(tester, ProductDetailsScreen),
          'Added to bag',
          actionLabel: 'Undo',
        );
        await shop.settle();
        expect(find.byKey(const Key('SHOP-snackbar')), findsOneWidget);
        expect(find.text('Added to bag'), findsOneWidget);
        if (set == CatalogSet.cupertino) {
          expectNoMaterial();
        }
        await shop.close();
      });

      testWidgets('the functions move around the shop', (tester) async {
        final shop = await openShop(tester, set, 'shop/login');
        enterShop(_contextOf(tester, LoginScreen), signedIn: true);
        await shop.settle();
        expect(shop.state.signedIn, isTrue);
        expect(find.byType(ShopHomeScreen), findsOneWidget);

        openListing(_contextOf(tester, ShopHomeScreen), 'bags');
        await shop.settle();
        expect(shop.location, '/${set.name}/shop/home/listing/bags');

        openDetails(
          _contextOf(tester, ProductListingScreen),
          15,
          from: 'listing',
        );
        await shop.settle();
        expect(
          shop.location,
          '/${set.name}/shop/home/listing/bags/details/15?from=listing',
        );
        expect(shop.screenName, 'shop/details');

        // A related product goes on top of the details screen, and Back comes back.
        openDetails(_contextOf(tester, ProductDetailsScreen), 16);
        await shop.settle();
        expect(
          tester
              .widget<ProductDetailsScreen>(find.byType(ProductDetailsScreen))
              .number,
          16,
        );
        openSizeGuide(_contextOf(tester, ProductDetailsScreen));
        await shop.settle();
        expect(find.byType(SizeGuideScreen), findsOneWidget);
        closeShopScreen(_contextOf(tester, SizeGuideScreen));
        await shop.settle();
        closeShopScreen(_contextOf(tester, ProductDetailsScreen));
        await shop.settle();
        expect(
          tester
              .widget<ProductDetailsScreen>(find.byType(ProductDetailsScreen))
              .number,
          15,
        );

        openBag(_contextOf(tester, ProductDetailsScreen));
        await shop.settle();
        expect(find.byType(BagScreen), findsOneWidget);
        openCheckout(_contextOf(tester, BagScreen));
        await shop.settle();
        openStores(_contextOf(tester, CheckoutScreen), choosing: true);
        await shop.settle();
        expect(shop.location, '/${set.name}/shop/bag/checkout/stores');

        openSearch(_contextOf(tester, StoreLocatorScreen), expand: true);
        await shop.settle();
        // The search screen opens its field and takes the request back, so the field does not
        // open again the next time the screen shows.
        expect(shop.state.searchExpand, isFalse);
        expect(find.byType(SearchScreen), findsOneWidget);
        openPhotoSearch(_contextOf(tester, SearchScreen));
        await shop.settle();
        expect(find.byType(PhotoSearchScreen), findsOneWidget);

        showShopTab(_contextOf(tester, PhotoSearchScreen), ShopTab.profile);
        await shop.settle();
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(
          currentShopTab(_contextOf(tester, ProfileScreen)),
          ShopTab.profile,
        );

        logOut(_contextOf(tester, ProfileScreen));
        await shop.settle();
        expect(shop.state.session, ShopSession.none);
        expect(find.byType(LoginScreen), findsOneWidget);

        openSignUp(_contextOf(tester, LoginScreen));
        await shop.settle();
        expect(find.byType(SignUpScreen), findsOneWidget);
        openLogin(_contextOf(tester, SignUpScreen));
        await shop.settle();
        expect(find.byType(LoginScreen), findsOneWidget);

        leaveShop(_contextOf(tester, LoginScreen));
        await shop.settle();
        expect(shop.screenName, 'home');
        if (set == CatalogSet.cupertino) {
          expectNoMaterial();
        }
        expect(tester.takeException(), isNull);
        await shop.close();
      });
    });
  }

  test('shop screen names have no parameter', () {
    String name(String path) => screenNameFor(Uri.parse(path));
    expect(name('/material/shop'), 'shop/login');
    expect(name('/cupertino/shop/details/7'), 'shop/details');
    expect(
      name('/material/shop/home/details/7?from=home-grid'),
      'shop/details',
    );
    expect(name('/material/shop/home/listing/dresses'), 'shop/listing');
    expect(name('/material/shop/home/listing/bags/details/3'), 'shop/details');
    expect(name('/material/shop/home/details/7/size-guide'), 'shop/details');
    expect(name('/material/shop/profile/stores'), 'shop/store-locator');
    expect(name('/material/shop/bag/checkout/stores'), 'shop/store-locator');
    expect(name('/material/shop/search/photo-search'), 'shop/photo-search');
    expect(name('/material/shop/sign-up'), 'shop/sign-up');
  });

  test('the tab bar hides over the screens that cover it', () {
    bool shows(String path) => shopTabBarShows(Uri.parse(path));
    expect(shows('/material/shop/home'), isTrue);
    expect(shows('/material/shop/home/listing/dresses'), isTrue);
    expect(shows('/material/shop/home/details/7'), isFalse);
    expect(shows('/material/shop/home/details/7/size-guide'), isFalse);
    expect(shows('/material/shop/bag/checkout'), isFalse);
    expect(shows('/material/shop/profile/stores'), isFalse);
    expect(shows('/material/shop/search/photo-search'), isFalse);
  });
}
