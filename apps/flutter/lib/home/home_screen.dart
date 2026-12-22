import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../catalog/catalog_set.dart';
import '../catalog/sections.dart';
import '../catalog/sections/index.dart';
import '../settings/app_settings.dart';
import '../shell/controls.dart';
import '../shell/page_frame.dart';
import '../theme/palette.dart';
import '../theme/type.dart';

/// The first screen: the switch between the two widget sets, and the way into the shop, the
/// catalog and the settings.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final set = settings.set;
    final palette = Palette.of(context);
    var rows = 0;
    for (final section in builtSections.values) {
      rows += section.rowsIn(set).length;
    }
    return PageFrame(
      title: 'Home',
      bar: false,
      child: SingleChildScrollView(
        key: const Key('HOME'),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'EXAMPLE APP',
              style: AppType.labelLarge.copyWith(
                color: palette.accent,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Flutter,\n${set.label}.',
              key: const Key('HOME-headline'),
              style: AppType.displaySmall.copyWith(color: palette.onSurface),
            ),
            const SizedBox(height: 12),
            Text(
              'Two ways to exercise the recorder: a realistic shop, and a catalog of every '
              'Flutter element. Each is built with Material and with Cupertino.',
              style: AppType.bodyLarge.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SetChoice<CatalogSet>(
                key: const Key('HOME-set'),
                value: set,
                options: <CatalogSet, String>{
                  for (final option in CatalogSet.values) option: option.label,
                },
                onChanged: (chosen) {
                  settings.set = chosen;
                  context.go('/${chosen.name}');
                },
              ),
            ),
            const SizedBox(height: 20),
            _HomeCard(
              key: const Key('HOME-shop'),
              kicker: 'REALISTIC FLOW',
              title: 'Shop',
              caption: 'Clothes, shoes and accessories. Starts at login.',
              container: palette.primary,
              content: palette.onPrimary,
              onTap: () => context.go('/${set.name}/shop'),
            ),
            const SizedBox(height: 16),
            _HomeCard(
              key: const Key('HOME-catalog'),
              kicker: '${catalogSections.length} SECTIONS, $rows ELEMENTS',
              title: 'Catalog',
              caption: 'Every ${set.label} element, one section at a time.',
              container: palette.surfaceContainerHigh,
              content: palette.onSurface,
              onTap: () => context.go('/${set.name}/catalog'),
            ),
            const SizedBox(height: 16),
            _HomeCard(
              key: const Key('HOME-settings'),
              kicker: 'THIS APP',
              title: 'Settings',
              caption: 'Theme, text size, layout direction and the recording.',
              container: palette.surfaceContainerLow,
              content: palette.onSurface,
              tall: false,
              onTap: () => context.go('/${set.name}/settings'),
            ),
            const SizedBox(height: 20),
            Text(
              '${builtSections.length} of ${catalogSections.length} catalog sections are '
              'built. The app does not record itself yet: the Flutter SDK is not built.',
              style: AppType.bodySmall.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeCard extends StatefulWidget {
  const _HomeCard({
    super.key,
    required this.kicker,
    required this.title,
    required this.caption,
    required this.container,
    required this.content,
    required this.onTap,
    this.tall = true,
  });

  final String kicker;
  final String title;
  final String caption;
  final Color container;
  final Color content;
  final VoidCallback onTap;
  final bool tall;

  @override
  State<_HomeCard> createState() => _HomeCardState();
}

class _HomeCardState extends State<_HomeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: Opacity(
          opacity: _pressed ? 0.85 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.container,
              borderRadius: BorderRadius.circular(AppRadius.large),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    widget.kicker,
                    style: AppType.labelMedium.copyWith(
                      color: content,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.title,
                    style: AppType.displaySmall.copyWith(color: content),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.caption,
                    style: AppType.bodyMedium.copyWith(color: content),
                  ),
                  SizedBox(height: widget.tall ? 28 : 12),
                  Text(
                    'Open ›',
                    style: AppType.labelLarge.copyWith(color: content),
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
