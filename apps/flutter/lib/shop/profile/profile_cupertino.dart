import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import 'profile_parts.dart';
import 'profile_screen.dart';

/// The profile under Cupertino, as the iOS app lays it out: inset grouped
/// [c.CupertinoListSection]s of [c.CupertinoListTile]s, [c.CupertinoSwitch]es, a language row
/// that opens a [c.CupertinoPicker] in a sheet, and a red Log out.
class CupertinoProfile extends StatelessWidget {
  const CupertinoProfile({super.key, required this.model});

  final ProfileModel model;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final subtitle = AppType.bodySmall.copyWith(
      color: palette.onSurfaceVariant,
    );
    Widget section({
      Key? key,
      String? header,
      String? footer,
      required List<Widget> children,
    }) {
      return c.CupertinoListSection.insetGrouped(
        key: key,
        backgroundColor: palette.background,
        decoration: BoxDecoration(
          color: palette.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        separatorColor: palette.outlineVariant,
        header: header == null
            ? null
            : Text(
                header.toUpperCase(),
                style: AppType.labelMedium.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
        footer: footer == null
            ? null
            : Text(footer, style: subtitle.copyWith(fontSize: 13)),
        children: children,
      );
    }

    Widget switchTile({
      required String id,
      required ProfileIcon icon,
      required String title,
      String? detail,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) {
      return c.CupertinoListTile(
        key: Key('$id-row'),
        leading: ProfileGlyph(icon),
        title: Text(title),
        subtitle: detail == null ? null : Text(detail, style: subtitle),
        trailing: c.CupertinoSwitch(
          key: Key(id),
          value: value,
          // The app's primary is nearly white in the dark theme, so the switch uses the
          // accent.
          activeTrackColor: palette.accent,
          onChanged: onChanged,
        ),
        onTap: () => onChanged(!value),
      );
    }

    return DefaultTextStyle.merge(
      style: AppType.bodyLarge.copyWith(color: palette.onSurface),
      child: ListView(
        key: const Key('SHP-10-list'),
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          section(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: ProfileHeader(
                  signedIn: model.signedIn,
                  onLogIn: model.logIn,
                ),
              ),
            ],
          ),
          if (model.signedIn)
            section(
              key: const Key('SHP-10-details'),
              header: 'Personal details',
              children: <Widget>[
                for (final detail in profileDetails())
                  Padding(
                    key: detailKey(detail.label),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DetailText(detail: detail),
                    ),
                  ),
              ],
            ),
          if (model.orders.isNotEmpty)
            section(
              key: const Key('SHP-10-orders'),
              header: 'Orders',
              children: <Widget>[
                for (final order in model.orders)
                  Semantics(
                    label: orderLabel(order),
                    excludeSemantics: true,
                    child: c.CupertinoListTile(
                      key: Key('SHP-10-order-${order.number}'),
                      leading: ProfileGlyph(
                        ProfileIcon.receipt,
                        color: palette.onSurfaceVariant,
                      ),
                      title: Text(order.number),
                      subtitle: Text(
                        '${order.date} · ${itemCount(order.itemCount)}',
                        style: subtitle,
                      ),
                      trailing: OrderEnd(order: order),
                    ),
                  ),
              ],
            ),
          section(
            children: <Widget>[
              c.CupertinoListTile(
                key: const Key('SHP-10-wishlist'),
                leading: const ShopIcon(ShopIcons.heart),
                title: const Text('Wishlist'),
                subtitle: Text(savedItems(model.savedCount), style: subtitle),
              ),
            ],
          ),
          section(
            key: const Key('SHP-10-preferences'),
            header: 'Preferences',
            footer: languageFooter,
            children: <Widget>[
              switchTile(
                id: 'SHP-10-dark',
                icon: ProfileIcon.moon,
                title: 'Dark theme',
                detail: model.followingPhone ? 'Following the phone' : null,
                value: model.dark,
                onChanged: model.setDark,
              ),
              c.CupertinoListTile(
                key: const Key('SHP-10-language'),
                leading: const ProfileGlyph(ProfileIcon.globe),
                title: const Text('Language'),
                additionalInfo: Text(
                  model.rightToLeft ? arabic : 'English',
                  key: const Key('SHP-10-language-value'),
                ),
                trailing: const c.CupertinoListTileChevron(),
                onTap: () => _chooseLanguage(context),
              ),
              switchTile(
                id: 'SHP-10-notify-orders',
                icon: ProfileIcon.bell,
                title: 'Order updates',
                value: model.orderUpdates,
                onChanged: model.setOrderUpdates,
              ),
              switchTile(
                id: 'SHP-10-notify-new',
                icon: ProfileIcon.bell,
                title: 'New arrivals',
                value: model.newArrivals,
                onChanged: model.setNewArrivals,
              ),
              switchTile(
                id: 'SHP-10-notify-offers',
                icon: ProfileIcon.tag,
                title: 'Offers by email',
                detail: customer.email,
                value: model.offersByEmail,
                onChanged: model.setOffersByEmail,
              ),
            ],
          ),
          section(
            children: <Widget>[
              c.CupertinoListTile(
                key: const Key('SHP-10-stores'),
                leading: const ProfileGlyph(ProfileIcon.store),
                title: const Text('Find a store'),
                subtitle: Text(model.storesLine, style: subtitle),
                trailing: const c.CupertinoListTileChevron(),
                onTap: model.openStores,
              ),
            ],
          ),
          if (model.signedIn)
            section(
              children: <Widget>[
                c.CupertinoListTile(
                  key: const Key('SHP-10-logout'),
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      ProfileGlyph(
                        ProfileIcon.logOut,
                        size: 20,
                        color: palette.error,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Log out',
                        style: AppType.bodyLarge.copyWith(color: palette.error),
                      ),
                    ],
                  ),
                  onTap: model.askLogOut,
                ),
              ],
            ),
        ],
      ),
    );
  }

  /// A sheet with a wheel of the two languages; the layout turns as the wheel stops.
  Future<void> _chooseLanguage(BuildContext context) {
    return c.showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => _LanguageSheet(
        rightToLeft: model.rightToLeft,
        onChanged: model.setRightToLeft,
      ),
    );
  }
}

class _LanguageSheet extends StatefulWidget {
  const _LanguageSheet({required this.rightToLeft, required this.onChanged});

  final bool rightToLeft;
  final ValueChanged<bool> onChanged;

  @override
  State<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<_LanguageSheet> {
  late final c.FixedExtentScrollController _wheel =
      c.FixedExtentScrollController(initialItem: widget.rightToLeft ? 1 : 0);

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      key: const Key('SHP-10-language-sheet'),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.medium),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 20, end: 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Language',
                        style: AppType.titleMedium.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ),
                  c.CupertinoButton(
                    key: const Key('SHP-10-language-done'),
                    onPressed: Navigator.of(context).pop,
                    child: Text(
                      'Done',
                      style: AppType.labelLarge.copyWith(
                        fontSize: 16,
                        color: palette.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 180,
              child: c.CupertinoPicker(
                key: const Key('SHP-10-language-picker'),
                scrollController: _wheel,
                itemExtent: 36,
                onSelectedItemChanged: (index) => widget.onChanged(index == 1),
                children: <Widget>[
                  Center(
                    child: Text(
                      'English',
                      style: AppType.bodyLarge.copyWith(
                        fontSize: 20,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      arabic,
                      style: AppType.bodyLarge.copyWith(
                        fontSize: 20,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
