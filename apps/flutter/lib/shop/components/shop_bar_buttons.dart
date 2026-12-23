import 'package:flutter/widgets.dart';

import '../../settings/app_settings.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'shop_icons.dart';
import 'shop_page.dart';

// The buttons the shop's bars share. Each is a [ShopBarButton].

/// The button that opens the app's settings and SDK panel, at the end of every shop bar, as
/// in the other apps. Its key is `SETTINGS-open`.
class ShopSettingsButton extends StatelessWidget {
  const ShopSettingsButton({super.key = const Key('SETTINGS-open')});

  @override
  Widget build(BuildContext context) {
    return ShopBarButton(
      icon: ShopIcons.settings.of(SettingsScope.setOf(context)),
      label: 'Settings and SDK panel',
      onPressed: () => openShopSettings(context),
    );
  }
}

/// The back button of the shop's first screens, the login and home, which leaves the shop
/// for the app's home screen. Key it `SHP-01-back` on the login and `SHP-04-leave` on home,
/// as the other apps do, and pass it as [ShopPage.leading].
class LeaveShopButton extends StatelessWidget {
  const LeaveShopButton({super.key, this.label = 'Leave the shop'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ShopBarButton(
      icon: ShopIcons.back.of(SettingsScope.setOf(context)),
      label: label,
      onPressed: () => leaveShop(context),
    );
  }
}

/// The bag button of a bar, with the number of things in the bag on it. It shows the bag tab
/// as it was left. Used by the listing's and the details screen's bars; key it `SHP-05-bag`
/// style.
class BagBarButton extends StatelessWidget {
  const BagBarButton({super.key});

  @override
  Widget build(BuildContext context) {
    final count = ShopScope.of(context).bagCount;
    return ShopBarButton(
      icon: ShopIcons.bag.of(SettingsScope.setOf(context)),
      label: 'Bag',
      badge: count,
      onPressed: () => openBag(context),
    );
  }
}
