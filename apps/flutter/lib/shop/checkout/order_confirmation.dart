import 'package:flutter/widgets.dart';
import 'package:lottie/lottie.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_account.dart';
import '../data/shop_data.dart';
import '../data/shop_state.dart';

/// What the checkout shows once the order is placed: a Lottie animation that draws a check
/// mark once, the order number, and the way back to the shop. A recorder gets no structure from
/// the animation, which is painted frame by frame: it must show a placeholder.
///
/// Lottie is drawn by Flutter from a JSON file of the app's own, so it needs no plugin. If the
/// file cannot be read, a plain box with a sentence stands in for it.
class OrderConfirmation extends StatelessWidget {
  const OrderConfirmation({
    super.key,
    required this.order,
    required this.onContinueShopping,
    required this.onViewOrders,
  });

  final Order order;
  final VoidCallback onContinueShopping;
  final VoidCallback onViewOrders;

  static const double _size = 180;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final signedIn = ShopScope.of(context).signedIn;
    return SingleChildScrollView(
      key: const Key('SHP-09-confirmation'),
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: ExcludeSemantics(
              child: SizedBox.square(
                key: const Key('SHP-09-animation'),
                dimension: _size,
                child: Lottie.asset(
                  'assets/shop/order_confirmed.json',
                  width: _size,
                  height: _size,
                  // Plays once, when the order is placed, as in the other apps.
                  repeat: false,
                  // The animation's own colours are replaced by the theme's.
                  delegates: LottieDelegates(
                    values: <ValueDelegate<Object>>[
                      ValueDelegate.color(const <String>[
                        'circle',
                        '**',
                      ], value: palette.primary),
                      ValueDelegate.strokeColor(const <String>[
                        'ring',
                        '**',
                      ], value: palette.primary),
                      ValueDelegate.strokeColor(const <String>[
                        'check',
                        '**',
                      ], value: palette.onPrimary),
                    ],
                  ),
                  errorBuilder: (context, error, stack) => DecoratedBox(
                    key: const Key('SHP-09-animation-missing'),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'The animation could not be shown.',
                          textAlign: TextAlign.center,
                          style: AppType.bodySmall.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            signedIn ? 'Thank you, ${customer.firstName}' : 'Thank you',
            textAlign: TextAlign.center,
            style: AppType.titleLarge.copyWith(
              fontSize: 28,
              height: 1.25,
              fontWeight: FontWeight.w400,
              color: palette.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Order ${order.number} is confirmed: ${order.itemCount} items, ${formatPrice(order.total)}.',
            key: const Key('SHP-09-order-number'),
            textAlign: TextAlign.center,
            style: AppType.bodyLarge.copyWith(color: palette.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            signedIn
                ? 'A receipt is on its way to ${customer.email}.'
                : 'Keep the order number to track it.',
            textAlign: TextAlign.center,
            style: AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          ShopPrimaryButton(
            key: const Key('SHP-09-continue-shopping'),
            label: 'Continue shopping',
            onPressed: onContinueShopping,
          ),
          // A guest has no account to keep orders in.
          if (signedIn) ...<Widget>[
            const SizedBox(height: 8),
            ShopOutlinedButton(
              key: const Key('SHP-09-view-orders'),
              label: 'See your orders',
              onPressed: onViewOrders,
            ),
          ],
        ],
      ),
    );
  }
}
