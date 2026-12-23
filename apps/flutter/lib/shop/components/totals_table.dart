import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';
import 'shop_layout.dart';

/// Subtotal, discount, delivery and total, one under the other. The discount row shows only
/// when there is a discount, and slides in and out; a delivery of 0 says "Free". Made of base
/// widgets, the same in both sets. Work the numbers out with [ShopState.totals].
///
/// Its parts are keyed from [keyPrefix], as in the other apps: the table `keyPrefix`, the
/// discount row `'$keyPrefix-discount'` and the total `'$keyPrefix-total'`. Used by the bag
/// and the checkout's review step.
class TotalsTable extends StatelessWidget {
  const TotalsTable({
    super.key,
    required this.totals,
    required this.keyPrefix,
    this.discountLabel,
  });

  final Totals totals;
  final String keyPrefix;

  /// What the promo code gives, such as "10% off", after the word Discount.
  final String? discountLabel;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget row(String label, String value, {Color? color, Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: AppType.bodyLarge.copyWith(
                color: color ?? palette.onSurface,
              ),
            ),
          ),
          Text(
            value,
            style: AppType.bodyLarge.copyWith(
              color: color ?? palette.onSurface,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    return Column(
      key: Key(keyPrefix),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        row('Subtotal', formatPrice(totals.subtotal)),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: AlignmentDirectional.topStart,
          child: totals.discount > 0
              ? row(
                  discountLabel == null
                      ? 'Discount'
                      : 'Discount ($discountLabel)',
                  '−${formatPrice(totals.discount)}',
                  color: palette.accent,
                  key: Key('$keyPrefix-discount'),
                )
              : const SizedBox(width: double.infinity),
        ),
        row(
          'Delivery',
          totals.delivery == 0 ? 'Free' : formatPrice(totals.delivery),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: ShopDivider(),
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Total',
                style: AppType.bodyLarge.copyWith(color: palette.onSurface),
              ),
            ),
            Text(
              formatPrice(totals.total),
              key: Key('$keyPrefix-total'),
              style: AppType.titleLarge.copyWith(
                color: palette.onSurface,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
