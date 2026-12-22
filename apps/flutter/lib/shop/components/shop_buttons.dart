import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import 'shop_icons.dart';

// The shop's buttons. Each is the button of the set in force, styled as the other apps' shop:
// ink, 56 points high, with the medium corner. The key a caller gives goes on the button.

const double _buttonHeight = 56;

/// The shop's main button: filled with ink, as wide as its container. With [loading] it shows
/// the set's spinner in place of its label and takes no taps. Under Material an
/// [m.FilledButton], under Cupertino a [c.CupertinoButton.filled]. Used for Log in, Create
/// account, Add to bag, Checkout, Place order and the like.
class ShopPrimaryButton extends StatelessWidget {
  const ShopPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;

  /// Null turns the button off.
  final VoidCallback? onPressed;
  final ShopIcons? icon;
  final bool loading;

  /// As wide as the container, or as wide as the label.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final child = loading
        ? ShopLoadingIndicator(color: palette.onPrimary, size: 20)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon!.of(set), size: 18, color: palette.onPrimary),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.labelLarge.copyWith(color: palette.onPrimary),
                ),
              ),
            ],
          );
    final pressed = loading ? null : onPressed;
    final Widget button = switch (set) {
      CatalogSet.material => m.FilledButton(
        onPressed: pressed,
        style: m.FilledButton.styleFrom(
          minimumSize: const Size(64, _buttonHeight),
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          disabledBackgroundColor: palette.primary.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
        ),
        child: child,
      ),
      CatalogSet.cupertino => c.CupertinoButton.filled(
        onPressed: pressed,
        minimumSize: const Size(64, _buttonHeight),
        color: palette.primary,
        disabledColor: palette.primary.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: child,
      ),
    };
    return Semantics(
      label: loading ? label : null,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// The shop's second button: an outline, as wide as its container. Under Material an
/// [m.OutlinedButton]; under Cupertino a [c.CupertinoButton] inside a drawn outline. Used for
/// Continue as guest, Back in the checkout, View orders and the like.
class ShopOutlinedButton extends StatelessWidget {
  const ShopOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final text = Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: AppType.labelLarge.copyWith(color: palette.primary),
    );
    final Widget button = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.OutlinedButton(
        onPressed: onPressed,
        style: m.OutlinedButton.styleFrom(
          minimumSize: const Size(64, _buttonHeight),
          side: BorderSide(color: palette.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
        ),
        child: text,
      ),
      CatalogSet.cupertino => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: palette.outline),
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
        child: c.CupertinoButton(
          onPressed: onPressed,
          minimumSize: const Size(64, _buttonHeight - 2),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: text,
        ),
      ),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// A button that is only its text, for links such as "Forgot password?" and "See all".
/// Under Material an [m.TextButton]; under Cupertino a [c.CupertinoButton] with no fill.
class ShopTextButton extends StatelessWidget {
  const ShopTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;

  /// An icon after the label, such as [ShopIcons.arrowForward].
  final ShopIcons? icon;

  /// The text's color; the ink by default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final tint = color ?? palette.primary;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Flexible(
          child: Text(label, style: AppType.labelLarge.copyWith(color: tint)),
        ),
        if (icon != null) ...<Widget>[
          const SizedBox(width: 4),
          Icon(icon!.of(set), size: 16, color: tint),
        ],
      ],
    );
    return switch (set) {
      CatalogSet.material => m.TextButton(
        onPressed: onPressed,
        style: m.TextButton.styleFrom(foregroundColor: tint),
        child: child,
      ),
      CatalogSet.cupertino => c.CupertinoButton(
        onPressed: onPressed,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        minimumSize: const Size(44, 44),
        child: child,
      ),
    };
  }
}

/// A small tonal button, such as "Use the test card" or "Clear filters". Under Material an
/// [m.FilledButton.tonal]; under Cupertino a [c.CupertinoButton.tinted].
class ShopTonalButton extends StatelessWidget {
  const ShopTonalButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final text = Text(
      label,
      style: AppType.labelLarge.copyWith(color: palette.onSecondaryContainer),
    );
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.FilledButton.tonal(
        onPressed: onPressed,
        style: m.FilledButton.styleFrom(
          backgroundColor: palette.secondaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
        ),
        child: text,
      ),
      CatalogSet.cupertino => c.CupertinoButton.tinted(
        onPressed: onPressed,
        color: palette.secondaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        borderRadius: BorderRadius.circular(AppRadius.small),
        sizeStyle: c.CupertinoButtonSize.medium,
        child: text,
      ),
    };
  }
}

/// The set's spinner: an [m.CircularProgressIndicator] or a [c.CupertinoActivityIndicator].
/// It turns for as long as it is on screen, so show it only while something loads: a button
/// that waits, the listing's next page, a pull to refresh.
class ShopLoadingIndicator extends StatelessWidget {
  const ShopLoadingIndicator({super.key, this.color, this.size = 28});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: switch (SettingsScope.setOf(context)) {
          CatalogSet.material => SizedBox.square(
            dimension: size * 0.8,
            child: m.CircularProgressIndicator(
              strokeWidth: 2.5,
              color: color ?? palette.primary,
            ),
          ),
          CatalogSet.cupertino => c.CupertinoActivityIndicator(
            color: color,
            radius: size / 2.5,
          ),
        },
      ),
    );
  }
}
