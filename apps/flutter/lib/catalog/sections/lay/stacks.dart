import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'parts.dart';

// LAY-01 to LAY-04: stacks, a box that reads its constraints, columns and rows, and wrapping.

/// LAY-01: boxes on top of each other, in each alignment, filled and fitted, and an
/// IndexedStack that shows one child of three.
class Lay01 extends StatefulWidget {
  const Lay01({super.key});

  @override
  State<Lay01> createState() => _Lay01State();
}

class _Lay01State extends State<Lay01> {
  int _shown = 0;

  static const Map<String, AlignmentDirectional> _alignments =
      <String, AlignmentDirectional>{
        'topStart': AlignmentDirectional.topStart,
        'topCenter': AlignmentDirectional.topCenter,
        'topEnd': AlignmentDirectional.topEnd,
        'centerStart': AlignmentDirectional.centerStart,
        'center': AlignmentDirectional.center,
        'centerEnd': AlignmentDirectional.centerEnd,
        'bottomStart': AlignmentDirectional.bottomStart,
        'bottomCenter': AlignmentDirectional.bottomCenter,
        'bottomEnd': AlignmentDirectional.bottomEnd,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Three boxes that overlap, in each alignment'),
        Wrap(
          key: const Key('LAY-01-alignments'),
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final entry in _alignments.entries)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  LayArea(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: entry.value,
                      children: const <Widget>[
                        NumberBox('1', index: 0, width: 56, height: 56),
                        NumberBox('2', index: 1, width: 38, height: 38),
                        NumberBox('3', index: 2, width: 20, height: 20),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(entry.key, style: AppType.labelSmall),
                ],
              ),
          ],
        ),
        const Caption(
          'Positioned boxes that overlap; Positioned.fill behind them',
        ),
        LayArea(
          key: const Key('LAY-01-overlap'),
          width: 200,
          height: 90,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: NumberBox('fill', index: 5, width: null, height: null),
                ),
              ),
              const PositionedDirectional(
                start: 12,
                top: 12,
                child: NumberBox('A', index: 0, width: 60, height: 50),
              ),
              const PositionedDirectional(
                start: 52,
                top: 26,
                child: NumberBox('B', index: 1, width: 60, height: 50),
              ),
              const PositionedDirectional(
                start: 92,
                top: 34,
                child: NumberBox('C', index: 2, width: 60, height: 50),
              ),
            ],
          ),
        ),
        const Caption('StackFit.loose and StackFit.expand'),
        Row(
          key: const Key('LAY-01-fit'),
          children: const <Widget>[
            LayArea(
              width: 120,
              height: 60,
              child: Stack(
                fit: StackFit.loose,
                children: <Widget>[NumberBox('loose', width: 60, height: 30)],
              ),
            ),
            SizedBox(width: 12),
            LayArea(
              width: 120,
              height: 60,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[NumberBox('expand', width: 60, height: 30)],
              ),
            ),
          ],
        ),
        const Caption('IndexedStack: one of three is shown'),
        SetChoice<int>(
          key: const Key('LAY-01-indexed-choice'),
          value: _shown,
          options: const <int, String>{0: 'One', 1: 'Two', 2: 'Three'},
          onChanged: (value) => setState(() => _shown = value),
        ),
        const SizedBox(height: 8),
        LayArea(
          key: const Key('LAY-01-indexed'),
          width: 200,
          height: 60,
          child: IndexedStack(
            index: _shown,
            alignment: AlignmentDirectional.center,
            children: const <Widget>[
              NumberBox('1', index: 0, width: 50, height: 40),
              NumberBox('2', index: 1, width: 100, height: 40),
              NumberBox('3', index: 2, width: 150, height: 40),
            ],
          ),
        ),
        Readout('Showing: child ${_shown + 1} of 3'),
      ],
    );
  }
}

/// LAY-02: a box that shows its own constraints and changes its layout under 300 points.
class Lay02 extends StatefulWidget {
  const Lay02({super.key});

  @override
  State<Lay02> createState() => _Lay02State();
}

class _Lay02State extends State<Lay02> {
  double _fraction = 1;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Width of the box'),
        SetSlider(
          key: const Key('LAY-02-width'),
          value: _fraction,
          min: 0.4,
          max: 1,
          onChanged: (value) => setState(() => _fraction = value),
        ),
        FractionallySizedBox(
          widthFactor: _fraction,
          alignment: AlignmentDirectional.centerStart,
          child: LayArea(
            key: const Key('LAY-02-box'),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final narrow = constraints.maxWidth < 300;
                  final boxes = <Widget>[
                    const NumberBox('1', index: 0, width: 60, height: 32),
                    const SizedBox(width: 8, height: 8),
                    const NumberBox('2', index: 1, width: 60, height: 32),
                    const SizedBox(width: 8, height: 8),
                    const NumberBox('3', index: 2, width: 60, height: 32),
                  ];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'maxWidth ${constraints.maxWidth.toStringAsFixed(0)}: '
                        '${narrow ? 'a column, under 300' : 'a row, 300 or more'}',
                        style: AppType.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      if (narrow)
                        Column(
                          key: const Key('LAY-02-column'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: boxes,
                        )
                      else
                        Row(key: const Key('LAY-02-row'), children: boxes),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        OrientationBuilder(
          builder: (context, orientation) => Readout(
            'Orientation: ${orientation.name}; screen '
            '${screen.width.toStringAsFixed(0)} × ${screen.height.toStringAsFixed(0)}',
          ),
        ),
      ],
    );
  }
}

/// LAY-03: each main-axis and cross-axis alignment, the size of a row, spacing, ListBody and
/// IntrinsicHeight.
class Lay03 extends StatelessWidget {
  const Lay03({super.key});

  static const List<Widget> _three = <Widget>[
    NumberBox('1', index: 0, width: 32, height: 32),
    NumberBox('2', index: 1, width: 32, height: 32),
    NumberBox('3', index: 2, width: 32, height: 32),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      key: const Key('LAY-03-arrangements'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final alignment in MainAxisAlignment.values) ...<Widget>[
          Caption('MainAxisAlignment.${alignment.name}'),
          LayArea(
            width: 240,
            child: Row(mainAxisAlignment: alignment, children: _three),
          ),
        ],
        for (final alignment in <CrossAxisAlignment>[
          CrossAxisAlignment.start,
          CrossAxisAlignment.center,
          CrossAxisAlignment.end,
          CrossAxisAlignment.stretch,
        ]) ...<Widget>[
          Caption('CrossAxisAlignment.${alignment.name}'),
          LayArea(
            width: 240,
            height: 64,
            child: Row(
              crossAxisAlignment: alignment,
              children: const <Widget>[
                NumberBox('1', index: 0, width: 40, height: 20),
                SizedBox(width: 6),
                NumberBox('2', index: 1, width: 40, height: 40),
                SizedBox(width: 6),
                NumberBox('3', index: 2, width: 40, height: 30),
              ],
            ),
          ),
        ],
        const Caption('CrossAxisAlignment.baseline: three sizes of text'),
        LayArea(
          key: const Key('LAY-03-baseline'),
          width: 240,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                'Ag',
                style: AppType.bodySmall.copyWith(color: palette.accent),
              ),
              const SizedBox(width: 8),
              Text(
                'Ag',
                style: AppType.titleLarge.copyWith(color: palette.onSurface),
              ),
              const SizedBox(width: 8),
              Text(
                'Ag',
                style: AppType.displaySmall.copyWith(color: palette.secondary),
              ),
            ],
          ),
        ),
        const Caption('MainAxisSize.min: the row is as wide as its children'),
        const LayArea(
          key: Key('LAY-03-min'),
          child: Row(mainAxisSize: MainAxisSize.min, children: _three),
        ),
        const Caption('Row and Column with spacing: 12'),
        const Row(
          key: Key('LAY-03-spacing'),
          spacing: 12,
          children: <Widget>[
            Column(
              spacing: 12,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                NumberBox('A', index: 3, width: 32, height: 24),
                NumberBox('B', index: 4, width: 32, height: 24),
              ],
            ),
            NumberBox('C', index: 0, width: 32, height: 60),
            NumberBox('D', index: 1, width: 32, height: 60),
          ],
        ),
        const Caption('ListBody: children one after another, as wide as it is'),
        const SizedBox(
          key: Key('LAY-03-listbody'),
          width: 240,
          child: ListBody(
            children: <Widget>[
              NumberBox('1', index: 0, width: null, height: 24),
              SizedBox(height: 4),
              NumberBox('2', index: 1, width: null, height: 24),
              SizedBox(height: 4),
              NumberBox('3', index: 2, width: null, height: 24),
            ],
          ),
        ),
        const Caption(
          'IntrinsicHeight: the stretched box takes the text’s height',
        ),
        SizedBox(
          key: const Key('LAY-03-intrinsic'),
          width: 240,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const NumberBox('1', index: 0, width: 32, height: null),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Three lines of text\nset the height\nof this row.',
                    style: AppType.bodyMedium.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// LAY-04: twelve chips that wrap, in each alignment, and a vertical Wrap.
class Lay04 extends StatefulWidget {
  const Lay04({super.key});

  @override
  State<Lay04> createState() => _Lay04State();
}

class _Lay04State extends State<Lay04> {
  int _alignment = 0;

  static const List<String> _letters = <String>[
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', //
  ];

  Widget _chip(int index) {
    return NumberBox(
      'Chip ${_letters[index]}',
      index: index,
      width: 56.0 + (index % 3) * 14,
      height: 30,
    );
  }

  @override
  Widget build(BuildContext context) {
    final alignment = WrapAlignment.values[_alignment];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('LAY-04-next'),
          label: 'Next alignment',
          onPressed: () => setState(
            () => _alignment = (_alignment + 1) % WrapAlignment.values.length,
          ),
        ),
        Readout('Alignment: WrapAlignment.${alignment.name}'),
        const Caption('spacing 8, runSpacing 12'),
        LayArea(
          key: const Key('LAY-04-row'),
          width: double.infinity,
          child: Wrap(
            spacing: 8,
            runSpacing: 12,
            alignment: alignment,
            runAlignment: WrapAlignment.start,
            children: <Widget>[for (var i = 0; i < 12; i++) _chip(i)],
          ),
        ),
        const Caption('A vertical Wrap, 130 points high'),
        LayArea(
          key: const Key('LAY-04-column'),
          height: 130,
          width: double.infinity,
          child: Wrap(
            direction: Axis.vertical,
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[for (var i = 0; i < 8; i++) _chip(i)],
          ),
        ),
      ],
    );
  }
}
