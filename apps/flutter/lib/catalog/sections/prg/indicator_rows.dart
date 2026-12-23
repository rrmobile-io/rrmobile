import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// Rows PRG-01, PRG-02 and PRG-04 of the Progress and loading section: the linear and circular
// indicators of each set, and Material's loading indicator. Every indicator that moves without
// end is off until the row's switch is turned on.

const List<double> _values = <double>[0, 0.3, 0.7, 1];

String _percent(double value) => '${(value * 100).round()}';

/// PRG-01: Material's LinearProgressIndicator, or Cupertino's linear activity indicator.
class Prg01 extends StatefulWidget {
  const Prg01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Prg01> createState() => _Prg01State();
}

class _Prg01State extends State<Prg01> with SingleTickerProviderStateMixin {
  bool _running = false;

  /// Cupertino's linear indicator always shows a value, so the app moves the value itself
  /// to show one that runs without end.
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  void _toggle(bool on) {
    setState(() => _running = on);
    if (on && widget.set == CatalogSet.cupertino) {
      _sweep.repeat();
    } else {
      _sweep.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        const SizedBox(height: 10),
        RowSwitch(
          key: const Key('PRG-01-run'),
          label: 'Run the indicator without a value',
          value: _running,
          onChanged: _toggle,
        ),
      ],
    );
  }

  List<Widget> _material() {
    return <Widget>[
      const Caption('With a value, the 2023 look'),
      for (final value in _values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: m.LinearProgressIndicator(
            key: Key('PRG-01-determinate-${_percent(value)}'),
            value: value,
            // ignore: deprecated_member_use
            year2023: true,
          ),
        ),
      const Caption('With a value, the newer look with a gap and a stop mark'),
      for (final value in _values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: m.LinearProgressIndicator(
            key: Key('PRG-01-gap-${_percent(value)}'),
            value: value,
            // ignore: deprecated_member_use
            year2023: false,
          ),
        ),
      const Caption('Without a value: still until the switch is on'),
      m.LinearProgressIndicator(
        key: const Key('PRG-01-indeterminate'),
        value: _running ? null : 0,
        // ignore: deprecated_member_use
        year2023: false,
      ),
    ];
  }

  List<Widget> _cupertino() {
    return <Widget>[
      const Caption('CupertinoLinearActivityIndicator with a value'),
      for (final value in _values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: c.CupertinoLinearActivityIndicator(
            key: Key('PRG-01-determinate-${_percent(value)}'),
            progress: value,
          ),
        ),
      const Caption(
        'It has no form without a value: the app moves the value while the switch is on',
      ),
      AnimatedBuilder(
        animation: _sweep,
        builder: (context, child) => c.CupertinoLinearActivityIndicator(
          key: const Key('PRG-01-indeterminate'),
          progress: _running ? _sweep.value : 0,
        ),
      ),
    ];
  }
}

/// PRG-02: Material's circular and refresh indicators, or Cupertino's activity indicator and
/// its partly revealed form, in three sizes and colors.
class Prg02 extends StatefulWidget {
  const Prg02({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Prg02> createState() => _Prg02State();
}

class _Prg02State extends State<Prg02> {
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final colors = <String, Color>{
      'ink': palette.primary,
      'accent': palette.accent,
      'muted': palette.outline,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(colors),
          CatalogSet.cupertino => _cupertino(colors),
        },
        const SizedBox(height: 10),
        RowSwitch(
          key: const Key('PRG-02-run'),
          label: 'Run the indicators without a value',
          value: _running,
          onChanged: (on) => setState(() => _running = on),
        ),
      ],
    );
  }

  List<Widget> _material(Map<String, Color> colors) {
    const sizes = <String, double>{'small': 20, 'medium': 36, 'large': 56};
    return <Widget>[
      const Caption('CircularProgressIndicator with a value'),
      SampleRow(
        children: <Widget>[
          for (final value in _values)
            m.CircularProgressIndicator(
              key: Key('PRG-02-determinate-${_percent(value)}'),
              value: value,
            ),
        ],
      ),
      const Caption('Without a value, in three sizes and colors'),
      SampleRow(
        children: <Widget>[
          for (final (index, size) in sizes.entries.indexed)
            SizedBox(
              width: size.value,
              height: size.value,
              child: m.CircularProgressIndicator(
                key: Key('PRG-02-indeterminate-${size.key}'),
                value: _running ? null : 0.25,
                color: colors.values.elementAt(index),
                strokeWidth: size.value / 9,
              ),
            ),
        ],
      ),
      const Caption('RefreshProgressIndicator, with a value and without'),
      SampleRow(
        children: <Widget>[
          const m.RefreshProgressIndicator(
            key: Key('PRG-02-refresh-value'),
            value: 0.6,
          ),
          m.RefreshProgressIndicator(
            key: const Key('PRG-02-refresh'),
            value: _running ? null : 0.25,
          ),
        ],
      ),
    ];
  }

  List<Widget> _cupertino(Map<String, Color> colors) {
    const radii = <String, double>{'small': 8, 'medium': 14, 'large': 22};
    return <Widget>[
      const Caption('CupertinoActivityIndicator, in three sizes and colors'),
      SampleRow(
        children: <Widget>[
          for (final (index, radius) in radii.entries.indexed)
            c.CupertinoActivityIndicator(
              key: Key('PRG-02-indeterminate-${radius.key}'),
              radius: radius.value,
              color: colors.values.elementAt(index),
              animating: _running,
            ),
        ],
      ),
      const Caption('CupertinoActivityIndicator.partiallyRevealed'),
      SampleRow(
        children: <Widget>[
          for (final value in _values)
            c.CupertinoActivityIndicator.partiallyRevealed(
              key: Key('PRG-02-determinate-${_percent(value)}'),
              radius: 14,
              progress: value,
            ),
        ],
      ),
    ];
  }
}

/// PRG-04: Material's LoadingIndicator, plain and contained, with a value and without. The
/// shape that changes as it turns is painted on a canvas.
class Prg04 extends StatefulWidget {
  const Prg04({super.key});

  @override
  State<Prg04> createState() => _Prg04State();
}

class _Prg04State extends State<Prg04> {
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('With a value: 30 and 70 percent'),
        const SampleRow(
          children: <Widget>[
            m.LoadingIndicator(key: Key('PRG-04-loading-30'), value: 0.3),
            m.LoadingIndicator(key: Key('PRG-04-loading-70'), value: 0.7),
            m.LoadingIndicator.contained(
              key: Key('PRG-04-contained-30'),
              value: 0.3,
            ),
            m.LoadingIndicator.contained(
              key: Key('PRG-04-contained-70'),
              value: 0.7,
            ),
          ],
        ),
        const Caption(
          'Without a value: held at a value until the switch is on',
        ),
        SampleRow(
          children: <Widget>[
            m.LoadingIndicator(
              key: const Key('PRG-04-loading'),
              value: _running ? null : 0,
            ),
            m.LoadingIndicator.contained(
              key: const Key('PRG-04-contained'),
              value: _running ? null : 0,
            ),
          ],
        ),
        const SizedBox(height: 10),
        RowSwitch(
          key: const Key('PRG-04-run'),
          label: 'Run the loading indicators',
          value: _running,
          onChanged: (on) => setState(() => _running = on),
        ),
      ],
    );
  }
}
