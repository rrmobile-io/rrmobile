import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';

/// A checkbox with its label beside it; tapping the label ticks it too. [value] null is the
/// mixed state, for a box that stands for several that do not agree. Under Material an
/// [m.Checkbox], under Cupertino a [c.CupertinoCheckbox]; both in ink. The box has the key
/// [keyPrefix] and the whole row `'$keyPrefix-row'`. Used by the login (remember me), the
/// sign-up (the terms) and the checkout (billing address).
class ShopCheckbox extends StatelessWidget {
  const ShopCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.keyPrefix,
  });

  final bool? value;
  final ValueChanged<bool>? onChanged;

  /// The label, usually a [Text]; it may hold links, as the terms do.
  final Widget label;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final change = onChanged;
    void toggle() => change?.call(!(value ?? false));
    final Widget box = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.Checkbox(
        key: Key(keyPrefix),
        value: value,
        tristate: value == null,
        activeColor: palette.primary,
        checkColor: palette.onPrimary,
        onChanged: change == null ? null : (_) => toggle(),
      ),
      CatalogSet.cupertino => c.CupertinoCheckbox(
        key: Key(keyPrefix),
        value: value,
        tristate: value == null,
        activeColor: palette.primary,
        checkColor: palette.onPrimary,
        onChanged: change == null ? null : (_) => toggle(),
      ),
    };
    return GestureDetector(
      key: Key('$keyPrefix-row'),
      behavior: HitTestBehavior.opaque,
      onTap: change == null ? null : toggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            box,
            const SizedBox(width: 8),
            Expanded(
              child: DefaultTextStyle.merge(
                style: AppType.bodyMedium.copyWith(color: palette.onSurface),
                child: label,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A lowest and a highest value, such as a price range. Under Material an [m.RangeSlider];
/// under Cupertino, which has no range slider, two [c.CupertinoSlider]s, one for each end,
/// that cannot cross. The slider has the key [keyPrefix]; under Cupertino its two sliders are
/// `'$keyPrefix-low'` and `'$keyPrefix-high'`. Used by the search's filter sheet.
class ShopRangeSlider extends StatelessWidget {
  const ShopRangeSlider({
    super.key,
    required this.low,
    required this.high,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.keyPrefix,
    this.divisions,
    this.label,
  });

  final double low;
  final double high;
  final double min;
  final double max;
  final int? divisions;

  /// Gives the new low and high.
  final void Function(double low, double high) onChanged;
  final String keyPrefix;

  /// Writes a value, such as "$120", for the Material value labels and the Cupertino lines.
  final String Function(double value)? label;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    String write(double value) =>
        label?.call(value) ?? value.round().toString();
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.RangeSlider(
          key: Key(keyPrefix),
          values: m.RangeValues(low, high),
          min: min,
          max: max,
          divisions: divisions,
          activeColor: palette.primary,
          labels: m.RangeLabels(write(low), write(high)),
          onChanged: (values) => onChanged(values.start, values.end),
        );
      case CatalogSet.cupertino:
        final style = AppType.labelMedium.copyWith(
          color: palette.onSurfaceVariant,
        );
        Widget line(String name, double value, Widget slider) => Row(
          children: <Widget>[
            SizedBox(
              width: 72,
              child: Text('$name ${write(value)}', style: style),
            ),
            Expanded(child: slider),
          ],
        );
        return Column(
          key: Key(keyPrefix),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            line(
              'From',
              low,
              c.CupertinoSlider(
                key: Key('$keyPrefix-low'),
                value: low,
                min: min,
                max: max,
                divisions: divisions,
                activeColor: palette.primary,
                onChanged: (value) =>
                    onChanged(value > high ? high : value, high),
              ),
            ),
            line(
              'To',
              high,
              c.CupertinoSlider(
                key: Key('$keyPrefix-high'),
                value: high,
                min: min,
                max: max,
                divisions: divisions,
                activeColor: palette.primary,
                onChanged: (value) => onChanged(low, value < low ? low : value),
              ),
            ),
          ],
        );
    }
  }
}
