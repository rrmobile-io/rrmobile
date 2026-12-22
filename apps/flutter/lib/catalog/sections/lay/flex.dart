import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'parts.dart';

// LAY-06 to LAY-08: flex factors, a table, and the widgets that make space.

/// LAY-06: flex factors 1, 2 and 3, loose and tight fits, and a Flex a switch turns.
class Lay06 extends StatefulWidget {
  const Lay06({super.key});

  @override
  State<Lay06> createState() => _Lay06State();
}

class _Lay06State extends State<Lay06> {
  bool _vertical = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Expanded with flex 1, 2 and 3'),
        const LayArea(
          key: Key('LAY-06-factors'),
          child: Row(
            children: <Widget>[
              Expanded(child: NumberBox('1', index: 0, width: null)),
              Expanded(flex: 2, child: NumberBox('2', index: 1, width: null)),
              Expanded(flex: 3, child: NumberBox('3', index: 2, width: null)),
            ],
          ),
        ),
        const Caption(
          'Flexible: FlexFit.loose keeps 40, FlexFit.tight fills its share',
        ),
        const LayArea(
          key: Key('LAY-06-fit'),
          child: Row(
            children: <Widget>[
              Flexible(child: NumberBox('loose', index: 3, width: 60)),
              Flexible(
                fit: FlexFit.tight,
                child: NumberBox('tight', index: 4, width: 60),
              ),
            ],
          ),
        ),
        const Caption('A Flex whose direction the switch turns'),
        RowSwitch(
          key: const Key('LAY-06-switch'),
          label: 'Vertical',
          value: _vertical,
          onChanged: (value) => setState(() => _vertical = value),
        ),
        const SizedBox(height: 8),
        LayArea(
          key: const Key('LAY-06-direction'),
          height: 140,
          width: double.infinity,
          child: Flex(
            direction: _vertical ? Axis.vertical : Axis.horizontal,
            children: const <Widget>[
              Expanded(
                child: NumberBox('1', index: 0, width: null, height: null),
              ),
              Expanded(
                flex: 2,
                child: NumberBox('2', index: 1, width: null, height: null),
              ),
              Expanded(
                child: NumberBox('3', index: 2, width: null, height: null),
              ),
            ],
          ),
        ),
        Readout('Direction: Axis.${_vertical ? 'vertical' : 'horizontal'}'),
      ],
    );
  }
}

/// LAY-07: a Table with fixed, flex and intrinsic columns, a border, each vertical alignment
/// of a cell, and a row with a decoration.
class Lay07 extends StatelessWidget {
  const Lay07({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final text = AppType.bodySmall.copyWith(color: palette.onSurface);

    Widget cell(String label, TableCellVerticalAlignment alignment, int index) {
      return TableCell(
        verticalAlignment: alignment,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: NumberBox(label, index: index, width: null, height: 24),
        ),
      );
    }

    Widget tall(String label) {
      return Padding(
        padding: const EdgeInsets.all(4),
        child: Text('$label\n(tall)\n\n', style: text),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Columns: fixed 70, flex, intrinsic'),
        Table(
          key: const Key('LAY-07-grid'),
          border: TableBorder.all(
            color: palette.outline,
            borderRadius: BorderRadius.circular(AppRadius.extraSmall),
          ),
          columnWidths: const <int, TableColumnWidth>{
            0: FixedColumnWidth(70),
            1: FlexColumnWidth(),
            2: IntrinsicColumnWidth(),
          },
          textBaseline: TextBaseline.alphabetic,
          children: <TableRow>[
            TableRow(
              decoration: BoxDecoration(color: palette.surfaceContainerHigh),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text('Fixed', style: text),
                ),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text('Flex', style: text),
                ),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text('Intrinsic', style: text),
                ),
              ],
            ),
            TableRow(
              children: <Widget>[
                tall('A'),
                cell('top', TableCellVerticalAlignment.top, 0),
                cell('middle', TableCellVerticalAlignment.middle, 1),
              ],
            ),
            TableRow(
              children: <Widget>[
                tall('B'),
                cell('bottom', TableCellVerticalAlignment.bottom, 2),
                cell('fill', TableCellVerticalAlignment.fill, 3),
              ],
            ),
            TableRow(
              decoration: BoxDecoration(color: palette.accentContainer),
              children: <Widget>[
                tall('C'),
                TableCell(
                  verticalAlignment: TableCellVerticalAlignment.baseline,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text('baseline', style: AppType.titleMedium),
                  ),
                ),
                cell(
                  'intrinsic',
                  TableCellVerticalAlignment.intrinsicHeight,
                  4,
                ),
              ],
            ),
          ],
        ),
        const Readout('The last row has a decoration of its own.'),
      ],
    );
  }
}

/// LAY-08: Spacer, SizedBox and Padding between two boxes, and a widget that returns
/// SizedBox.shrink().
class Lay08 extends StatelessWidget {
  const Lay08({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Caption('Spacer: takes all the space left'),
        LayArea(
          key: Key('LAY-08-spacer'),
          child: Row(
            children: <Widget>[
              NumberBox('1', index: 0),
              Spacer(),
              NumberBox('2', index: 1),
            ],
          ),
        ),
        Caption('SizedBox(width: 32)'),
        LayArea(
          key: Key('LAY-08-sizedbox'),
          child: Row(
            children: <Widget>[
              NumberBox('1', index: 0),
              SizedBox(width: 32),
              NumberBox('2', index: 1),
            ],
          ),
        ),
        Caption('Padding: 32 at the start of the second box'),
        LayArea(
          key: Key('LAY-08-padding'),
          child: Row(
            children: <Widget>[
              NumberBox('1', index: 0),
              Padding(
                padding: EdgeInsetsDirectional.only(start: 32),
                child: NumberBox('2', index: 1),
              ),
            ],
          ),
        ),
        Caption('A widget that returns SizedBox.shrink(): no space at all'),
        LayArea(
          key: Key('LAY-08-shrink'),
          child: Row(
            children: <Widget>[
              NumberBox('1', index: 0),
              _Nothing(),
              NumberBox('2', index: 1),
            ],
          ),
        ),
      ],
    );
  }
}

/// A widget with nothing to show, as apps write for an empty slot.
class _Nothing extends StatelessWidget {
  const _Nothing();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
