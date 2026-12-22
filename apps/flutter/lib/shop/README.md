# The shop

The shop of the Flutter example app: the same eleven screens, fake data, photos and state as the shop of the Android, iOS and React Native apps. It is built twice, with Material and with Cupertino. The data, the state and the routes are shared; only the widgets differ. Under the Cupertino root there must be no Material widget at all.

## Where things are

- `data/`: the fake data (`shop_data.dart`, `shop_account.dart`), the search filters, the date of birth, the size guide page, and the state (`shop_state.dart`).
- `components/`: the parts every screen shares. Import them all with `import '../components/components.dart';`.
- `shell/shop_tab_frame.dart`: the frame of the four tabs, with the tab bar.
- `shop_routes.dart`: the routes, and the functions screens move around with.
- One folder per screen: `login/`, `signup/`, `forgot/`, `home/`, `listing/`, `search/`, `details/`, `bag/`, `checkout/`, `profile/`, `stores/`.

## A screen

- Its root is a `ShopPage` with the screen's key, such as `Key('SHP-07')`. Keep the constructor of the stub: the routes build it.
- Read the state with `ShopScope.of(context)`, which rebuilds the widget when the state changes. In a button's handler, use `ShopScope.read(context)`. The state is one `ShopState` for the whole app, kept in memory only.
- Never write a path. Move with the functions of `shop_routes.dart`: `openDetails(context, 7, from: 'home-grid')`, `openListing(context, 'dresses')`, `openSizeGuide`, `openSearch`, `openPhotoSearch`, `openBag`, `openCheckout`, `openStores`, `showShopTab`, `enterShop`, `logOut`, `leaveShop`, `openLogin`, `openSignUp`, `openForgotPassword`, `openShopSettings` and `closeShopScreen`.
- A photo that grows into the details screen is a `ShopImage` with `heroTag: productHeroTag(number, from)`, and the details screen uses the same tag with its `from`.
- Pick the widget of the set with `switch (SettingsScope.setOf(context))`. Import Material as `m` and Cupertino as `c`, never `package:flutter/material.dart` or `package:flutter/cupertino.dart`.
- Pick an icon by meaning with `ShopIcon(ShopIcons.bag)`, which draws the glyph of the set.

## Routes and screen names

| Screen          | Path after `/:set/`                                                         | Screen name            |
| --------------- | --------------------------------------------------------------------------- | ---------------------- |
| Login           | `shop/login`                                                                | `shop/login`           |
| Sign-up         | `shop/sign-up`                                                              | `shop/sign-up`         |
| Forgot password | `shop/forgot-password`                                                      | `shop/forgot-password` |
| Home            | `shop/home`                                                                 | `shop/home`            |
| Listing         | `shop/<tab>/listing`, `shop/<tab>/listing/<category>`                       | `shop/listing`         |
| Details         | `shop/<tab>/details/<number>`, also under a listing                         | `shop/details`         |
| Size guide      | `…/details/<number>/size-guide`                                             | `shop/details`         |
| Search          | `shop/search`                                                               | `shop/search`          |
| Photo search    | `shop/search/photo-search`                                                  | `shop/photo-search`    |
| Bag             | `shop/bag`                                                                  | `shop/bag`             |
| Checkout        | `shop/bag/checkout`                                                         | `shop/checkout`        |
| Profile         | `shop/profile`                                                              | `shop/profile`         |
| Store locator   | `shop/profile/stores`, `shop/bag/checkout/stores` to choose a pick-up store | `shop/store-locator`   |

`<tab>` is `home`, `search`, `bag` or `profile`. A screen opened in a tab sits on top of the tab's first screen, so Back works. The links of the other apps work too: `shop/listing/dresses`, `shop/details/7`, `shop/photo-search`, `shop/checkout` and `shop/stores` go to the tab the other apps open them in. `shop` goes to the login, or to home when someone is in the shop. A link past the login lets a guest in.

Each tab keeps its stack while another tab shows. Tapping the tab in front goes back to its first screen. The tab bar hides on details, photo search, checkout and the store locator.

## Components

- `ShopPage`: the frame of a screen: bar, title, back, actions, body and an optional bottom bar.
- `ShopBottomBar`: a bar pinned under the body, for Add to bag and Checkout.
- `ShopBarButton`: an icon button for a bar, with an optional number.
- `ShopSettingsButton`, `LeaveShopButton`, `BagBarButton`: the bar buttons the screens share.
- `ShopBadge`: a number or a dot over the corner of an icon.
- `ShopTextField`, `ShopFieldFrame`, `PasswordEyeButton`: a text field in the shop's frame, with a label, an error line and a button at the end.
- `ShopPrimaryButton`, `ShopOutlinedButton`, `ShopTextButton`, `ShopTonalButton`: the buttons.
- `ShopLoadingIndicator`: the spinner of the set. Show it only while something loads.
- `ShopImage`, `ShopAvatar`: a network photo by URL or slot, with a box while it loads and when it fails.
- `ProductCard`, `ProductRow`: a product in a grid, or in a list. A tap opens the details.
- `PriceText`, `RatingText`, `RatingStars`, `ProductTag`, `ProductTags`: price, rating and the New and Sale tags.
- `FavoriteButton`: the wishlist heart. It changes the state itself.
- `ShopChip`, `ShopColorSwatch`: a chip and a colour swatch that can be picked.
- `QuantityStepper`: minus, the number and plus.
- `ShopCheckbox`: a checkbox with its label.
- `ShopRangeSlider`: a lowest and a highest value.
- `SectionHeader`: a title with See all.
- `TotalsTable`: subtotal, discount, delivery and total. Work them out with `ShopState.totals`.
- `ShopEmptyState`, `ShopWordmark`, `ShopDivider`, `LabeledDivider`: an empty page, the shop's name, and rules.
- `showShopToast`: a short message at the bottom, with an optional action such as Undo.
- `ShopTappable`: something that can be tapped, with the press look of the set.

## Keys

A screen's key is its ID, such as `SHP-07`. Its parts start with that ID: `SHP-07-add`, `SHP-07-size-M`. A component with parts takes a `keyPrefix` and keys its parts from it, as each component's comment says. For example `ProductCard(keyPrefix: 'SHP-04')` keys the card `SHP-04-product-7` and its heart `SHP-04-favorite-7`, and `QuantityStepper(keyPrefix: 'SHP-08-qty-1')` keys `SHP-08-qty-1-minus`, `-value` and `-plus`. The tabs are `SHP-tab-home`, `SHP-tab-search`, `SHP-tab-bag` and `SHP-tab-profile`, the toast is `SHOP-snackbar`, and the settings button is `SETTINGS-open`. Use the names the other apps use where they have one.

## Tests

A screen's test goes in `test/shop/`, such as `test/shop/product_details_test.dart`. Open the app on the screen with `openShop` from `test/support/shop_harness.dart`, in each set, and check under Cupertino with `expectNoMaterial()`:

```dart
for (final set in CatalogSet.values) {
  testWidgets('details in ${set.label}', (tester) async {
    final shop = await openShop(tester, set, 'shop/details/7');
    expect(find.byKey(const Key('SHP-07')), findsOneWidget);
    if (set == CatalogSet.cupertino) expectNoMaterial();
    await shop.close();
  });
}
```

`openShop` takes `session:` to start as a guest or signed in. `shop.state` is the app's `ShopState`, `shop.go('shop/bag')` opens another path, and `shop.screenName` is the name the app last gave the SDK. `pumpShopWidget` shows one widget with the shop's scopes and no routes, for a component's own test.

Run a test from `apps/flutter` with the full path of the tool:

```sh
~/fvm/versions/3.50.4/bin/flutter test test/shop/product_details_test.dart
```
