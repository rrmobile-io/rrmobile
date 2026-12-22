import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../shell/controls.dart';
import '../theme/palette.dart';
import '../theme/type.dart';

/// One catalog element: its ID, a title, and the element itself. The ID, such as TXT-01, is the
/// row's key, which is its identifier for the SDK. The frame is made of base widgets only, so
/// it is the same under both roots.
class ElementRow extends StatefulWidget {
  ElementRow({
    required this.id,
    required this.title,
    this.note,
    required this.child,
  }) : super(key: Key(id));

  final String id;
  final String title;
  final String? note;
  final Widget child;

  @override
  State<ElementRow> createState() => _ElementRowState();
}

class _ElementRowState extends State<ElementRow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showIfTarget());
  }

  /// Scrolls this row to the top when the screen was opened for it.
  void _showIfTarget() {
    if (!mounted) {
      return;
    }
    final target = RowTarget.maybeOf(context);
    if (target != null && target.row == widget.id) {
      Scrollable.ensureVisible(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CodeChip(code: widget.id),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.title,
                    style: AppType.titleMedium.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            if (widget.note != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  widget.note!,
                  style: AppType.bodySmall.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// Says which row a section screen was opened for, so that row scrolls into view.
class RowTarget extends InheritedWidget {
  const RowTarget({super.key, required this.row, required super.child});

  final String? row;

  static RowTarget? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<RowTarget>();
  }

  @override
  bool updateShouldNotify(RowTarget oldWidget) => row != oldWidget.row;
}

/// The small label that shows a section code or an element ID.
class CodeChip extends StatelessWidget {
  const CodeChip({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.primary,
        borderRadius: BorderRadius.circular(AppRadius.extraSmall),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          code,
          style: AppType.monospace.copyWith(
            color: palette.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// A quiet caption above a sample, saying which variant it shows.
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Text(
        text,
        style: AppType.labelSmall.copyWith(
          color: Palette.of(context).onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A line under a sample that reports what the sample did: a value, a count, the last action.
class Readout extends StatelessWidget {
  const Readout(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: AppType.monospace.copyWith(
          color: Palette.of(context).onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Samples side by side, wrapping onto more lines when they do not fit.
class SampleRow extends StatelessWidget {
  const SampleRow({super.key, required this.children, this.spacing = 12});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

/// The switch of a row whose sample moves without end. It is off until the user turns it on,
/// so a recording of a still page is still.
class RowSwitch extends StatelessWidget {
  const RowSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SetSwitch(value: value, onChanged: onChanged),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: AppType.bodyMedium.copyWith(
              color: Palette.of(context).onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Stands in for a sample that this platform cannot show, and says where it can be seen.
class PlatformNote extends StatelessWidget {
  const PlatformNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          text,
          style: AppType.bodySmall.copyWith(color: palette.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// The platform's name as the app shows it: Android, iOS, macOS, Windows, Linux or the web.
String get platformLabel {
  if (kIsWeb) {
    return 'the web';
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'Android',
    TargetPlatform.iOS => 'iOS',
    TargetPlatform.macOS => 'macOS',
    TargetPlatform.windows => 'Windows',
    TargetPlatform.linux => 'Linux',
    TargetPlatform.fuchsia => 'Fuchsia',
  };
}
