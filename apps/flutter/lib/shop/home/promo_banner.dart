import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';

/// The home screen's sale banner, in ink with the accent: a line, a title and a pill, with a
/// photo at the end. The whole card is one button, keyed `SHP-04-banner`, as in the other
/// apps. Made of base widgets and the set's [ShopTappable].
class PromoBanner extends StatelessWidget {
  const PromoBanner({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final radius = BorderRadius.circular(AppRadius.large);
    return ShopTappable(
      key: const Key('SHP-04-banner'),
      onTap: onTap,
      borderRadius: radius,
      semanticLabel: 'Mid-season sale: up to 30% off shirts',
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: palette.primary,
          child: ConstrainedBox(
            // As wide as the page, and at least as high as the other apps' banner; taller
            // when the text grows.
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 150,
            ),
            child: Stack(
              children: <Widget>[
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  width: 130,
                  child: ExcludeSemantics(
                    child: ShopImage(slot: 'banner-01', padding: 8),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    20,
                    20,
                    138,
                    20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'MID-SEASON SALE',
                        style: AppType.labelMedium.copyWith(
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Up to 30% off shirts',
                        style: AppType.titleLarge.copyWith(
                          color: palette.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            'Shop the sale',
                            style: AppType.labelLarge.copyWith(
                              color: palette.onAccent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
