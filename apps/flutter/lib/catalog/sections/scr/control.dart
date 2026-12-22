import 'package:flutter/widgets.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../demo_link.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-14 and SCR-15: scrolling moved by code, and scrolling in two directions.

const double _lineExtent = 44;

/// SCR-14: buttons that jump and animate a list of 1,000 rows, and a row brought into view.
class Scr14ProgrammaticScroll extends StatefulWidget {
  const Scr14ProgrammaticScroll({super.key});

  @override
  State<Scr14ProgrammaticScroll> createState() =>
      _Scr14ProgrammaticScrollState();
}

class _Scr14ProgrammaticScrollState extends State<Scr14ProgrammaticScroll> {
  static const Duration _duration = Duration(milliseconds: 900);

  final ScrollController _controller = ScrollController();
  final ScrollController _shortController = ScrollController();
  final GlobalKey _target = GlobalKey(debugLabel: 'SCR-14-target');
  double _offset = 0;
  String _last = 'none';

  @override
  void dispose() {
    _controller.dispose();
    _shortController.dispose();
    super.dispose();
  }

  void _jumpTo(int row) {
    _controller.jumpTo(_offsetOf(row));
    setState(() => _last = 'jumped to Row $row');
  }

  void _animateTo(int row) {
    _controller.animateTo(
      _offsetOf(row),
      duration: _duration,
      curve: Curves.easeInOut,
    );
    setState(() => _last = 'animating to Row $row');
  }

  void _animateToEnd() {
    if (!_controller.hasClients) {
      return;
    }
    _controller.animateTo(
      _controller.position.maxScrollExtent,
      duration: _duration,
      curve: Curves.easeInOut,
    );
    setState(() => _last = 'animating to the end');
  }

  double _offsetOf(int row) {
    final offset = (row - 1) * _lineExtent;
    if (!_controller.hasClients) {
      return offset;
    }
    return offset.clamp(0, _controller.position.maxScrollExtent);
  }

  /// Scrolls the short list so Item 15 is in its middle. ensureVisible moves every scroll view
  /// around the row, so the section screen moves too if the row is off its screen.
  void _showTarget() {
    final context = _target.currentContext;
    if (context == null) {
      return;
    }
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 500),
    );
    setState(() => _last = 'ensureVisible on Item 15');
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final firstRow = (_offset / _lineExtent).floor() + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('SCR-14-jump'),
              label: 'Jump to Row 500',
              onPressed: () => _jumpTo(500),
            ),
            SetButton(
              key: const Key('SCR-14-animate'),
              label: 'Animate to Row 100',
              onPressed: () => _animateTo(100),
            ),
            SetButton(
              key: const Key('SCR-14-end'),
              label: 'Animate to the end',
              onPressed: _animateToEnd,
            ),
            SetButton(
              key: const Key('SCR-14-top'),
              label: 'Jump to the top',
              onPressed: () => _jumpTo(1),
            ),
          ],
        ),
        Readout(
          'Offset: ${_offset.round()} px, first row: Row $firstRow',
          key: const Key('SCR-14-offset'),
        ),
        const SizedBox(height: 8),
        ScrFrame(
          height: 220,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.depth == 0) {
                setState(() => _offset = notification.metrics.pixels);
              }
              return false;
            },
            child: ListView.builder(
              key: const Key('SCR-14-list'),
              controller: _controller,
              itemExtent: _lineExtent,
              itemCount: 1000,
              itemBuilder: (context, index) => ScrLine(
                key: Key('SCR-14-row-${index + 1}'),
                label: 'Row ${index + 1}',
                tone: index,
              ),
            ),
          ),
        ),
        const Caption('Scrollable.ensureVisible on one row of a short list'),
        SetButton(
          key: const Key('SCR-14-ensure'),
          label: 'Show Item 15',
          onPressed: _showTarget,
        ),
        const SizedBox(height: 8),
        ScrFrame(
          height: 132,
          child: SingleChildScrollView(
            key: const Key('SCR-14-short'),
            controller: _shortController,
            child: Column(
              children: <Widget>[
                for (var i = 1; i <= 30; i++)
                  KeyedSubtree(
                    key: i == 15 ? _target : Key('SCR-14-item-$i'),
                    child: i == 15
                        ? ColoredBox(
                            color: palette.accentContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  'Item 15, the target',
                                  style: AppType.labelLarge.copyWith(
                                    color: palette.onAccentContainer,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : ScrLine(label: 'Item $i', tone: i),
                  ),
              ],
            ),
          ),
        ),
        Readout('Last: $_last', key: const Key('SCR-14-readout')),
      ],
    );
  }
}

/// SCR-15 in the section: what the screen holds, and the button that opens it.
class Scr15Opener extends StatelessWidget {
  const Scr15Opener({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(id: 'SCR-15-table', label: 'Open the table');
  }
}

enum _TwoWayKind { table, nested }

/// The screen of SCR-15: a table of 100 by 100 cells with a pinned row and column, and a large
/// box in two nested scroll views.
class Scr15TwoWays extends StatefulWidget {
  const Scr15TwoWays({super.key});

  @override
  State<Scr15TwoWays> createState() => _Scr15TwoWaysState();
}

class _Scr15TwoWaysState extends State<Scr15TwoWays> {
  _TwoWayKind _kind = _TwoWayKind.table;

  Widget _table(BuildContext context) {
    final palette = Palette.of(context);
    final line = BorderSide(color: palette.outlineVariant);
    return TableView.builder(
      key: const Key('SCR-15-tableview'),
      diagonalDragBehavior: DiagonalDragBehavior.free,
      pinnedRowCount: 1,
      pinnedColumnCount: 1,
      rowCount: 101,
      columnCount: 101,
      columnBuilder: (index) => TableSpan(
        extent: FixedTableSpanExtent(index == 0 ? 64 : 84),
        foregroundDecoration: TableSpanDecoration(
          border: TableSpanBorder(trailing: line),
        ),
        backgroundDecoration: index == 0
            ? TableSpanDecoration(color: palette.surfaceContainerHighest)
            : null,
      ),
      rowBuilder: (index) => TableSpan(
        extent: const FixedTableSpanExtent(36),
        foregroundDecoration: TableSpanDecoration(
          border: TableSpanBorder(trailing: line),
        ),
        backgroundDecoration: index == 0
            ? TableSpanDecoration(color: palette.surfaceContainerHighest)
            : TableSpanDecoration(
                color: index.isEven
                    ? palette.surfaceContainerLow
                    : palette.surfaceContainerLowest,
              ),
      ),
      cellBuilder: (context, vicinity) {
        final row = vicinity.row;
        final column = vicinity.column;
        final String text;
        if (row == 0 && column == 0) {
          text = '';
        } else if (row == 0) {
          text = 'Col $column';
        } else if (column == 0) {
          text = 'Row $row';
        } else {
          text = '$row·$column';
        }
        return TableViewCell(
          child: Center(
            key: Key('SCR-15-cell-$row-$column'),
            child: Text(
              text,
              style:
                  (row == 0 || column == 0
                          ? AppType.labelMedium
                          : AppType.bodySmall)
                      .copyWith(color: palette.onSurface),
            ),
          ),
        );
      },
    );
  }

  Widget _nested() {
    return SingleChildScrollView(
      key: const Key('SCR-15-vertical'),
      child: SingleChildScrollView(
        key: const Key('SCR-15-horizontal'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var row = 1; row <= 30; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: <Widget>[
                    for (var column = 1; column <= 12; column++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 4),
                        child: ScrBlock(
                          key: Key('SCR-15-box-$row-$column'),
                          label: '$row·$column',
                          tone: row + column,
                          width: 80,
                          height: 40,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SetChoice<_TwoWayKind>(
              key: const Key('SCR-15-kind'),
              value: _kind,
              options: const <_TwoWayKind, String>{
                _TwoWayKind.table: 'TableView',
                _TwoWayKind.nested: 'Nested scroll views',
              },
              onChanged: (kind) => setState(() => _kind = kind),
            ),
          ),
        ),
        Expanded(
          child: switch (_kind) {
            _TwoWayKind.table => _table(context),
            _TwoWayKind.nested => _nested(),
          },
        ),
      ],
    );
  }
}
