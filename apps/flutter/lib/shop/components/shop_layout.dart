import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import 'shop_icons.dart';

/// The shop's name, as the top of its home screen writes it: SHOP and an accent dot. The shop
/// has no real name. Made of base widgets. Used as the home screen's [ShopPage.titleWidget].
class ShopWordmark extends StatelessWidget {
  const ShopWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      label: 'Shop',
      header: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'SHOP',
            style: AppType.titleMedium.copyWith(
              letterSpacing: 6,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(width: 2),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: palette.accent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

/// What a list or a page shows when it has nothing: an icon, a title, a line and an optional
/// button. Made of base widgets. Used by the empty bag, a search with no results, an empty
/// wishlist, and the screens not built yet.
class ShopEmptyState extends StatelessWidget {
  const ShopEmptyState({
    super.key,
    required this.title,
    required this.text,
    this.icon,
    this.action,
  });

  final String title;
  final String text;
  final ShopIcons? icon;

  /// A button under the text, such as "Start shopping".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            ShopIcon(icon!, size: 44, color: palette.onSurfaceVariant),
            const SizedBox(height: 12),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppType.titleLarge.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppType.bodyLarge.copyWith(color: palette.onSurfaceVariant),
          ),
          if (action != null) ...<Widget>[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// A thin rule between parts of a page. Made of base widgets.
class ShopDivider extends StatelessWidget {
  const ShopDivider({super.key, this.indent = 0});

  /// Space before the rule, at the start.
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent),
      child: SizedBox(
        height: 1,
        width: double.infinity,
        child: ColoredBox(color: Palette.of(context).outlineVariant),
      ),
    );
  }
}

/// A rule with a word in the middle, such as "or". Made of base widgets. Used by the login
/// screen.
class LabeledDivider extends StatelessWidget {
  const LabeledDivider({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      children: <Widget>[
        const Expanded(child: ShopDivider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            text,
            style: AppType.labelMedium.copyWith(
              color: palette.onSurfaceVariant,
            ),
          ),
        ),
        const Expanded(child: ShopDivider()),
      ],
    );
  }
}
