import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import 'shop_toast.dart';

/// The frame of every shop screen: a bar with a title, a back button and actions, the body,
/// and an optional bar pinned under the body.
///
/// Under Material it is a [m.Scaffold] with an [m.AppBar]; the route's [ShopToastHost] above
/// it gives it a messenger of its own, so [showShopToast] shows above this page's bottom bar.
/// Under Cupertino it is a
/// [c.CupertinoPageScaffold] with a [c.CupertinoNavigationBar], and its body sits in a
/// [ShopToastLayer]. The back button is the set's own and shows wherever the page can go back;
/// give [leading] to put something else there, such as [LeaveShopButton] on the login and home
/// screens.
///
/// Every shop screen uses it. Give the page `Key('SHP-07')` style keys through [key]; the bar
/// gets `'$keyPrefix-bar'` when [keyPrefix] is set.
class ShopPage extends StatelessWidget {
  const ShopPage({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.actions = const <Widget>[],
    this.bottomBar,
    this.showBar = true,
    this.keyPrefix,
    required this.body,
  });

  /// The bar's title. [titleWidget] wins when both are given.
  final String? title;

  /// A title that is not plain text, such as [ShopWordmark].
  final Widget? titleWidget;

  /// What goes where the back button would be. Null for the set's own back button.
  final Widget? leading;

  /// Buttons at the end of the bar, such as [ShopBarButton]s, [BagBarButton] and
  /// [ShopSettingsButton].
  final List<Widget> actions;

  /// A bar under the body that does not scroll, such as [ShopBottomBar] with the details
  /// screen's Add to bag, or the bag's Checkout.
  final Widget? bottomBar;

  /// False for a screen with no bar at all, such as the photo search's camera.
  final bool showBar;

  /// Starts the keys of the frame's parts, such as `SHP-07`.
  final String? keyPrefix;

  final Widget body;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final barKey = keyPrefix == null ? null : Key('$keyPrefix-bar');
    final titleChild = titleWidget ?? (title == null ? null : Text(title!));
    final content = DefaultTextStyle.merge(
      style: TextStyle(color: palette.onSurface),
      child: body,
    );
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.Scaffold(
          appBar: !showBar
              ? null
              : m.AppBar(
                  key: barKey,
                  title: titleChild,
                  centerTitle: titleWidget != null,
                  leading: leading,
                  actions: <Widget>[...actions, const SizedBox(width: 4)],
                ),
          body: SafeArea(
            top: !showBar,
            bottom: bottomBar == null,
            child: content,
          ),
          bottomNavigationBar: bottomBar,
        );
      case CatalogSet.cupertino:
        return c.CupertinoPageScaffold(
          navigationBar: !showBar
              ? null
              : c.CupertinoNavigationBar(
                  key: barKey,
                  middle: titleChild,
                  leading: leading,
                  trailing: actions.isEmpty
                      ? null
                      : Row(mainAxisSize: MainAxisSize.min, children: actions),
                ),
          child: Column(
            children: <Widget>[
              Expanded(
                child: SafeArea(
                  bottom: bottomBar == null,
                  child: ShopToastLayer(child: content),
                ),
              ),
              ?bottomBar,
            ],
          ),
        );
    }
  }
}

/// A bar pinned under a page's body, for the details screen's Add to bag and the bag's
/// Checkout: an [m.BottomAppBar] under Material, and a bar made of base widgets under
/// Cupertino, with a hairline on top and the bar color of the theme. It keeps clear of the
/// home indicator. Pass it as [ShopPage.bottomBar].
class ShopBottomBar extends StatelessWidget {
  const ShopBottomBar({super.key, required this.child});

  /// The bar's content, usually a [Row] of a price and a [ShopPrimaryButton].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.BottomAppBar(
          height: null,
          padding: EdgeInsets.zero,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: child,
            ),
          ),
        );
      case CatalogSet.cupertino:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            border: Border(
              top: BorderSide(color: palette.outlineVariant, width: 0.5),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: child,
            ),
          ),
        );
    }
  }
}

/// An icon button for a page's bar, with an optional number on it. Under Material it is an
/// [m.IconButton] with an [m.Badge]; under Cupertino a [c.CupertinoButton] with a [ShopBadge].
/// The key goes on the button. Used by [BagBarButton], [ShopSettingsButton], [LeaveShopButton]
/// and any screen's own bar action (the listing's sort, the size guide's close).
class ShopBarButton extends StatelessWidget {
  const ShopBarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = 0,
  });

  /// The glyph, such as [m.Icons.tune] or [c.CupertinoIcons.slider_horizontal_3]; use
  /// `ShopIcons.x.of(set)` to pick it by set.
  final IconData icon;

  /// What a screen reader says, and the Material tooltip.
  final String label;
  final VoidCallback? onPressed;

  /// A number on the icon; nothing shows for 0.
  final int badge;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final glyph = ShopBadge(
      count: badge,
      child: Icon(icon, color: palette.onSurface, size: 24),
    );
    final semantic = badge > 0 ? '$label, $badge' : label;
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.IconButton(
          tooltip: semantic,
          onPressed: onPressed,
          icon: glyph,
        );
      case CatalogSet.cupertino:
        return Semantics(
          label: semantic,
          button: true,
          excludeSemantics: true,
          child: c.CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(36, 36),
            onPressed: onPressed,
            child: glyph,
          ),
        );
    }
  }
}

/// A number in a small pill over the corner of [child], or a dot with [dot]. Nothing shows
/// for a count of 0 and no dot. Under Material it is an [m.Badge]; under Cupertino a pill made
/// of base widgets, in the accent. Used by the bag tab, [ShopBarButton] and the profile tab's
/// wishlist dot.
class ShopBadge extends StatelessWidget {
  const ShopBadge({
    super.key,
    required this.count,
    required this.child,
    this.dot = false,
  });

  final int count;
  final Widget child;

  /// A dot with no number, shown when [count] is 0.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final visible = count > 0 || dot;
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.Badge(
          isLabelVisible: visible,
          backgroundColor: palette.accent,
          textColor: palette.onAccent,
          label: count > 0 ? Text('$count') : null,
          child: child,
        );
      case CatalogSet.cupertino:
        if (!visible) {
          return child;
        }
        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            child,
            PositionedDirectional(
              top: count > 0 ? -4 : -1,
              end: count > 0 ? -8 : -1,
              child: Container(
                constraints: BoxConstraints(
                  minWidth: count > 0 ? 16 : 8,
                  minHeight: count > 0 ? 16 : 8,
                ),
                padding: EdgeInsets.symmetric(horizontal: count > 0 ? 4 : 0),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: count > 0
                    ? Text(
                        '$count',
                        style: AppType.labelSmall.copyWith(
                          color: palette.onAccent,
                          fontSize: 10,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
            ),
          ],
        );
    }
  }
}
