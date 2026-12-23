import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'parts.dart';

// LAY-10 to LAY-12: the widgets that size a box, the widgets that move one, and the ways to
// hide one.

/// LAY-10: one sample of each sizing widget, with the size it was laid out at.
class Lay10 extends StatelessWidget {
  const Lay10({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Wrap(
      key: const Key('LAY-10-samples'),
      spacing: 20,
      runSpacing: 4,
      children: <Widget>[
        const Measured(
          key: Key('LAY-10-sized'),
          caption: 'SizedBox 80 × 40',
          child: SizedBox(
            width: 80,
            height: 40,
            child: NumberBox('1', index: 0, width: null, height: null),
          ),
        ),
        Measured(
          key: const Key('LAY-10-constrained'),
          caption: 'ConstrainedBox, min 120 × 40',
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120, minHeight: 40),
            child: const NumberBox('20 × 20', index: 1, width: 20, height: 20),
          ),
        ),
        const Measured(
          key: Key('LAY-10-unconstrained'),
          caption: 'UnconstrainedBox in 140 × 50',
          child: SizedBox(
            width: 140,
            height: 50,
            child: UnconstrainedBox(
              child: NumberBox('60 × 24', index: 2, width: 60, height: 24),
            ),
          ),
        ),
        Measured(
          key: const Key('LAY-10-limited'),
          caption: 'LimitedBox, max 100 × 30, in a Row',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              LimitedBox(
                maxWidth: 100,
                maxHeight: 30,
                child: Container(color: layBoxColor(context, 3)),
              ),
            ],
          ),
        ),
        const Measured(
          key: Key('LAY-10-overflow'),
          caption: 'OverflowBox: 64 drawn in 40',
          child: LayArea(
            width: 40,
            height: 40,
            child: OverflowBox(
              maxWidth: 64,
              maxHeight: 64,
              child: Opacity(
                opacity: 0.8,
                child: NumberBox('64', index: 4, width: 64, height: 64),
              ),
            ),
          ),
        ),
        const Measured(
          key: Key('LAY-10-sized-overflow'),
          caption: 'SizedOverflowBox 40 × 40, child 56',
          child: SizedOverflowBox(
            size: Size(40, 40),
            child: NumberBox('56', index: 5, width: 56, height: 56),
          ),
        ),
        const Measured(
          key: Key('LAY-10-fraction'),
          caption: 'FractionallySizedBox 0.5 of 200',
          child: SizedBox(
            width: 200,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              alignment: AlignmentDirectional.centerStart,
              child: NumberBox('½', index: 0, width: null, height: 30),
            ),
          ),
        ),
        const Measured(
          key: Key('LAY-10-aspect'),
          caption: 'AspectRatio 16:9, 160 wide',
          child: SizedBox(
            width: 160,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: NumberBox('16:9', index: 1, width: null, height: null),
            ),
          ),
        ),
        Measured(
          key: const Key('LAY-10-fitted'),
          caption: 'FittedBox: big text in 120 × 40',
          child: LayArea(
            width: 120,
            height: 40,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Text(
                'Fitted text',
                style: AppType.displaySmall.copyWith(color: palette.onSurface),
              ),
            ),
          ),
        ),
        Measured(
          key: const Key('LAY-10-intrinsic'),
          caption: 'IntrinsicWidth: as wide as the widest',
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                NumberBox('Short', index: 2, width: null, height: 28),
                const SizedBox(height: 4),
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  color: layBoxColor(context, 3),
                  child: Text(
                    'A longer label',
                    style: AppType.labelLarge.copyWith(
                      color: layTextOn(layBoxColor(context, 3)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Measured(
          key: const Key('LAY-10-transform'),
          caption: 'ConstraintsTransformBox: loosened in 140 × 50',
          child: SizedBox(
            width: 140,
            height: 50,
            child: ConstraintsTransformBox(
              constraintsTransform: (constraints) => constraints.loosen(),
              child: const NumberBox(
                '80 × 24',
                index: 4,
                width: 80,
                height: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// LAY-11: one sample of each widget that positions a box, and a translation that moves where
/// a box is painted but not where it is laid out.
class Lay11 extends StatelessWidget {
  const Lay11({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Padding: start 32, top 8'),
        const LayArea(
          key: Key('LAY-11-padding'),
          width: 200,
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: 32, top: 8, bottom: 4),
            child: NumberBox('1', index: 0),
          ),
        ),
        const Caption('Align: bottomEnd'),
        const LayArea(
          key: Key('LAY-11-align'),
          width: 200,
          height: 60,
          child: Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: NumberBox('2', index: 1),
          ),
        ),
        const Caption('Center'),
        const LayArea(
          key: Key('LAY-11-center'),
          width: 200,
          height: 60,
          child: Center(child: NumberBox('3', index: 2)),
        ),
        const Caption('FractionalTranslation: half its width to the right'),
        const LayArea(
          key: Key('LAY-11-fractional'),
          width: 200,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionalTranslation(
              translation: Offset(0.5, 0),
              child: NumberBox('4', index: 3, width: 60),
            ),
          ),
        ),
        const Caption(
          'Transform.translate: laid out inside the box, painted outside it',
        ),
        const SizedBox(height: 4),
        LayArea(
          key: const Key('LAY-11-offset'),
          width: 200,
          height: 50,
          child: Align(
            alignment: Alignment.topLeft,
            child: Transform.translate(
              offset: const Offset(170, 30),
              child: const NumberBox('5', index: 4, width: 40, height: 30),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Readout('Laid out at 0, 0; painted at 170, 30'),
        const Caption('Baseline: two texts on a baseline 30 down'),
        LayArea(
          key: const Key('LAY-11-baseline'),
          width: 200,
          child: Row(
            children: <Widget>[
              Baseline(
                baseline: 30,
                baselineType: TextBaseline.alphabetic,
                child: Text(
                  'Small',
                  style: AppType.bodySmall.copyWith(color: palette.onSurface),
                ),
              ),
              const SizedBox(width: 12),
              Baseline(
                baseline: 30,
                baselineType: TextBaseline.alphabetic,
                child: Text(
                  'Large',
                  style: AppType.titleLarge.copyWith(color: palette.accent),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// LAY-12: a box hidden in each way, between two that stay, with what each way keeps.
class Lay12 extends StatefulWidget {
  const Lay12({super.key});

  @override
  State<Lay12> createState() => _Lay12State();
}

class _Lay12State extends State<Lay12> {
  bool _hidden = true;
  int _behindIgnore = 0;
  int _behindAbsorb = 0;

  Widget _line({
    required String id,
    required String caption,
    required String keeps,
    required Widget Function(Widget box) hide,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Caption(caption),
        Row(
          key: Key('LAY-12-$id'),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const NumberBox('A', index: 0),
            const SizedBox(width: 6),
            hide(_TapBox(key: Key('LAY-12-$id-b'))),
            const SizedBox(width: 6),
            const NumberBox('C', index: 2),
          ],
        ),
        Readout(keeps),
      ],
    );
  }

  Widget _pointerLine({
    required String id,
    required String caption,
    required bool absorb,
  }) {
    final behind = absorb ? _behindAbsorb : _behindIgnore;
    final box = _TapBox(key: Key('LAY-12-$id-b'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Caption(caption),
        GestureDetector(
          key: Key('LAY-12-$id'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            if (absorb) {
              _behindAbsorb++;
            } else {
              _behindIgnore++;
            }
          }),
          child: LayArea(
            width: 160,
            height: 56,
            child: Center(
              child: absorb
                  ? AbsorbPointer(absorbing: _hidden, child: box)
                  : IgnorePointer(ignoring: _hidden, child: box),
            ),
          ),
        ),
        Readout(
          'Taps on the area behind: $behind. '
          '${absorb ? 'Absorbed: neither B nor the area gets them' : 'Ignored: they go through to the area'}',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('LAY-12-switch'),
          label: 'Hide box B',
          value: _hidden,
          onChanged: (value) => setState(() => _hidden = value),
        ),
        const Readout('Tap box B to count; hide it and show it again.'),
        _line(
          id: 'visibility',
          caption: 'Visibility(visible: false)',
          keeps: 'Keeps: no space, no state, no taps',
          hide: (box) => Visibility(visible: !_hidden, child: box),
        ),
        _line(
          id: 'maintain',
          caption: 'Visibility with maintainSize',
          keeps: 'Keeps: its space and its state, no taps',
          hide: (box) => Visibility(
            visible: !_hidden,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: box,
          ),
        ),
        _line(
          id: 'offstage',
          caption: 'Offstage: in the tree, laid out, not painted',
          keeps: 'Keeps: its state; no space, no taps',
          hide: (box) => Offstage(offstage: _hidden, child: box),
        ),
        _line(
          id: 'opacity',
          caption: 'Opacity(opacity: 0)',
          keeps: 'Keeps: its space, its state and its taps',
          hide: (box) => Opacity(opacity: _hidden ? 0 : 1, child: box),
        ),
        _pointerLine(
          id: 'ignore',
          caption: 'IgnorePointer: seen, but taps go through it',
          absorb: false,
        ),
        _pointerLine(
          id: 'absorb',
          caption: 'AbsorbPointer: seen, and it swallows the taps',
          absorb: true,
        ),
      ],
    );
  }
}

/// Box B: counts its taps, so a row can show whether its state survived.
class _TapBox extends StatefulWidget {
  const _TapBox({super.key});

  @override
  State<_TapBox> createState() => _TapBoxState();
}

class _TapBoxState extends State<_TapBox> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _taps++),
      child: NumberBox('B $_taps', index: 1, width: 64),
    );
  }
}
