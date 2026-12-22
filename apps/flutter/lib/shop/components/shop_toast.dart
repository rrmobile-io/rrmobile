import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';

/// Shows a short message at the bottom of the screen, with at most one action such as Undo,
/// for [duration]. A new message takes the old one's place.
///
/// Under Material it is a [m.SnackBar] of the screen's own messenger, so it sits above the
/// page's bottom bar. Under Cupertino, which has no snackbar, it is a toast made of base
/// widgets in the page's [Overlay] (see [ShopToastLayer]); outside a shop page, such as in a
/// sheet, it uses the navigator's overlay. Call it with the screen's own context, or any
/// context under it: every shop route puts a [ShopToastHost] above its screen for this. The
/// message has the key `SHOP-snackbar` and its action `SHOP-snackbar-action`, in both sets,
/// as in the other apps.
///
/// Used by the product details screen (added to the bag, with Undo), the bag (removed, with
/// Undo; promo code applied) and any screen that confirms what a tap did.
void showShopToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 3),
}) {
  switch (SettingsScope.setOf(context)) {
    case CatalogSet.material:
      final messenger = m.ScaffoldMessenger.maybeOf(context);
      if (messenger == null) {
        return;
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          m.SnackBar(
            key: const Key('SHOP-snackbar'),
            content: Text(message),
            duration: duration,
            // A snackbar with an action stays until it is dismissed, unless told otherwise.
            // The shop's goes away after its time, with or without an action, as in the
            // other apps.
            persist: false,
            behavior: m.SnackBarBehavior.floating,
            action: actionLabel == null
                ? null
                : m.SnackBarAction(
                    key: const Key('SHOP-snackbar-action'),
                    label: actionLabel,
                    onPressed: onAction ?? () {},
                  ),
          ),
        );
    case CatalogSet.cupertino:
      final layer = _layerFor(context);
      final notice = _Notice(
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
      );
      if (layer != null) {
        layer._controller.show(layer._overlayKey.currentState!, notice, 0);
      } else {
        final overlay = Overlay.maybeOf(context);
        if (overlay != null) {
          _ToastController.fallback.show(
            overlay,
            notice,
            MediaQuery.paddingOf(context).bottom,
          );
        }
      }
  }
}

/// Takes the shop toast of [context]'s page off the screen, if one shows.
void hideShopToast(BuildContext context) {
  switch (SettingsScope.setOf(context)) {
    case CatalogSet.material:
      m.ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    case CatalogSet.cupertino:
      final layer = _layerFor(context);
      (layer?._controller ?? _ToastController.fallback).hide();
  }
}

/// The toast layer of the page [context] is in: the one around it, or the one its screen's
/// host knows.
ShopToastLayerState? _layerFor(BuildContext context) {
  final layer = context.findAncestorStateOfType<ShopToastLayerState>();
  if (layer != null && layer._overlayKey.currentState != null) {
    return layer;
  }
  final hosted = context.findAncestorStateOfType<ShopToastHostState>()?._layer;
  return hosted?._overlayKey.currentState == null ? null : hosted;
}

/// What every shop route puts above its screen, so [showShopToast] works with the screen's
/// own context, which is above the screen's [ShopPage]. Under Material it is the screen's
/// [m.ScaffoldMessenger]; under Cupertino it knows the page's [ShopToastLayer]. The routes add
/// it; a screen does not.
class ShopToastHost extends StatefulWidget {
  const ShopToastHost({super.key, required this.child});

  final Widget child;

  @override
  State<ShopToastHost> createState() => ShopToastHostState();
}

/// The state of [ShopToastHost]. Public only so [showShopToast] can find it.
class ShopToastHostState extends State<ShopToastHost> {
  ShopToastLayerState? _layer;

  @override
  Widget build(BuildContext context) {
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.ScaffoldMessenger(child: widget.child),
      CatalogSet.cupertino => widget.child,
    };
  }
}

/// The layer a Cupertino shop page puts over its body for [showShopToast]: an [Overlay] of the
/// page's own, the size of the body, so a toast sits above the page's bottom bar. The shop's
/// page frame adds it; a screen does not.
class ShopToastLayer extends StatefulWidget {
  const ShopToastLayer({super.key, required this.child});

  final Widget child;

  @override
  State<ShopToastLayer> createState() => ShopToastLayerState();
}

/// The state of [ShopToastLayer]. Public only so [showShopToast] can find it.
class ShopToastLayerState extends State<ShopToastLayer> {
  final GlobalKey<OverlayState> _overlayKey = GlobalKey<OverlayState>();
  final _ToastController _controller = _ToastController();
  late final OverlayEntry _content = OverlayEntry(
    builder: (context) => widget.child,
  );
  ShopToastHostState? _host;

  @override
  void initState() {
    super.initState();
    _host = context.findAncestorStateOfType<ShopToastHostState>();
    _host?._layer = this;
  }

  @override
  void didUpdateWidget(ShopToastLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child != widget.child) {
      _content.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    if (_host?._layer == this) {
      _host?._layer = null;
    }
    _controller.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Overlay(key: _overlayKey, initialEntries: <OverlayEntry>[_content]);
  }
}

class _Notice {
  const _Notice({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
}

/// One toast at a time in one overlay, taken away when its time is up.
class _ToastController {
  static final _ToastController fallback = _ToastController();

  OverlayEntry? _entry;
  OverlayState? _overlay;
  Timer? _timer;

  void show(OverlayState overlay, _Notice notice, double bottomInset) {
    hide();
    final entry = OverlayEntry(
      builder: (context) => PositionedDirectional(
        start: 16,
        end: 16,
        bottom: 12 + bottomInset,
        child: _ToastView(
          notice: notice,
          onAction: () {
            notice.onAction?.call();
            hide();
          },
        ),
      ),
    );
    _entry = entry;
    _overlay = overlay;
    overlay.insert(entry);
    _timer = Timer(notice.duration, hide);
  }

  void hide() {
    _timer?.cancel();
    _timer = null;
    final entry = _entry;
    final overlay = _overlay;
    _entry = null;
    _overlay = null;
    // An overlay that is gone took its entries with it.
    if (entry != null && overlay != null && overlay.mounted) {
      entry
        ..remove()
        ..dispose();
    }
  }
}

/// The Cupertino toast: the message on the inverse surface, with its action in the accent.
class _ToastView extends StatelessWidget {
  const _ToastView({required this.notice, required this.onAction});

  final _Notice notice;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 24),
          child: child,
        ),
      ),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          key: const Key('SHOP-snackbar'),
          decoration: BoxDecoration(
            color: palette.inverseSurface,
            borderRadius: BorderRadius.circular(AppRadius.small),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    notice.message,
                    style: AppType.bodyMedium.copyWith(
                      color: palette.inverseOnSurface,
                    ),
                  ),
                ),
                if (notice.actionLabel != null) ...<Widget>[
                  const SizedBox(width: 12),
                  GestureDetector(
                    key: const Key('SHOP-snackbar-action'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onAction,
                    child: Semantics(
                      button: true,
                      child: Text(
                        notice.actionLabel!,
                        style: AppType.labelLarge.copyWith(
                          color: palette.accentOnInverse,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
