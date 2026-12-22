import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../data/demo_images.dart';
import '../../../theme/palette.dart';
import '../../row.dart';

// SRF-F03, SRF-F04 and SRF-F06: surfaces only Material has: the stepper, avatars and tiles,
// and tables of data.

/// SRF-F03: a vertical stepper with a step in each state, and a horizontal one.
class SrfF03 extends StatefulWidget {
  const SrfF03({super.key});

  @override
  State<SrfF03> createState() => _SrfF03State();
}

class _SrfF03State extends State<SrfF03> {
  int _vertical = 1;
  int _horizontal = 0;

  static const List<(String, m.StepState)> _states = <(String, m.StepState)>[
    ('Bag', m.StepState.complete),
    ('Address', m.StepState.editing),
    ('Delivery', m.StepState.indexed),
    ('Payment', m.StepState.error),
    ('Gift card', m.StepState.disabled),
  ];

  /// The buttons under the open step. The stepper's own row of buttons is wider than the
  /// content of a narrow phone, so they wrap here.
  Widget _controls(BuildContext context, m.ControlsDetails details) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          m.FilledButton(
            onPressed: details.onStepContinue,
            child: const Text('Continue'),
          ),
          m.TextButton(
            onPressed: details.onStepCancel,
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('Vertical, a step in each StepState'),
        m.Stepper(
          key: const Key('SRF-F03-vertical'),
          physics: const NeverScrollableScrollPhysics(),
          controlsBuilder: _controls,
          currentStep: _vertical,
          onStepTapped: (index) => setState(() => _vertical = index),
          onStepContinue: () =>
              setState(() => _vertical = (_vertical + 1).clamp(0, 3)),
          onStepCancel: () =>
              setState(() => _vertical = (_vertical - 1).clamp(0, 3)),
          steps: <m.Step>[
            for (final (i, (title, state)) in _states.indexed)
              m.Step(
                title: Text(title),
                subtitle: Text(state.name),
                state: state,
                isActive: i <= _vertical,
                content: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('The $title step.'),
                ),
              ),
          ],
        ),
        Readout('Vertical step: ${_states[_vertical].$1}'),
        const Caption('Horizontal'),
        SizedBox(
          height: 240,
          child: m.Stepper(
            key: const Key('SRF-F03-horizontal'),
            type: m.StepperType.horizontal,
            headerPadding: const EdgeInsets.symmetric(horizontal: 8),
            controlsBuilder: _controls,
            currentStep: _horizontal,
            onStepTapped: (index) => setState(() => _horizontal = index),
            onStepContinue: () =>
                setState(() => _horizontal = (_horizontal + 1).clamp(0, 2)),
            onStepCancel: () =>
                setState(() => _horizontal = (_horizontal - 1).clamp(0, 2)),
            steps: <m.Step>[
              for (final (i, title) in <String>['Bag', 'Ship', 'Pay'].indexed)
                m.Step(
                  title: Text(title),
                  isActive: i <= _horizontal,
                  state: i < _horizontal
                      ? m.StepState.complete
                      : m.StepState.indexed,
                  content: Text('The $title step.'),
                ),
            ],
          ),
        ),
        Readout('Horizontal step: ${_horizontal + 1}'),
      ],
    );
  }
}

/// SRF-F04: avatars, a grid tile with a header and a footer, and the drawer headers.
class SrfF04 extends StatelessWidget {
  const SrfF04({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final avatar = demoImage('avatar-01');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption(
          'CircleAvatar: initials, a photo, colors of the app\'s own',
        ),
        SampleRow(
          children: <Widget>[
            const m.CircleAvatar(
              key: Key('SRF-F04-initials'),
              child: Text('DS'),
            ),
            m.CircleAvatar(
              key: const Key('SRF-F04-photo'),
              backgroundImage: avatar == null ? null : NetworkImage(avatar),
              // A photo that fails to load leaves the plain circle, with no error.
              onBackgroundImageError: avatar == null ? null : (error, stack) {},
              child: avatar == null ? const Text('?') : null,
            ),
            m.CircleAvatar(
              key: const Key('SRF-F04-colors'),
              radius: 28,
              backgroundColor: palette.accent,
              foregroundColor: palette.onAccent,
              child: const Icon(m.Icons.person),
            ),
          ],
        ),
        const Caption('GridTile with a GridTileBar header and footer'),
        SizedBox(
          width: 180,
          height: 180,
          child: m.GridTile(
            key: const Key('SRF-F04-grid-tile'),
            header: const m.GridTileBar(
              backgroundColor: Color(0x8A000000),
              title: Text('Header'),
            ),
            footer: const m.GridTileBar(
              backgroundColor: Color(0x8A000000),
              title: Text('Canvas tote'),
              subtitle: Text('24.00'),
              trailing: Icon(m.Icons.favorite_border, color: Color(0xFFFFFFFF)),
            ),
            child: Image.asset(
              'assets/catalog/gfx/catalog_bag.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        const Caption('DrawerHeader'),
        SizedBox(
          width: 300,
          child: m.DrawerHeader(
            key: const Key('SRF-F04-drawer-header'),
            decoration: BoxDecoration(color: palette.secondaryContainer),
            child: const Text('A drawer header'),
          ),
        ),
        const Caption('UserAccountsDrawerHeader'),
        SizedBox(
          width: 300,
          child: m.UserAccountsDrawerHeader(
            key: const Key('SRF-F04-accounts-header'),
            decoration: BoxDecoration(color: palette.primary),
            accountName: const Text('Demo Shopper'),
            accountEmail: const Text('shopper@example.com'),
            currentAccountPicture: const m.CircleAvatar(child: Text('DS')),
            otherAccountsPictures: const <Widget>[
              m.CircleAvatar(child: Text('G')),
            ],
          ),
        ),
        const Caption('AboutListTile: it opens the about box'),
        const m.AboutListTile(
          key: Key('SRF-F04-about'),
          icon: Icon(m.Icons.info_outline),
          applicationName: 'rrmobile demo',
          applicationVersion: '1.0.0',
          aboutBoxChildren: <Widget>[
            Text('A made-up shop for testing session replay.'),
          ],
        ),
      ],
    );
  }
}

/// One made-up product of the tables.
class _Item {
  const _Item(this.name, this.size, this.price);

  final String name;
  final String size;
  final double price;
}

const List<_Item> _items = <_Item>[
  _Item('Canvas tote', 'One size', 24),
  _Item('Linen shirt', 'M', 48),
  _Item('Wool scarf', 'One size', 32),
  _Item('Rain jacket', 'L', 120),
  _Item('Leather belt', 'S', 36),
  _Item('Cotton socks', 'M', 9),
  _Item('Denim cap', 'One size', 19),
];

/// SRF-F06: tables of data: columns that sort, rows that select, a numeric column, pages.
class SrfF06 extends StatefulWidget {
  const SrfF06({super.key});

  @override
  State<SrfF06> createState() => _SrfF06State();
}

class _SrfF06State extends State<SrfF06> {
  late List<_Item> _rows = _items.take(4).toList();
  int _sortColumn = 0;
  bool _ascending = true;
  final Set<String> _selected = <String>{};
  final _OrdersSource _source = _OrdersSource();
  String _tapped = 'none';

  @override
  void dispose() {
    _source.dispose();
    super.dispose();
  }

  void _sort(int column, bool ascending) {
    setState(() {
      _sortColumn = column;
      _ascending = ascending;
      _rows = List<_Item>.of(_rows)
        ..sort((a, b) {
          final order = column == 0
              ? a.name.compareTo(b.name)
              : a.price.compareTo(b.price);
          return ascending ? order : -order;
        });
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('DataTable: tap a heading to sort, a row to select it'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: m.DataTable(
            key: const Key('SRF-F06-table'),
            sortColumnIndex: _sortColumn,
            sortAscending: _ascending,
            columns: <m.DataColumn>[
              m.DataColumn(label: const Text('Item'), onSort: _sort),
              const m.DataColumn(label: Text('Size')),
              m.DataColumn(
                label: const Text('Price'),
                numeric: true,
                onSort: _sort,
              ),
            ],
            rows: <m.DataRow>[
              for (final item in _rows)
                m.DataRow(
                  selected: _selected.contains(item.name),
                  onSelectChanged: (value) => setState(() {
                    if (value ?? false) {
                      _selected.add(item.name);
                    } else {
                      _selected.remove(item.name);
                    }
                  }),
                  cells: <m.DataCell>[
                    m.DataCell(Text(item.name)),
                    m.DataCell(Text(item.size)),
                    m.DataCell(Text(item.price.toStringAsFixed(2))),
                  ],
                ),
            ],
          ),
        ),
        Readout(
          'Selected: ${_selected.isEmpty ? 'none' : _selected.join(', ')}',
        ),
        const Caption('PaginatedDataTable: three rows a page'),
        m.PaginatedDataTable(
          key: const Key('SRF-F06-paginated'),
          header: const Text('Orders'),
          rowsPerPage: 3,
          columns: const <m.DataColumn>[
            m.DataColumn(label: Text('Item')),
            m.DataColumn(label: Text('Price'), numeric: true),
          ],
          source: _source,
        ),
        const Caption(
          'TableRowInkWell: rows of a Table that splash when tapped',
        ),
        Table(
          key: const Key('SRF-F06-ink-table'),
          border: TableBorder.all(color: palette.outlineVariant),
          children: <TableRow>[
            for (final item in _items.take(3))
              TableRow(
                children: <Widget>[
                  m.TableRowInkWell(
                    onTap: () => setState(() => _tapped = item.name),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(item.name),
                    ),
                  ),
                  m.TableRowInkWell(
                    onTap: () => setState(() => _tapped = item.name),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        item.price.toStringAsFixed(2),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        Readout('Tapped: $_tapped'),
      ],
    );
  }
}

/// The rows of the paginated table.
class _OrdersSource extends m.DataTableSource {
  @override
  m.DataRow? getRow(int index) {
    if (index >= _items.length) {
      return null;
    }
    final item = _items[index];
    return m.DataRow.byIndex(
      index: index,
      cells: <m.DataCell>[
        m.DataCell(Text(item.name)),
        m.DataCell(Text(item.price.toStringAsFixed(2))),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => _items.length;

  @override
  int get selectedRowCount => 0;
}
