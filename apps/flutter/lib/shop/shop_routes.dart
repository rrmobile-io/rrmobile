import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPage;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show MaterialPage;

import '../catalog/catalog_set.dart';
import '../settings/app_settings.dart';
import 'bag/bag_screen.dart';
import 'checkout/checkout_screen.dart';
import 'components/shop_toast.dart';
import 'data/shop_state.dart';
import 'details/product_details_screen.dart';
import 'details/size_guide_screen.dart';
import 'forgot/forgot_password_screen.dart';
import 'home/shop_home_screen.dart';
import 'listing/product_listing_screen.dart';
import 'login/login_screen.dart';
import 'profile/profile_screen.dart';
import 'search/photo_search_screen.dart';
import 'search/search_screen.dart';
import 'shell/shop_tab_frame.dart';
import 'signup/sign_up_screen.dart';
import 'stores/store_locator_screen.dart';

// The shop's routes, under /:set/shop, and the functions its screens move around with. No
// screen writes a path by hand: each calls one of the functions at the end of this file.
//
// The login screens come first: /:set/shop/login, sign-up and forgot-password. Past them are
// four tabs, each with a stack of its own that it keeps while another tab shows:
//
//   /:set/shop/home      listing, listing/:categoryId, details/:number (and under a listing)
//   /:set/shop/search    photo-search, details/:number
//   /:set/shop/bag       checkout, checkout/stores (choosing a pick-up store), details/:number
//   /:set/shop/profile   stores, details/:number
//
// The size guide opens over the details screen: …/details/:number/size-guide.
//
// A screen pushed in a tab sits under the tab's path, so the tab's first screen is under it
// and Back works as it does after tapping there. The links of the other apps work too, and go
// to the tab the other apps open them in: shop/listing, shop/listing/:categoryId and
// shop/details/:number go to the home tab, shop/photo-search to search, shop/checkout to the
// bag, shop/stores to the profile. /:set/shop goes to the login, or to home when someone is in
// the shop. A link past the login opens the shop as a guest.

/// The four tabs of the shop, in the order of the tab bar.
enum ShopTab {
  home('home', 'Home'),
  search('search', 'Search'),
  bag('bag', 'Bag'),
  profile('profile', 'Profile');

  const ShopTab(this.path, this.label);

  /// The tab's path segment after `shop/`.
  final String path;
  final String label;

  static ShopTab? named(String? path) {
    for (final tab in values) {
      if (tab.path == path) {
        return tab;
      }
    }
    return null;
  }
}

/// The shop's routes, for the app's router to put under `/:set`.
List<RouteBase> shopRoutes() {
  return <RouteBase>[
    GoRoute(
      path: 'shop',
      redirect: _shopRedirect,
      routes: <RouteBase>[
        GoRoute(
          path: 'login',
          pageBuilder: (context, state) =>
              _shopPage(state, const LoginScreen()),
        ),
        GoRoute(
          path: 'sign-up',
          pageBuilder: (context, state) =>
              _shopPage(state, const SignUpScreen()),
        ),
        GoRoute(
          path: 'forgot-password',
          pageBuilder: (context, state) =>
              _shopPage(state, const ForgotPasswordScreen()),
        ),
        // The links of the other apps, each sent to the tab it opens in.
        GoRoute(
          path: 'listing',
          redirect: (context, state) => _linkTo(state, 'home/listing'),
        ),
        GoRoute(
          path: 'listing/:categoryId',
          redirect: (context, state) => _linkTo(
            state,
            'home/listing/${state.pathParameters['categoryId']}',
          ),
        ),
        GoRoute(
          path: 'details/:number',
          redirect: (context, state) =>
              _linkTo(state, 'home/details/${state.pathParameters['number']}'),
        ),
        GoRoute(
          path: 'photo-search',
          redirect: (context, state) => _linkTo(state, 'search/photo-search'),
        ),
        GoRoute(
          path: 'checkout',
          redirect: (context, state) => _linkTo(state, 'bag/checkout'),
        ),
        GoRoute(
          path: 'stores',
          redirect: (context, state) => _linkTo(state, 'profile/stores'),
        ),
        StatefulShellRoute.indexedStack(
          pageBuilder: (context, state, shell) => _shopPage(
            state,
            ShopTabFrame(shell: shell, location: state.uri),
            host: false,
          ),
          branches: <StatefulShellBranch>[
            for (final tab in ShopTab.values)
              StatefulShellBranch(
                routes: <RouteBase>[
                  GoRoute(
                    path: tab.path,
                    pageBuilder: (context, state) =>
                        _shopPage(state, _tabRoot(tab)),
                    routes: _tabRoutes(tab),
                  ),
                ],
              ),
          ],
        ),
      ],
    ),
  ];
}

Widget _tabRoot(ShopTab tab) => switch (tab) {
  ShopTab.home => const ShopHomeScreen(),
  ShopTab.search => const SearchScreen(),
  ShopTab.bag => const BagScreen(),
  ShopTab.profile => const ProfileScreen(),
};

/// The screens a tab can push: the listing and the details screen in every tab, and each
/// tab's own.
List<RouteBase> _tabRoutes(ShopTab tab) {
  return <RouteBase>[
    GoRoute(
      path: 'listing',
      pageBuilder: (context, state) =>
          _shopPage(state, const ProductListingScreen()),
      routes: <RouteBase>[_detailsRoute()],
    ),
    GoRoute(
      path: 'listing/:categoryId',
      pageBuilder: (context, state) => _shopPage(
        state,
        ProductListingScreen(categoryId: state.pathParameters['categoryId']),
      ),
      routes: <RouteBase>[_detailsRoute()],
    ),
    _detailsRoute(),
    if (tab == ShopTab.search)
      GoRoute(
        path: 'photo-search',
        pageBuilder: (context, state) =>
            _shopPage(state, const PhotoSearchScreen(), fullscreenDialog: true),
      ),
    if (tab == ShopTab.bag)
      GoRoute(
        path: 'checkout',
        pageBuilder: (context, state) =>
            _shopPage(state, const CheckoutScreen()),
        routes: <RouteBase>[
          GoRoute(
            path: 'stores',
            pageBuilder: (context, state) =>
                _shopPage(state, const StoreLocatorScreen(choosing: true)),
          ),
        ],
      ),
    if (tab == ShopTab.profile)
      GoRoute(
        path: 'stores',
        pageBuilder: (context, state) =>
            _shopPage(state, const StoreLocatorScreen()),
      ),
  ];
}

GoRoute _detailsRoute() {
  return GoRoute(
    path: 'details/:number',
    pageBuilder: (context, state) => _shopPage(
      state,
      ProductDetailsScreen(
        number: int.tryParse(state.pathParameters['number'] ?? '') ?? 1,
        from: state.uri.queryParameters['from'] ?? 'link',
      ),
    ),
    routes: <RouteBase>[
      GoRoute(
        path: 'size-guide',
        pageBuilder: (context, state) =>
            _shopPage(state, const SizeGuideScreen(), fullscreenDialog: true),
      ),
    ],
  );
}

/// The words of a shop path that name a screen, and the screen's name. A sheet or the size
/// guide is named by the screen it opens over.
const Map<String, String> _screenWords = <String, String>{
  'login': 'login',
  'sign-up': 'sign-up',
  'forgot-password': 'forgot-password',
  'home': 'home',
  'listing': 'listing',
  'details': 'details',
  'size-guide': 'details',
  'search': 'search',
  'photo-search': 'photo-search',
  'bag': 'bag',
  'checkout': 'checkout',
  'profile': 'profile',
  'stores': 'store-locator',
};

/// The screen a shop path shows, without `shop/` and with no parameter: `details` for
/// `home/listing/dresses/details/7`. [segments] are the path's segments after `shop`.
String shopScreenFor(List<String> segments) {
  var name = 'login';
  for (var index = 0; index < segments.length; index += 1) {
    final word = segments[index];
    final screen = _screenWords[word];
    if (screen == null) {
      continue;
    }
    name = screen;
    // The segment after these is a parameter, even one that looks like a screen's word.
    if (word == 'details') {
      index += 1;
    } else if (word == 'listing' &&
        index + 1 < segments.length &&
        !_screenWords.containsKey(segments[index + 1])) {
      index += 1;
    }
  }
  return name;
}

/// The screen name of a shop path: `shop/` and [shopScreenFor]. [segments] are the path's
/// segments after the set, starting with `shop`.
String shopScreenName(List<String> segments) =>
    'shop/${shopScreenFor(segments.skip(1).toList())}';

/// The screens that cover the tab bar, as they do in the other apps.
const Set<String> _withoutTabBar = <String>{
  'details',
  'photo-search',
  'checkout',
  'store-locator',
};

/// Whether the tab bar shows over a shop location.
bool shopTabBarShows(Uri location) {
  final segments = _shopSegments(location);
  return !_withoutTabBar.contains(shopScreenFor(segments));
}

/// The segments of a location after `/:set/shop`.
List<String> _shopSegments(Uri location) {
  final segments = location.pathSegments
      .where((segment) => segment.isNotEmpty)
      .toList();
  final shop = segments.indexOf('shop');
  return shop < 0 ? const <String>[] : segments.sublist(shop + 1);
}

/// A page of the set the path names, as the app's router makes them, with the shop's screen
/// name. A screen's page has a [ShopToastHost] above the screen; the tabs' frame does not.
Page<void> _shopPage(
  GoRouterState state,
  Widget screen, {
  bool fullscreenDialog = false,
  bool host = true,
}) {
  final child = host ? ShopToastHost(child: screen) : screen;
  final set =
      CatalogSet.named(state.pathParameters['set']) ?? CatalogSet.material;
  final name = shopScreenName(<String>['shop', ..._shopSegments(state.uri)]);
  return switch (set) {
    CatalogSet.material => MaterialPage<void>(
      key: state.pageKey,
      name: name,
      fullscreenDialog: fullscreenDialog,
      child: child,
    ),
    CatalogSet.cupertino => CupertinoPage<void>(
      key: state.pageKey,
      name: name,
      fullscreenDialog: fullscreenDialog,
      child: child,
    ),
  };
}

/// Sends `/:set/shop` to the login or to home, and lets a link past the login in as a guest.
/// It runs for every shop path, as the parent route's redirect.
String? _shopRedirect(BuildContext context, GoRouterState state) {
  final shop = ShopScope.maybeRead(context);
  final segments = _shopSegments(state.uri);
  final set = state.pathParameters['set'];
  if (segments.isEmpty) {
    return '/$set/shop/${shop?.entered ?? false ? 'home' : 'login'}';
  }
  const loginScreens = <String>{'login', 'sign-up', 'forgot-password'};
  if (!loginScreens.contains(segments.first)) {
    shop?.enterFromLink();
  }
  return null;
}

/// A link of the other apps, sent to its place in a tab, with its query kept.
String _linkTo(GoRouterState state, String rest) {
  final query = state.uri.query;
  return '/${state.pathParameters['set']}/shop/$rest${query.isEmpty ? '' : '?$query'}';
}

// ---------------------------------------------------------------------------------------------
// Moving around the shop. Each function builds the path with the set in force.

String _shop(BuildContext context, String rest) =>
    '/${SettingsScope.setOf(context).name}/shop/$rest';

/// The location on top now, pushed screens included.
Uri _location(BuildContext context) => GoRouter.of(context).state.uri;

/// The tab a location is in, or null for the login screens.
ShopTab? _tabOf(Uri location) {
  final segments = _shopSegments(location);
  return segments.isEmpty ? null : ShopTab.named(segments.first);
}

/// The tab in front, or home on the login screens.
ShopTab currentShopTab(BuildContext context) =>
    _tabOf(_location(context)) ?? ShopTab.home;

/// The login screen, with the screens over it gone. The forgot-password screen's Done.
void openLogin(BuildContext context) => context.go(_shop(context, 'login'));

void openSignUp(BuildContext context) => context.go(_shop(context, 'sign-up'));

void openForgotPassword(BuildContext context) =>
    context.go(_shop(context, 'forgot-password'));

/// Leaves the login screens for the home tab, as the customer or as a guest.
void enterShop(BuildContext context, {required bool signedIn}) {
  ShopScope.read(context).enter(signedIn: signedIn);
  context.go(_shop(context, 'home'));
}

/// Logs out: back to the login screens, with every tab as it was at the start.
void logOut(BuildContext context) {
  final path = _shop(context, 'login');
  ShopScope.read(context).leave();
  context.go(path);
}

/// Leaves the shop for the app's home screen. Someone who was in the shop stays in it.
void leaveShop(BuildContext context) =>
    context.go('/${SettingsScope.setOf(context).name}');

/// Opens the app's settings and SDK panel over the shop. Back comes back to the shop.
void openShopSettings(BuildContext context) =>
    context.push('/${SettingsScope.setOf(context).name}/settings');

/// Shows a tab as it was left, or at its first screen with [reset]. From outside the tabs it
/// opens the tab at its first screen.
void showShopTab(BuildContext context, ShopTab tab, {bool reset = false}) {
  final shell = StatefulNavigationShell.maybeOf(context);
  if (shell != null) {
    shell.goBranch(tab.index, initialLocation: reset);
  } else {
    context.go(_shop(context, tab.path));
  }
}

/// The listing of a category, or of every product when [categoryId] is null, in the tab in
/// front.
void openListing(BuildContext context, [String? categoryId]) {
  final tab = currentShopTab(context);
  context.go(
    _shop(
      context,
      '${tab.path}/listing${categoryId == null ? '' : '/$categoryId'}',
    ),
  );
}

/// The details screen of a product, over the screen in front. [from] names the place of the
/// photo that was tapped, such as `home-grid` or `listing`, so the photo can grow into the
/// details screen: the details screen's photo has the Hero tag [productHeroTag] of the same
/// number and place.
///
/// Over a listing or a tab's first screen it goes to the path under it; over another details
/// screen it pushes one more, so Back goes to the first.
void openDetails(BuildContext context, int number, {String from = 'link'}) {
  final location = _location(context);
  final segments = _shopSegments(location);
  final screen = shopScreenFor(segments);
  final query = '?from=${Uri.encodeQueryComponent(from)}';
  if (screen == 'details' && segments.length >= 3) {
    final parent = segments.sublist(0, segments.lastIndexOf('details'));
    context.push(
      _shop(
        context,
        '${<String>[...parent, 'details', '$number'].join('/')}$query',
      ),
    );
    return;
  }
  if (screen == 'listing' ||
      (segments.length == 1 && ShopTab.named(segments.first) != null)) {
    context.go(_shop(context, '${segments.join('/')}/details/$number$query'));
    return;
  }
  final tab = _tabOf(location) ?? ShopTab.home;
  context.go(_shop(context, '${tab.path}/details/$number$query'));
}

/// The Hero tag that ties a product photo in a list to the photo on the details screen.
String productHeroTag(int number, String from) => 'product-$number-photo-$from';

/// The size guide, over the details screen in front.
void openSizeGuide(BuildContext context) {
  final segments = _shopSegments(_location(context));
  final details = segments.lastIndexOf('details');
  if (details < 0 || details + 1 >= segments.length) {
    return;
  }
  context.push(
    _shop(context, '${segments.sublist(0, details + 2).join('/')}/size-guide'),
  );
}

/// The search tab. With [expand], its field opens with the keyboard, as the home screen's
/// search button does.
void openSearch(BuildContext context, {bool expand = false}) {
  ShopScope.read(context).setSearchExpand(expand);
  showShopTab(context, ShopTab.search);
}

void openPhotoSearch(BuildContext context) =>
    context.go(_shop(context, 'search/photo-search'));

/// The bag tab, as it was left.
void openBag(BuildContext context) => showShopTab(context, ShopTab.bag);

void openCheckout(BuildContext context) =>
    context.go(_shop(context, 'bag/checkout'));

/// The store locator: from the profile, or from the checkout to choose a pick-up store with
/// [choosing].
void openStores(BuildContext context, {bool choosing = false}) => context.go(
  _shop(context, choosing ? 'bag/checkout/stores' : 'profile/stores'),
);

/// One screen back, as the bar's back button does.
void closeShopScreen(BuildContext context) => Navigator.of(context).maybePop();
