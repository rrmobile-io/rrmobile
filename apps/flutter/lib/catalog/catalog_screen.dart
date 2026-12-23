import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../settings/app_settings.dart';
import '../shell/controls.dart';
import '../shell/page_frame.dart';
import '../theme/palette.dart';
import '../theme/type.dart';
import 'row.dart';
import 'sections.dart';
import 'sections/index.dart';

/// The catalog's index: its sixteen sections, each with the number of rows it has in the set
/// in force.
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    final palette = Palette.of(context);
    return PageFrame(
      title: 'Catalog',
      child: SingleChildScrollView(
        key: const Key('CATALOG'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Text(
                'Every ${set.label} element, one section at a time.',
                style: AppType.bodyMedium.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
            for (final section in catalogSections)
              NavigationRow(
                key: Key('CATALOG-${section.code}'),
                leading: CodeChip(code: section.code),
                title: section.title,
                caption: _caption(
                  builtSections[section.code]?.rowsIn(set).length,
                ),
                onTap: () => context.go('/${set.name}/catalog/${section.code}'),
              ),
          ],
        ),
      ),
    );
  }

  static String _caption(int? rows) {
    if (rows == null) {
      return 'Not built yet';
    }
    return rows == 1 ? '1 element' : '$rows elements';
  }
}
