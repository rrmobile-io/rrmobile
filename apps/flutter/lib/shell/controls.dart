import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../catalog/catalog_set.dart';
import '../settings/app_settings.dart';
import '../theme/palette.dart';
import '../theme/type.dart';

// The few controls the app's own frame needs: a switch, a button, a choice and a slider. Each
// builds the control of the set in force, so a Cupertino screen holds no Material widget.
// A catalog row that shows a control as its sample does not use these: it builds the widget
// the row names.

/// A switch of the set in force.
class SetSwitch extends StatelessWidget {
  const SetSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.Switch(value: value, onChanged: onChanged),
      CatalogSet.cupertino => c.CupertinoSwitch(
        value: value,
        onChanged: onChanged,
      ),
    };
  }
}

/// A button of the set in force: filled, or plain.
class SetButton extends StatelessWidget {
  const SetButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final text = Text(label);
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material =>
        filled
            ? m.FilledButton(onPressed: onPressed, child: text)
            : m.OutlinedButton(onPressed: onPressed, child: text),
      CatalogSet.cupertino =>
        filled
            ? c.CupertinoButton.filled(onPressed: onPressed, child: text)
            : c.CupertinoButton.tinted(onPressed: onPressed, child: text),
    };
  }
}

/// One choice among a few, as a segmented control of the set in force.
class SetChoice<T extends Object> extends StatelessWidget {
  const SetChoice({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;

  /// Each option and its label, in order.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.SegmentedButton<T>(
        showSelectedIcon: false,
        segments: <m.ButtonSegment<T>>[
          for (final option in options.entries)
            m.ButtonSegment<T>(value: option.key, label: Text(option.value)),
        ],
        selected: <T>{value},
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
      CatalogSet.cupertino => c.CupertinoSlidingSegmentedControl<T>(
        groupValue: value,
        children: <T, Widget>{
          for (final option in options.entries)
            option.key: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(option.value),
            ),
        },
        onValueChanged: (selected) {
          if (selected != null) {
            onChanged(selected);
          }
        },
      ),
    };
  }
}

/// A slider of the set in force.
class SetSlider extends StatelessWidget {
  const SetSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;

  @override
  Widget build(BuildContext context) {
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      ),
      CatalogSet.cupertino => c.CupertinoSlider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
      ),
    };
  }
}

/// A row that opens something: a title, a caption under it, and a chevron. Made of base
/// widgets only.
class NavigationRow extends StatelessWidget {
  const NavigationRow({
    super.key,
    required this.title,
    this.caption,
    this.leading,
    required this.onTap,
  });

  final String title;
  final String? caption;
  final Widget? leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading!,
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppType.titleMedium.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    if (caption != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          caption!,
                          style: AppType.bodySmall.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                '›',
                style: AppType.titleLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
