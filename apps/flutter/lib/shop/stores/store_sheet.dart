import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';

/// The list of stores in the sheet over the map: how many there are and how many are open,
/// then a row per store. A tap on a row selects the store, which moves the map; the round
/// button at the end asks for directions. With [choosing], the selected store gets a button
/// that picks it for the checkout.
///
/// The sheet is a [m.Material] under Material, so the rows' ink shows on it, and a box of base
/// widgets under Cupertino, with [c.CupertinoListTile] rows. [controller] is the
/// [DraggableScrollableSheet]'s, so dragging the list moves the sheet first.
class StoreSheet extends StatelessWidget {
  const StoreSheet({
    super.key,
    required this.controller,
    required this.selectedId,
    required this.choosing,
    required this.onSelect,
    required this.onDirections,
    required this.onChoose,
  });

  final ScrollController controller;
  final String? selectedId;
  final bool choosing;
  final ValueChanged<String> onSelect;
  final ValueChanged<Store> onDirections;
  final ValueChanged<Store> onChoose;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final openCount = stores.where((store) => store.openNow).length;
    final list = CustomScrollView(
      key: const Key('SHP-11-list'),
      controller: controller,
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // The handle that says the sheet can be dragged.
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${stores.length} stores near you',
                      style: AppType.titleLarge.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$openCount open now',
                      style: AppType.bodyMedium.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SliverList.list(
          children: <Widget>[
            for (final store in stores) ...<Widget>[
              _StoreRow(
                store: store,
                selected: store.id == selectedId,
                onSelect: () => onSelect(store.id),
                onDirections: () => onDirections(store),
              ),
              if (choosing && store.id == selectedId)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: ShopPrimaryButton(
                    key: Key('SHP-11-choose-${store.id}'),
                    label: store.openNow
                        ? 'Pick up at ${store.name}'
                        : 'Closed today, choose another store',
                    onPressed: store.openNow ? () => onChoose(store) : null,
                  ),
                ),
            ],
          ],
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
    const radius = BorderRadius.vertical(top: Radius.circular(AppRadius.large));
    return switch (set) {
      CatalogSet.material => m.Material(
        key: const Key('SHP-11-sheet'),
        color: palette.surfaceContainerLow,
        elevation: 3,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: list,
      ),
      CatalogSet.cupertino => DecoratedBox(
        key: const Key('SHP-11-sheet'),
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: radius,
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x29000000),
              blurRadius: 12,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: ClipRRect(borderRadius: radius, child: list),
      ),
    };
  }
}

/// A store in the sheet: whether it is open and its hours, its name, its street and how far it
/// is, and the directions button.
class _StoreRow extends StatelessWidget {
  const _StoreRow({
    required this.store,
    required this.selected,
    required this.onSelect,
    required this.onDirections,
  });

  final Store store;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final status = Text(
      store.openNow ? 'Open now · ${store.hours}' : 'Closed · ${store.hours}',
      style: AppType.labelSmall.copyWith(
        color: store.openNow ? palette.onSurface : palette.error,
      ),
    );
    final name = Text(
      store.name,
      style: AppType.bodyLarge.copyWith(color: palette.onSurface),
    );
    final street = Text(
      '${store.street} · ${store.distance}',
      style: AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
    );
    final directionsLabel = 'Directions to ${store.name}';
    switch (set) {
      case CatalogSet.material:
        return m.ListTile(
          key: Key('SHP-11-store-${store.id}'),
          selected: selected,
          selectedTileColor: palette.secondaryContainer,
          onTap: onSelect,
          leading: Icon(
            m.Icons.storefront_outlined,
            color: palette.onSurfaceVariant,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[status, name],
          ),
          subtitle: street,
          trailing: m.IconButton.filledTonal(
            key: Key('SHP-11-directions-${store.id}'),
            tooltip: directionsLabel,
            onPressed: onDirections,
            icon: const Icon(m.Icons.directions_outlined),
          ),
        );
      case CatalogSet.cupertino:
        return Semantics(
          selected: selected,
          child: c.CupertinoListTile(
            key: Key('SHP-11-store-${store.id}'),
            backgroundColor: selected
                ? palette.secondaryContainer.withValues(alpha: 0.6)
                : null,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
            leadingSize: 28,
            onTap: onSelect,
            leading: Icon(
              c.CupertinoIcons.building_2_fill,
              color: palette.onSurfaceVariant,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[status, const SizedBox(height: 2), name],
            ),
            subtitle: street,
            trailing: Semantics(
              label: directionsLabel,
              button: true,
              excludeSemantics: true,
              child: c.CupertinoButton(
                key: Key('SHP-11-directions-${store.id}'),
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                color: palette.secondaryContainer,
                borderRadius: BorderRadius.circular(22),
                onPressed: onDirections,
                child: Icon(
                  c.CupertinoIcons.arrow_turn_up_right,
                  size: 20,
                  color: palette.onSecondaryContainer,
                ),
              ),
            ),
          ),
        );
    }
  }
}
