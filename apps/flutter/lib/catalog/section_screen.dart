import 'package:flutter/widgets.dart';

import '../settings/app_settings.dart';
import '../shell/page_frame.dart';
import '../theme/palette.dart';
import '../theme/type.dart';
import 'row.dart';
import 'sections.dart';
import 'sections/index.dart';

/// One section of the catalog. Its rows are in a scroll view with a column, not a lazy list,
/// so every row is built and a check can find it.
class SectionScreen extends StatelessWidget {
  const SectionScreen({super.key, required this.code, this.row});

  /// The section's code, such as `TXT`.
  final String code;

  /// The row the screen was opened for, which scrolls to the top, or null.
  final String? row;

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    final section = sectionWithCode(code);
    final content = builtSections[code];
    final title = section == null ? code : '$code: ${section.title}';
    if (content == null) {
      return PageFrame(
        title: title,
        child: _Notice(
          section == null
              ? 'There is no section $code.'
              : 'This section is not built yet.',
        ),
      );
    }
    return PageFrame(
      title: title,
      child: RowTarget(
        row: row,
        child: SingleChildScrollView(
          key: Key('SECTION-$code'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final entry in content.rowsIn(set))
                ElementRow(
                  id: entry.id,
                  title: entry.title,
                  note: entry.note,
                  child: Builder(
                    builder: (context) => entry.builder(context, set),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row's own screen, such as a list of 1,000 rows or a screen with a bar of its own.
class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key, required this.id});

  /// The demo's ID, such as `SCR-01-list`.
  final String id;

  @override
  Widget build(BuildContext context) {
    final set = SettingsScope.setOf(context);
    final demo = demoWithId(id);
    if (demo == null) {
      return PageFrame(title: id, child: _Notice('There is no screen $id.'));
    }
    final screen = Builder(builder: (context) => demo.builder(context, set));
    return demo.framed ? PageFrame(title: demo.title, child: screen) : screen;
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppType.bodyLarge.copyWith(
            color: Palette.of(context).onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
