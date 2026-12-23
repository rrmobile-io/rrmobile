import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'profile_cupertino.dart';
import 'profile_material.dart';
import 'profile_parts.dart';

/// The profile, the first screen of the profile tab: the customer or a guest, orders, the
/// wishlist, settings, the stores and log out.
///
/// For a recorder it has grouped rows full of personal details that must be masked, a photo
/// of a person, switches, a language choice and a question before logging out. Under
/// Material the rows are [m.ListTile]s in cards, the switches [m.SwitchListTile]s, the
/// language an [m.DropdownMenu] and the question an [m.AlertDialog]. Under Cupertino they are
/// [c.CupertinoListSection]s of [c.CupertinoListTile]s with [c.CupertinoSwitch]es, the
/// language a [c.CupertinoPicker] in a sheet and the question a [c.CupertinoActionSheet].
///
/// The dark theme and the language change the app's own settings, as in the other apps; the
/// three notification switches are kept here only, as the other apps keep them.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _orderUpdates = true;
  bool _newArrivals = false;
  bool _offersByEmail = false;

  ProfileModel _model() {
    final shop = ShopScope.of(context);
    final settings = SettingsScope.of(context);
    final signedIn = shop.signedIn;
    return ProfileModel(
      signedIn: signedIn,
      // Orders belong to the account, so a guest sees none.
      orders: signedIn ? <Order>[...shop.orders, ...pastOrders] : const [],
      savedCount: shop.favorites.length,
      dark: Palette.of(context).isDark,
      followingPhone: settings.theme == ThemeChoice.system,
      // The app's choice, or the direction in force when the app follows the phone.
      rightToLeft: switch (settings.direction) {
        DirectionChoice.rtl => true,
        DirectionChoice.ltr => false,
        DirectionChoice.system =>
          Directionality.of(context) == TextDirection.rtl,
      },
      orderUpdates: _orderUpdates,
      newArrivals: _newArrivals,
      offersByEmail: _offersByEmail,
      setDark: (on) =>
          settings.theme = on ? ThemeChoice.dark : ThemeChoice.light,
      setRightToLeft: (rtl) =>
          settings.direction = rtl ? DirectionChoice.rtl : DirectionChoice.ltr,
      setOrderUpdates: (on) => setState(() => _orderUpdates = on),
      setNewArrivals: (on) => setState(() => _newArrivals = on),
      setOffersByEmail: (on) => setState(() => _offersByEmail = on),
      logIn: () => logOut(context),
      askLogOut: _askLogOut,
      openStores: () => openStores(context),
    );
  }

  /// Asks before logging out: a dialog under Material, an action sheet under Cupertino.
  Future<void> _askLogOut() async {
    const title = 'Log out?';
    const message =
        'Your bag stays on this phone. You can log in again at any time.';
    final set = SettingsScope.setOf(context);
    final Future<bool?> asked = switch (set) {
      CatalogSet.material => m.showDialog<bool>(
        context: context,
        builder: (dialogContext) => m.AlertDialog(
          key: const Key('SHP-10-logout-dialog'),
          icon: const ProfileGlyph(ProfileIcon.logOut),
          title: const Text(title),
          content: const Text(message),
          actions: <Widget>[
            m.TextButton(
              key: const Key('SHP-10-logout-cancel'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            m.TextButton(
              key: const Key('SHP-10-logout-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
      CatalogSet.cupertino => c.showCupertinoModalPopup<bool>(
        context: context,
        builder: (sheetContext) => c.CupertinoActionSheet(
          key: const Key('SHP-10-logout-dialog'),
          title: const Text(title),
          message: const Text(message),
          actions: <Widget>[
            c.CupertinoActionSheetAction(
              key: const Key('SHP-10-logout-confirm'),
              isDestructiveAction: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: const Text('Log out'),
            ),
          ],
          cancelButton: c.CupertinoActionSheetAction(
            key: const Key('SHP-10-logout-cancel'),
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetContext).pop(false),
            child: const Text('Cancel'),
          ),
        ),
      ),
    };
    final confirmed = await asked;
    if (confirmed == true && mounted) {
      logOut(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = _model();
    return ShopPage(
      key: const Key('SHP-10'),
      keyPrefix: 'SHP-10',
      title: 'Profile',
      actions: const <Widget>[ShopSettingsButton()],
      body: switch (SettingsScope.setOf(context)) {
        CatalogSet.material => MaterialProfile(model: model),
        CatalogSet.cupertino => CupertinoProfile(model: model),
      },
    );
  }
}

/// What the profile shows and what its rows do, handed to the layout of each set.
class ProfileModel {
  const ProfileModel({
    required this.signedIn,
    required this.orders,
    required this.savedCount,
    required this.dark,
    required this.followingPhone,
    required this.rightToLeft,
    required this.orderUpdates,
    required this.newArrivals,
    required this.offersByEmail,
    required this.setDark,
    required this.setRightToLeft,
    required this.setOrderUpdates,
    required this.setNewArrivals,
    required this.setOffersByEmail,
    required this.logIn,
    required this.askLogOut,
    required this.openStores,
  });

  final bool signedIn;
  final List<Order> orders;
  final int savedCount;

  /// Whether the app is dark now, whether the app or the phone chose it.
  final bool dark;

  /// The theme follows the phone; a tap on the switch then fixes it to dark or light.
  final bool followingPhone;
  final bool rightToLeft;
  final bool orderUpdates;
  final bool newArrivals;
  final bool offersByEmail;
  final ValueChanged<bool> setDark;
  final ValueChanged<bool> setRightToLeft;
  final ValueChanged<bool> setOrderUpdates;
  final ValueChanged<bool> setNewArrivals;
  final ValueChanged<bool> setOffersByEmail;

  /// A guest's Log in: back to the login screen.
  final VoidCallback logIn;
  final VoidCallback askLogOut;
  final VoidCallback openStores;

  String get storesLine => '${stores.length} stores, opening hours, directions';
}
