import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_data.dart';

// What the profile shows in both sets: its icons, the account's details, the header, and the
// words of its rows. The two sets lay these out in profile_material.dart and
// profile_cupertino.dart.

/// The profile's icons that the shared [ShopIcons] does not have, each with a Material and a
/// Cupertino glyph.
enum ProfileIcon {
  receipt(m.Icons.receipt_long_outlined, c.CupertinoIcons.doc_text),
  moon(m.Icons.dark_mode_outlined, c.CupertinoIcons.moon),
  globe(m.Icons.language, c.CupertinoIcons.globe),
  bell(m.Icons.notifications_outlined, c.CupertinoIcons.bell),
  tag(m.Icons.local_offer_outlined, c.CupertinoIcons.tag),
  store(m.Icons.storefront_outlined, c.CupertinoIcons.building_2_fill),
  logOut(m.Icons.logout, c.CupertinoIcons.square_arrow_right),
  chevron(m.Icons.chevron_right, c.CupertinoIcons.chevron_forward);

  const ProfileIcon(this.material, this.cupertino);

  final IconData material;
  final IconData cupertino;

  IconData of(CatalogSet set) => switch (set) {
    CatalogSet.material => material,
    CatalogSet.cupertino => cupertino,
  };
}

/// An icon of [ProfileIcon] in the glyph of the set in force.
class ProfileGlyph extends StatelessWidget {
  const ProfileGlyph(this.icon, {super.key, this.color, this.size = 22});

  final ProfileIcon icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon.of(SettingsScope.setOf(context)),
      size: size,
      color: color ?? Palette.of(context).onSurface,
    );
  }
}

/// One personal detail: a label and its value. Text only; nothing here can be edited.
typedef ProfileDetail = ({String label, String value});

/// The signed-in customer's details, in the order the other apps list them.
List<ProfileDetail> profileDetails() => <ProfileDetail>[
  (label: 'Full name', value: fullName(customer)),
  (label: 'Email', value: customer.email),
  (label: 'Phone', value: customer.address.phone),
  (label: 'Date of birth', value: customer.birthDate),
  (label: 'Address', value: addressLines(customer.address).join('\n')),
  (label: 'Password', value: 'Last changed 2 Sep 2026'),
];

/// The key of a detail's row, such as `SHP-10-detail-full-name`.
Key detailKey(String label) =>
    Key('SHP-10-detail-${label.toLowerCase().replaceAll(' ', '-')}');

/// "1 item" or "2 items".
String itemCount(int count) => count == 1 ? '1 item' : '$count items';

/// What a screen reader says for an order.
String orderLabel(Order order) =>
    '${order.number}, ${order.date}, ${itemCount(order.itemCount)}, '
    '${formatPrice(order.total)}, ${order.status.label}';

/// "1 saved item" or "3 saved items".
String savedItems(int count) =>
    count == 1 ? '1 saved item' : '$count saved items';

const String languageFooter =
    "The demo's text is English only. Arabic turns the layout right to left.";

const String arabic = 'العربية';

/// The price and the status of an order, at the end of its row.
class OrderEnd extends StatelessWidget {
  const OrderEnd({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text(
          formatPrice(order.total),
          style: AppType.labelLarge.copyWith(
            color: palette.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        ProductTag(
          text: order.status.label,
          accent: order.status == OrderStatus.processing,
        ),
      ],
    );
  }
}

/// The top of the profile: the customer's photo, name and since when they are a member, or
/// for a guest a person icon, a line and Log in.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.signedIn,
    required this.onLogIn,
  });

  final bool signedIn;
  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final name = AppType.titleLarge.copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w400,
      color: palette.onSurface,
    );
    final line = AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant);
    if (signedIn) {
      return Row(
        key: const Key('SHP-10-header'),
        children: <Widget>[
          Semantics(
            label: 'Profile picture',
            image: true,
            child: ShopAvatar(slot: customer.avatarSlot, size: 72),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(fullName(customer), style: name),
                const SizedBox(height: 2),
                Text('Member since ${customer.memberSince}', style: line),
              ],
            ),
          ),
        ],
      );
    }
    return Row(
      key: const Key('SHP-10-guest'),
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: ShopIcon(
              ShopIcons.person,
              size: 30,
              color: palette.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Guest', style: name),
              const SizedBox(height: 2),
              Text('Log in to see your orders and details.', style: line),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ShopPrimaryButton(
          key: const Key('SHP-10-login'),
          label: 'Log in',
          expand: false,
          onPressed: onLogIn,
        ),
      ],
    );
  }
}

/// A detail as a label over its value, for the Cupertino rows.
class DetailText extends StatelessWidget {
  const DetailText({super.key, required this.detail});

  final ProfileDetail detail;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      label: '${detail.label}, ${detail.value}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            detail.label,
            style: AppType.labelSmall.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(
            detail.value,
            style: AppType.bodyLarge.copyWith(color: palette.onSurface),
          ),
        ],
      ),
    );
  }
}
