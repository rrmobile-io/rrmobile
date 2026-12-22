import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// SEL-51 and SEL-F01: a value picked in a row, and Material's adaptive controls.

/// SEL-51: a value shown in a row that opens a picker. Under Material a `DropdownButton` in
/// the row; under Cupertino a `CupertinoPicker` in a popup, opened from the row.
class Sel51 extends StatefulWidget {
  const Sel51({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sel51> createState() => _Sel51State();
}

class _Sel51State extends State<Sel51> {
  static const List<String> _colors = <String>[
    'Sand',
    'Charcoal',
    'Olive',
    'Rust',
    'Navy',
  ];
  int _chosen = 1;

  Future<void> _openPicker() async {
    var picked = _chosen;
    await c.showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        final palette = Palette.of(context);
        return Container(
          key: const Key('SEL-51-popup'),
          height: 260,
          color: palette.surfaceContainerLowest,
          child: SafeArea(
            top: false,
            child: Column(
              children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: c.CupertinoButton(
                    key: const Key('SEL-51-done'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ),
                Expanded(
                  child: c.CupertinoPicker(
                    key: const Key('SEL-51-wheel'),
                    itemExtent: 36,
                    scrollController: FixedExtentScrollController(
                      initialItem: _chosen,
                    ),
                    onSelectedItemChanged: (i) => picked = i,
                    children: <Widget>[
                      for (final color in _colors) Center(child: Text(color)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (mounted) {
      setState(() => _chosen = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final label = Expanded(
      child: Text(
        'Color',
        style: AppType.bodyLarge.copyWith(color: palette.onSurface),
      ),
    );
    final Widget row = switch (widget.set) {
      CatalogSet.material => Row(
        key: const Key('SEL-51-row'),
        children: <Widget>[
          label,
          m.DropdownButton<int>(
            key: const Key('SEL-51-menu'),
            value: _chosen,
            items: <m.DropdownMenuItem<int>>[
              for (final (i, color) in _colors.indexed)
                m.DropdownMenuItem<int>(value: i, child: Text(color)),
            ],
            onChanged: (i) => setState(() => _chosen = i ?? _chosen),
          ),
        ],
      ),
      CatalogSet.cupertino => GestureDetector(
        key: const Key('SEL-51-row'),
        behavior: HitTestBehavior.opaque,
        onTap: _openPicker,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: <Widget>[
              label,
              Text(
                _colors[_chosen],
                key: const Key('SEL-51-value'),
                style: AppType.bodyLarge.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              c.Icon(
                c.CupertinoIcons.chevron_up_chevron_down,
                size: 16,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        row,
        Readout(
          key: const Key('SEL-51-readout'),
          'Selected: ${_colors[_chosen]}',
        ),
      ],
    );
  }
}

/// SEL-F01: each adaptive control beside its plain form. On iOS and macOS the adaptive ones
/// draw the Cupertino control.
class SelF01 extends StatefulWidget {
  const SelF01({super.key});

  @override
  State<SelF01> createState() => _SelF01State();
}

class _SelF01State extends State<SelF01> {
  bool _switch = true;
  double _slider = 0.5;
  bool _checkbox = true;
  String? _radio = 'A';
  bool _spinning = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget pair(String part, Widget plain, Widget adaptive) {
      return Padding(
        key: Key('SEL-F01-$part'),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 72,
              child: Text(
                part,
                style: AppType.labelMedium.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(child: Center(child: plain)),
            Expanded(child: Center(child: adaptive)),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const SizedBox(width: 72),
            for (final title in <String>['Plain', 'Adaptive'])
              Expanded(
                child: Center(
                  child: Text(
                    title,
                    style: AppType.labelMedium.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        pair(
          'Switch',
          m.Switch(
            value: _switch,
            onChanged: (v) => setState(() => _switch = v),
          ),
          m.Switch.adaptive(
            value: _switch,
            onChanged: (v) => setState(() => _switch = v),
          ),
        ),
        pair(
          'Slider',
          m.Slider(
            value: _slider,
            onChanged: (v) => setState(() => _slider = v),
          ),
          m.Slider.adaptive(
            value: _slider,
            onChanged: (v) => setState(() => _slider = v),
          ),
        ),
        pair(
          'Checkbox',
          m.Checkbox(
            value: _checkbox,
            onChanged: (v) => setState(() => _checkbox = v!),
          ),
          m.Checkbox.adaptive(
            value: _checkbox,
            onChanged: (v) => setState(() => _checkbox = v!),
          ),
        ),
        // Two groups on one value: a group may hold only one checked radio.
        pair(
          'Radio',
          RadioGroup<String>(
            groupValue: _radio,
            onChanged: (v) => setState(() => _radio = v),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                m.Radio<String>(value: 'A'),
                m.Radio<String>(value: 'B'),
              ],
            ),
          ),
          RadioGroup<String>(
            groupValue: _radio,
            onChanged: (v) => setState(() => _radio = v),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                m.Radio<String>.adaptive(value: 'A'),
                m.Radio<String>.adaptive(value: 'B'),
              ],
            ),
          ),
        ),
        pair(
          'Progress',
          _spinning
              ? const m.CircularProgressIndicator()
              : const m.CircularProgressIndicator(value: 0.6),
          // The adaptive indicator on iOS and macOS spins and takes no value, so it is built
          // only while the switch is on.
          _spinning
              ? const m.CircularProgressIndicator.adaptive()
              : Text(
                  'Off',
                  style: AppType.bodySmall.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        RowSwitch(
          key: const Key('SEL-F01-spin'),
          label: 'Spin the progress indicators',
          value: _spinning,
          onChanged: (v) => setState(() => _spinning = v),
        ),
        Readout(
          key: const Key('SEL-F01-readout'),
          'Switch: $_switch · slider: ${_slider.toStringAsFixed(2)} · '
          'checkbox: $_checkbox · radio: ${_radio ?? '-'}',
        ),
      ],
    );
  }
}
