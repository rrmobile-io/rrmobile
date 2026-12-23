import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';

/// A bag row that slides open, with `flutter_slidable`: from the start edge it shows Save for
/// later, from the end edge Remove. A tap on the action does it; a slide past half the row
/// does it at once, as a full swipe does in the other apps.
///
/// Under Material the actions are the package's [SlidableAction]s, which are Material
/// buttons. Under Cupertino they are made of base widgets inside the same [ActionPane], so no
/// Material is in the tree.
///
/// Keyed as in the other apps: the row `SHP-08-row-<id>`, its actions `-save` and
/// `-swipe-remove`.
class SwipeableBagRow extends StatelessWidget {
  const SwipeableBagRow({
    super.key,
    required this.line,
    required this.onSave,
    required this.onRemove,
  });

  final BagLine line;
  final VoidCallback onSave;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final id = line.id;
    return Slidable(
      key: Key('SHP-08-row-$id'),
      groupTag: 'SHP-08',
      startActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.3,
        dismissible: DismissiblePane(
          dismissThreshold: 0.5,
          onDismissed: onSave,
        ),
        children: <Widget>[
          _SlideAction(
            key: Key('SHP-08-row-$id-save'),
            set: set,
            label: 'Save for later',
            icon: switch (set) {
              CatalogSet.material => m.Icons.favorite,
              CatalogSet.cupertino => c.CupertinoIcons.heart_fill,
            },
            color: palette.accent,
            ink: palette.onAccent,
            onPressed: onSave,
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.3,
        dismissible: DismissiblePane(
          dismissThreshold: 0.5,
          onDismissed: onRemove,
        ),
        children: <Widget>[
          _SlideAction(
            key: Key('SHP-08-row-$id-swipe-remove'),
            set: set,
            label: 'Remove',
            icon: switch (set) {
              CatalogSet.material => m.Icons.delete_outline,
              CatalogSet.cupertino => c.CupertinoIcons.delete,
            },
            color: palette.error,
            ink: palette.onError,
            onPressed: onRemove,
          ),
        ],
      ),
      child: BagRow(line: line, onRemove: onRemove),
    );
  }
}

/// One action of a sliding row.
class _SlideAction extends StatelessWidget {
  const _SlideAction({
    super.key,
    required this.set,
    required this.label,
    required this.icon,
    required this.color,
    required this.ink,
    required this.onPressed,
  });

  final CatalogSet set;
  final String label;
  final IconData icon;
  final Color color;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    switch (set) {
      case CatalogSet.material:
        return SlidableAction(
          onPressed: (_) => onPressed(),
          backgroundColor: color,
          foregroundColor: ink,
          icon: icon,
          label: label,
        );
      case CatalogSet.cupertino:
        return Expanded(
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onPressed,
              child: ColoredBox(
                color: color,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(icon, color: ink, size: 22),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppType.labelMedium.copyWith(color: ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
    }
  }
}

/// One product in the bag: photo, brand, name, colour and size, the row's price, a remove
/// button and the quantity. A tap on the photo opens the product, and the photo grows into
/// the details screen. Under Material a row of the shop's own, as in the Android app; under
/// Cupertino a [c.CupertinoListTile].
class BagRow extends StatelessWidget {
  const BagRow({super.key, required this.line, required this.onRemove});

  final BagLine line;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final item = line.product;
    final id = line.id;
    final from = 'bag-$id';
    final photo = ShopTappable(
      semanticLabel: item.name,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      onTap: () => openDetails(context, item.number, from: from),
      child: SizedBox.square(
        dimension: 88,
        child: ShopImage(
          url: item.photos.first,
          padding: 6,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          heroTag: productHeroTag(item.number, from),
        ),
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          item.brand.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.labelSmall.copyWith(color: palette.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.titleMedium.copyWith(
            fontSize: 14,
            color: palette.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${line.color} · ${line.size}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.bodySmall.copyWith(color: palette.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        Text(
          formatPrice(line.total),
          key: Key('SHP-08-row-$id-total'),
          style: AppType.titleMedium.copyWith(
            fontSize: 14,
            color: palette.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    final end = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _RemoveButton(
          key: Key('SHP-08-row-$id-remove'),
          label: 'Remove ${item.name}',
          onPressed: onRemove,
        ),
        QuantityStepper(
          keyPrefix: 'SHP-08-row-$id-quantity',
          quantity: line.quantity,
          onChanged: (quantity) =>
              ShopScope.read(context).setQuantity(id, quantity),
        ),
      ],
    );
    switch (set) {
      case CatalogSet.material:
        return ColoredBox(
          color: palette.background,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: <Widget>[
                photo,
                const SizedBox(width: 12),
                Expanded(child: text),
                end,
              ],
            ),
          ),
        );
      case CatalogSet.cupertino:
        return c.CupertinoListTile(
          backgroundColor: palette.background,
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 8, 10),
          leadingSize: 88,
          leadingToTitle: 12,
          leading: photo,
          title: text,
          trailing: end,
        );
    }
  }
}

/// The trash button at the end of a row: an [m.IconButton] or a [c.CupertinoButton].
class _RemoveButton extends StatelessWidget {
  const _RemoveButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.IconButton(
          tooltip: label,
          onPressed: onPressed,
          icon: Icon(
            m.Icons.delete_outline,
            color: palette.onSurfaceVariant,
            size: 22,
          ),
        );
      case CatalogSet.cupertino:
        return Semantics(
          label: label,
          button: true,
          excludeSemantics: true,
          child: c.CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(40, 40),
            onPressed: onPressed,
            child: Icon(
              c.CupertinoIcons.delete,
              color: palette.onSurfaceVariant,
              size: 20,
            ),
          ),
        );
    }
  }
}
