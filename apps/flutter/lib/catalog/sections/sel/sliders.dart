import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog_set.dart';
import '../../row.dart';

// SEL-04 to SEL-06: sliders, the range slider, and a slider turned a quarter.

/// SEL-04: a slider continuous and stepped, disabled, and with its value indicator.
class Sel04 extends StatefulWidget {
  const Sel04({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sel04> createState() => _Sel04State();
}

class _Sel04State extends State<Sel04> {
  double _continuous = 0.4;
  double _stepped = 60;
  double _indicator = 3;

  @override
  Widget build(BuildContext context) {
    final List<Widget> samples = switch (widget.set) {
      CatalogSet.material => <Widget>[
        const Caption('Continuous, with a secondary track'),
        m.Slider(
          key: const Key('SEL-04-continuous'),
          value: _continuous,
          secondaryTrackValue: 0.7,
          onChanged: (v) => setState(() => _continuous = v),
        ),
        const Caption('Stepped: 10 divisions, a label while dragged'),
        m.Slider(
          key: const Key('SEL-04-stepped'),
          value: _stepped,
          max: 100,
          divisions: 10,
          label: _stepped.round().toString(),
          onChanged: (v) => setState(() => _stepped = v),
        ),
        const Caption('Disabled'),
        const m.Slider(
          key: Key('SEL-04-disabled'),
          value: 0.3,
          onChanged: null,
        ),
        const Caption('Value indicator always shown, drawn in the overlay'),
        m.Slider(
          key: const Key('SEL-04-indicator'),
          value: _indicator,
          max: 5,
          divisions: 5,
          label: '${_indicator.round()} stars',
          showValueIndicator: m.ShowValueIndicator.alwaysVisible,
          onChanged: (v) => setState(() => _indicator = v),
        ),
      ],
      CatalogSet.cupertino => <Widget>[
        const Caption('Continuous'),
        c.CupertinoSlider(
          key: const Key('SEL-04-continuous'),
          value: _continuous,
          onChanged: (v) => setState(() => _continuous = v),
        ),
        const Caption('Stepped: 10 divisions'),
        c.CupertinoSlider(
          key: const Key('SEL-04-stepped'),
          value: _stepped,
          max: 100,
          divisions: 10,
          onChanged: (v) => setState(() => _stepped = v),
        ),
        const Caption('Disabled'),
        const c.CupertinoSlider(
          key: Key('SEL-04-disabled'),
          value: 0.3,
          onChanged: null,
        ),
        const Caption('CupertinoSlider has no value indicator'),
        c.CupertinoSlider(
          key: const Key('SEL-04-indicator'),
          value: _indicator,
          max: 5,
          divisions: 5,
          onChanged: (v) => setState(() => _indicator = v),
        ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ...samples,
        Readout(
          key: const Key('SEL-04-readout'),
          'Continuous: ${_continuous.toStringAsFixed(2)} · stepped: ${_stepped.round()}'
          ' · stars: ${_indicator.round()}',
        ),
      ],
    );
  }
}

/// SEL-05: a range slider, continuous and stepped, with labels.
class Sel05 extends StatefulWidget {
  const Sel05({super.key});

  @override
  State<Sel05> createState() => _Sel05State();
}

class _Sel05State extends State<Sel05> {
  m.RangeValues _continuous = const m.RangeValues(0.2, 0.7);
  m.RangeValues _stepped = const m.RangeValues(20, 80);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Continuous'),
        m.RangeSlider(
          key: const Key('SEL-05-continuous'),
          values: _continuous,
          onChanged: (v) => setState(() => _continuous = v),
        ),
        const Caption('Stepped: 10 divisions, with labels while dragged'),
        m.RangeSlider(
          key: const Key('SEL-05-stepped'),
          values: _stepped,
          max: 100,
          divisions: 10,
          labels: m.RangeLabels(
            '\$${_stepped.start.round()}',
            '\$${_stepped.end.round()}',
          ),
          onChanged: (v) => setState(() => _stepped = v),
        ),
        Readout(
          key: const Key('SEL-05-readout'),
          'Continuous: ${_continuous.start.toStringAsFixed(2)} to '
          '${_continuous.end.toStringAsFixed(2)} · price: '
          '\$${_stepped.start.round()} to \$${_stepped.end.round()}',
        ),
      ],
    );
  }
}

/// SEL-06: a slider turned a quarter with `RotatedBox`. The render object is laid out turned.
class Sel06 extends StatefulWidget {
  const Sel06({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Sel06> createState() => _Sel06State();
}

class _Sel06State extends State<Sel06> {
  double _value = 0.6;

  @override
  Widget build(BuildContext context) {
    void changed(double v) => setState(() => _value = v);
    final Widget slider = switch (widget.set) {
      CatalogSet.material => m.Slider(value: _value, onChanged: changed),
      CatalogSet.cupertino => c.CupertinoSlider(
        value: _value,
        onChanged: changed,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RotatedBox(
          key: const Key('SEL-06-vertical'),
          quarterTurns: 3,
          child: SizedBox(width: 180, child: slider),
        ),
        Readout(
          key: const Key('SEL-06-readout'),
          'Value: ${_value.toStringAsFixed(2)}',
        ),
      ],
    );
  }
}
