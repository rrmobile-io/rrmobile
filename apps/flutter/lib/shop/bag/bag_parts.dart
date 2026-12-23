import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../sdk/markers.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';

// The parts of the bag under its rows: how far the bag is from free delivery, and the promo
// code.

/// How far the bag is from free delivery, in words and as a bar that fills: an
/// [m.LinearProgressIndicator] under Material, a bar made of base widgets under Cupertino, as
/// the iOS app's progress view. [amount] is the subtotal after the discount, in cents.
class FreeDeliveryHint extends StatelessWidget {
  const FreeDeliveryHint({super.key, required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final missing = freeDeliveryFrom - amount;
    final share = (amount / freeDeliveryFrom).clamp(0.0, 1.0);
    final text = missing > 0
        ? 'Add ${formatPrice(missing)} more for free delivery'
        : 'Your delivery is free';
    return Semantics(
      key: const Key('SHP-08-free-delivery'),
      label: text,
      value: '${(share * 100).round()}%',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  switch (set) {
                    CatalogSet.material => m.Icons.local_shipping_outlined,
                    CatalogSet.cupertino => c.CupertinoIcons.cube_box,
                  },
                  size: 20,
                  color: palette.onSurface,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    style: AppType.bodyMedium.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // The bar moves to its new length when the bag changes.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: share),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              builder: (context, value, _) => switch (set) {
                CatalogSet.material => m.LinearProgressIndicator(
                  value: value,
                  color: palette.primary,
                  backgroundColor: palette.surfaceVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
                CatalogSet.cupertino => ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: SizedBox(
                    height: 4,
                    child: ColoredBox(
                      color: palette.surfaceVariant,
                      child: FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: value,
                        child: ColoredBox(color: palette.primary),
                      ),
                    ),
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The promo code: a field with Apply, or the code in use with Remove. A promo code is not
/// private, so this is the one field of the shop whose text is recorded as typed: it sits in
/// [RRUnmask]. The code is tidied when it is used, not while it is typed.
///
/// Keyed as in the other apps: `SHP-08-promo` (the field), `SHP-08-promo-apply`,
/// `SHP-08-promo-error`, `SHP-08-promo-applied` and `SHP-08-promo-remove`.
class PromoCodeField extends StatefulWidget {
  const PromoCodeField({super.key});

  @override
  State<PromoCodeField> createState() => _PromoCodeFieldState();
}

class _PromoCodeFieldState extends State<PromoCodeField> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _apply() {
    final shop = ShopScope.read(context);
    final code = _text.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _error = 'Enter a code first.');
      return;
    }
    final match = findPromoCode(code);
    if (match == null) {
      setState(() => _error = '“$code” is not a valid code.');
    } else if (match.discount(shop.subtotal) == 0) {
      setState(
        () => _error = '${match.code} needs a bigger bag: ${match.label}.',
      );
    } else {
      setState(() => _error = null);
      _text.clear();
      _focus.unfocus();
      shop.setPromoCode(match);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final set = SettingsScope.setOf(context);
    final applied = ShopScope.of(context).promoCode;
    if (applied != null) {
      final ink = palette.onAccentContainer;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: DecoratedBox(
          key: const Key('SHP-08-promo-applied'),
          decoration: BoxDecoration(
            color: palette.accentContainer,
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
            child: Row(
              children: <Widget>[
                Icon(
                  switch (set) {
                    CatalogSet.material => m.Icons.local_offer_outlined,
                    CatalogSet.cupertino => c.CupertinoIcons.tag,
                  },
                  color: ink,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        applied.code,
                        style: AppType.titleMedium.copyWith(
                          fontSize: 14,
                          color: ink,
                        ),
                      ),
                      Text(
                        applied.label,
                        style: AppType.bodySmall.copyWith(color: ink),
                      ),
                    ],
                  ),
                ),
                ShopTextButton(
                  key: const Key('SHP-08-promo-remove'),
                  label: 'Remove',
                  color: ink,
                  onPressed: () => ShopScope.read(context).setPromoCode(null),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RRUnmask(
            child: ShopTextField(
              keyPrefix: 'SHP-08-promo',
              label: 'Promo code',
              controller: _text,
              focusNode: _focus,
              error: _error,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              autofillHints: const <String>[],
              textInputAction: TextInputAction.done,
              onChanged: (value) {
                if (value.isNotEmpty && _error != null) {
                  setState(() => _error = null);
                }
              },
              onSubmitted: (_) => _apply(),
              trailing: ShopTextButton(
                key: const Key('SHP-08-promo-apply'),
                label: 'Apply',
                onPressed: _apply,
              ),
            ),
          ),
          if (_error == null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, top: 4),
              child: Text(
                'Try ${promoCodes.first.code}.',
                key: const Key('SHP-08-promo-hint'),
                style: AppType.bodySmall.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
