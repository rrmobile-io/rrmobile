import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import 'profile_parts.dart';
import 'profile_screen.dart';

/// The profile under Material, as the Android app lays it out: the header, then groups of
/// [m.ListTile]s in cards with a title over each, [m.SwitchListTile]s for the switches, an
/// [m.DropdownMenu] for the language, and an outlined Log out.
class MaterialProfile extends StatelessWidget {
  const MaterialProfile({super.key, required this.model});

  final ProfileModel model;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return m.ListTileTheme(
      data: m.ListTileThemeData(
        iconColor: palette.onSurface,
        textColor: palette.onSurface,
      ),
      child: ListView(
        key: const Key('SHP-10-list'),
        padding: const EdgeInsets.only(bottom: 24),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(16),
            child: ProfileHeader(
              signedIn: model.signedIn,
              onLogIn: model.logIn,
            ),
          ),
          if (model.signedIn) ...<Widget>[
            const _SectionTitle('Personal details'),
            _Group(
              key: const Key('SHP-10-details'),
              tiles: <Widget>[
                for (final detail in profileDetails())
                  m.ListTile(
                    key: detailKey(detail.label),
                    isThreeLine: detail.value.contains('\n'),
                    title: Text(
                      detail.label,
                      style: AppType.labelSmall.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    subtitle: Text(
                      detail.value,
                      style: AppType.bodyLarge.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (model.orders.isNotEmpty) ...<Widget>[
            const _SectionTitle('Orders'),
            _Group(
              key: const Key('SHP-10-orders'),
              tiles: <Widget>[
                for (final order in model.orders) _OrderTile(order: order),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _Group(
            tiles: <Widget>[
              m.ListTile(
                key: const Key('SHP-10-wishlist'),
                leading: const ShopIcon(ShopIcons.heart),
                title: const Text('Wishlist'),
                subtitle: Text(savedItems(model.savedCount)),
              ),
            ],
          ),
          const _SectionTitle('Preferences'),
          _Group(
            key: const Key('SHP-10-preferences'),
            tiles: <Widget>[
              _SwitchTile(
                id: 'SHP-10-dark',
                icon: ProfileIcon.moon,
                title: 'Dark theme',
                subtitle: model.followingPhone ? 'Following the phone' : null,
                value: model.dark,
                onChanged: model.setDark,
              ),
              m.ListTile(
                key: const Key('SHP-10-language-row'),
                leading: const ProfileGlyph(ProfileIcon.globe),
                title: const Text('Language'),
                trailing: _LanguageMenu(
                  rightToLeft: model.rightToLeft,
                  onChanged: model.setRightToLeft,
                ),
              ),
              _SwitchTile(
                id: 'SHP-10-notify-orders',
                icon: ProfileIcon.bell,
                title: 'Order updates',
                value: model.orderUpdates,
                onChanged: model.setOrderUpdates,
              ),
              _SwitchTile(
                id: 'SHP-10-notify-new',
                icon: ProfileIcon.bell,
                title: 'New arrivals',
                value: model.newArrivals,
                onChanged: model.setNewArrivals,
              ),
              _SwitchTile(
                id: 'SHP-10-notify-offers',
                icon: ProfileIcon.tag,
                title: 'Offers by email',
                subtitle: customer.email,
                value: model.offersByEmail,
                onChanged: model.setOffersByEmail,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 6, 32, 0),
            child: Text(
              languageFooter,
              style: AppType.bodySmall.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Group(
            tiles: <Widget>[
              m.ListTile(
                key: const Key('SHP-10-stores'),
                leading: const ProfileGlyph(ProfileIcon.store),
                title: const Text('Find a store'),
                subtitle: Text(model.storesLine),
                trailing: ProfileGlyph(
                  ProfileIcon.chevron,
                  color: palette.onSurfaceVariant,
                ),
                onTap: model.openStores,
              ),
            ],
          ),
          if (model.signedIn)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 52,
                child: m.OutlinedButton.icon(
                  key: const Key('SHP-10-logout'),
                  onPressed: model.askLogOut,
                  style: m.OutlinedButton.styleFrom(
                    foregroundColor: palette.error,
                    side: BorderSide(color: palette.outline),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.medium),
                    ),
                  ),
                  icon: ProfileGlyph(
                    ProfileIcon.logOut,
                    size: 18,
                    color: palette.error,
                  ),
                  label: const Text('Log out'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The title over a group of rows.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(32, 24, 16, 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppType.titleMedium.copyWith(
            color: Palette.of(context).onSurface,
          ),
        ),
      ),
    );
  }
}

/// Rows in a card, with a rule between them ([m.ListTile.divideTiles]).
class _Group extends StatelessWidget {
  const _Group({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return m.Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      elevation: 0,
      color: palette.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Column(
        children: m.ListTile.divideTiles(
          context: context,
          color: palette.outlineVariant,
          tiles: tiles,
        ).toList(),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: orderLabel(order),
      excludeSemantics: true,
      child: m.ListTile(
        key: Key('SHP-10-order-${order.number}'),
        leading: const ProfileGlyph(ProfileIcon.receipt),
        title: Text(order.number),
        subtitle: Text('${order.date} · ${itemCount(order.itemCount)}'),
        trailing: OrderEnd(order: order),
      ),
    );
  }
}

/// A row that is a switch: the whole row toggles it.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.id,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String id;
  final ProfileIcon icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return m.SwitchListTile(
      key: Key(id),
      secondary: ProfileGlyph(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      // The app's primary is nearly white in the dark theme, so the switch uses the accent.
      activeTrackColor: palette.accent,
      onChanged: onChanged,
    );
  }
}

/// The language: English, or Arabic, which turns the layout right to left. The text stays
/// English.
class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.rightToLeft, required this.onChanged});

  final bool rightToLeft;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return m.DropdownMenu<bool>(
      key: const Key('SHP-10-language'),
      width: 150,
      initialSelection: rightToLeft,
      requestFocusOnTap: false,
      enableFilter: false,
      textStyle: AppType.bodyMedium.copyWith(
        color: Palette.of(context).onSurface,
      ),
      inputDecorationTheme: const m.InputDecorationThemeData(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      onSelected: (value) {
        if (value != null && value != rightToLeft) {
          onChanged(value);
        }
      },
      dropdownMenuEntries: const <m.DropdownMenuEntry<bool>>[
        m.DropdownMenuEntry<bool>(
          value: false,
          label: 'English',
          labelWidget: Text('English', key: Key('SHP-10-language-en')),
        ),
        m.DropdownMenuEntry<bool>(
          value: true,
          label: arabic,
          labelWidget: Text(arabic, key: Key('SHP-10-language-ar')),
        ),
      ],
    );
  }
}
