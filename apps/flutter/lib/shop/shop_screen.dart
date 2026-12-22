import 'package:flutter/widgets.dart';

import '../settings/app_settings.dart';
import '../shell/page_frame.dart';
import '../theme/palette.dart';
import '../theme/type.dart';

/// The way into the shop. The shop is not built yet; this screen holds its place.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    return PageFrame(
      title: 'Shop',
      child: Center(
        key: const Key('SHOP'),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'The ${set.label} shop is not built yet.',
            textAlign: TextAlign.center,
            style: AppType.bodyLarge.copyWith(
              color: Palette.of(context).onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
