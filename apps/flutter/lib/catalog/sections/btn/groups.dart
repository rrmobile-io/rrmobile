import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// BTN-08 to BTN-11: buttons in groups, a button with a menu beside it, segmented pickers and
// touch areas larger than what is drawn.

/// BTN-08: three buttons side by side, which wrap to a column when the row is narrow.
class Btn08 extends StatefulWidget {
  const Btn08({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn08> createState() => _Btn08State();
}

class _Btn08State extends State<Btn08> {
  String _last = 'none';

  void _press(String name) => setState(() => _last = name);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(context),
        },
        Readout('Last: $_last'),
      ],
    );
  }

  List<Widget> _buttons(String part) {
    return <Widget>[
      m.TextButton(
        key: Key('BTN-08-$part-cancel'),
        onPressed: () => _press('Cancel'),
        child: const Text('Cancel'),
      ),
      m.OutlinedButton(
        key: Key('BTN-08-$part-later'),
        onPressed: () => _press('Later'),
        child: const Text('Later'),
      ),
      m.FilledButton(
        key: Key('BTN-08-$part-save'),
        onPressed: () => _press('Save'),
        child: const Text('Save'),
      ),
    ];
  }

  List<Widget> _material() {
    return <Widget>[
      const Caption('OverflowBar, full width'),
      OverflowBar(
        key: const Key('BTN-08-standard'),
        spacing: 8,
        overflowSpacing: 8,
        alignment: MainAxisAlignment.end,
        children: _buttons('standard'),
      ),
      const Caption('OverflowBar in a narrow box: it turns into a column'),
      SizedBox(
        width: 160,
        child: OverflowBar(
          key: const Key('BTN-08-narrow'),
          spacing: 8,
          overflowSpacing: 8,
          overflowAlignment: OverflowBarAlignment.end,
          children: _buttons('narrow'),
        ),
      ),
      const Caption('ButtonBar (deprecated)'),
      // ignore: deprecated_member_use
      m.ButtonBar(
        key: const Key('BTN-08-button-bar'),
        children: _buttons('button-bar'),
      ),
    ];
  }

  List<Widget> _cupertino(BuildContext context) {
    final palette = Palette.of(context);
    Widget group(String part, {double? width}) {
      return SizedBox(
        width: width,
        child: DecoratedBox(
          key: Key('BTN-08-$part'),
          decoration: BoxDecoration(
            color: palette.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: OverflowBar(
            overflowAlignment: OverflowBarAlignment.center,
            children: <Widget>[
              for (final name in <String>['Cancel', 'Later', 'Save'])
                c.CupertinoButton(
                  key: Key('BTN-08-$part-${name.toLowerCase()}'),
                  onPressed: () => _press(name),
                  child: Text(name),
                ),
            ],
          ),
        ),
      );
    }

    return <Widget>[
      const Caption('A row of CupertinoButtons in one rounded box'),
      group('standard'),
      const Caption('The same in a narrow box: it turns into a column'),
      group('narrow', width: 140),
    ];
  }
}

/// BTN-09: a main action, with an arrow beside it that opens a menu of the other actions.
class Btn09 extends StatefulWidget {
  const Btn09({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn09> createState() => _Btn09State();
}

class _Btn09State extends State<Btn09> {
  String _last = 'none';

  static const List<String> _others = <String>[
    'Save as draft',
    'Save a copy',
    'Discard',
  ];

  void _press(String name) => setState(() => _last = name);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: switch (widget.set) {
            CatalogSet.material => _material(),
            CatalogSet.cupertino => _cupertino(),
          },
        ),
        Readout('Last: $_last'),
      ],
    );
  }

  List<Widget> _material() {
    return <Widget>[
      m.FilledButton(
        key: const Key('BTN-09-primary'),
        onPressed: () => _press('Save'),
        child: const Text('Save'),
      ),
      const SizedBox(width: 4),
      m.MenuAnchor(
        key: const Key('BTN-09-menu'),
        menuChildren: <Widget>[
          for (final name in _others)
            m.MenuItemButton(
              key: Key('BTN-09-item-${_others.indexOf(name)}'),
              onPressed: () => _press(name),
              child: Text(name),
            ),
        ],
        builder: (context, controller, child) {
          return m.IconButton.filledTonal(
            key: const Key('BTN-09-open'),
            tooltip: 'More ways to save',
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
            icon: const Icon(m.Icons.arrow_drop_down),
          );
        },
      ),
    ];
  }

  List<Widget> _cupertino() {
    return <Widget>[
      c.CupertinoButton.filled(
        key: const Key('BTN-09-primary'),
        onPressed: () => _press('Save'),
        child: const Text('Save'),
      ),
      const SizedBox(width: 4),
      c.CupertinoMenuAnchor(
        key: const Key('BTN-09-menu'),
        menuChildren: <Widget>[
          for (final name in _others)
            c.CupertinoMenuItem(
              key: Key('BTN-09-item-${_others.indexOf(name)}'),
              onPressed: () => _press(name),
              child: Text(name),
            ),
        ],
        builder: (context, controller, child) {
          return c.CupertinoButton.tinted(
            key: const Key('BTN-09-open'),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
            child: const Icon(c.CupertinoIcons.chevron_down),
          );
        },
      ),
    ];
  }
}

/// BTN-10: segmented pickers, with text, icons and both, and one segment disabled.
class Btn10 extends StatefulWidget {
  const Btn10({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn10> createState() => _Btn10State();
}

class _Btn10State extends State<Btn10> {
  String _size = 'M';
  String _view = 'grid';
  Set<String> _sort = <String>{'price'};
  String _segmented = 'day';
  String _sliding = 'grid';
  String _slidingText = 'all';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: switch (widget.set) {
        CatalogSet.material => _material(),
        CatalogSet.cupertino => _cupertino(),
      },
    );
  }

  List<Widget> _material() {
    return <Widget>[
      const Caption('One choice, text; L is disabled'),
      m.SegmentedButton<String>(
        key: const Key('BTN-10-single'),
        segments: const <m.ButtonSegment<String>>[
          m.ButtonSegment<String>(value: 'S', label: Text('S')),
          m.ButtonSegment<String>(value: 'M', label: Text('M')),
          m.ButtonSegment<String>(value: 'L', label: Text('L'), enabled: false),
          m.ButtonSegment<String>(value: 'XL', label: Text('XL')),
        ],
        selected: <String>{_size},
        onSelectionChanged: (value) => setState(() => _size = value.first),
      ),
      const Caption('One choice, icons'),
      m.SegmentedButton<String>(
        key: const Key('BTN-10-single-icon'),
        showSelectedIcon: false,
        segments: const <m.ButtonSegment<String>>[
          m.ButtonSegment<String>(
            value: 'grid',
            icon: Icon(m.Icons.grid_view),
            tooltip: 'Grid',
          ),
          m.ButtonSegment<String>(
            value: 'list',
            icon: Icon(m.Icons.view_list),
            tooltip: 'List',
          ),
          m.ButtonSegment<String>(
            value: 'map',
            icon: Icon(m.Icons.map),
            tooltip: 'Map',
          ),
        ],
        selected: <String>{_view},
        onSelectionChanged: (value) => setState(() => _view = value.first),
      ),
      const Caption('Many choices, icons and text'),
      m.SegmentedButton<String>(
        key: const Key('BTN-10-multi'),
        multiSelectionEnabled: true,
        emptySelectionAllowed: true,
        segments: const <m.ButtonSegment<String>>[
          m.ButtonSegment<String>(
            value: 'price',
            icon: Icon(m.Icons.sell),
            label: Text('Price'),
          ),
          m.ButtonSegment<String>(
            value: 'new',
            icon: Icon(m.Icons.new_releases),
            label: Text('New'),
          ),
        ],
        selected: _sort,
        onSelectionChanged: (value) => setState(() => _sort = value),
      ),
      Readout(
        'Size: $_size; view: $_view; sort: ${_sort.isEmpty ? 'none' : _sort.join(', ')}',
      ),
    ];
  }

  List<Widget> _cupertino() {
    Widget label(String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text(text),
    );
    return <Widget>[
      const Caption('CupertinoSegmentedControl, text; Year is disabled'),
      c.CupertinoSegmentedControl<String>(
        key: const Key('BTN-10-text'),
        groupValue: _segmented,
        disabledChildren: const <String>{'year'},
        children: <String, Widget>{
          'day': label('Day'),
          'week': label('Week'),
          'year': label('Year'),
        },
        onValueChanged: (value) => setState(() => _segmented = value),
      ),
      const Caption('CupertinoSlidingSegmentedControl, icons'),
      c.CupertinoSlidingSegmentedControl<String>(
        key: const Key('BTN-10-icons'),
        groupValue: _sliding,
        children: const <String, Widget>{
          'grid': Padding(
            padding: EdgeInsets.all(6),
            child: Icon(c.CupertinoIcons.square_grid_2x2),
          ),
          'list': Padding(
            padding: EdgeInsets.all(6),
            child: Icon(c.CupertinoIcons.list_bullet),
          ),
          'map': Padding(
            padding: EdgeInsets.all(6),
            child: Icon(c.CupertinoIcons.map),
          ),
        },
        onValueChanged: (value) => setState(() => _sliding = value ?? _sliding),
      ),
      const Caption(
        'CupertinoSlidingSegmentedControl, icons and text; Sale is disabled',
      ),
      c.CupertinoSlidingSegmentedControl<String>(
        key: const Key('BTN-10-both'),
        groupValue: _slidingText,
        disabledChildren: const <String>{'sale'},
        children: <String, Widget>{
          'all': _iconText(c.CupertinoIcons.square_stack, 'All'),
          'new': _iconText(c.CupertinoIcons.sparkles, 'New'),
          'sale': _iconText(c.CupertinoIcons.tag, 'Sale'),
        },
        onValueChanged: (value) =>
            setState(() => _slidingText = value ?? _slidingText),
      ),
      Readout('Range: $_segmented; view: $_sliding; filter: $_slidingText'),
    ];
  }

  Widget _iconText(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Text(text),
        ],
      ),
    );
  }
}

/// BTN-11: a small drawing with a larger touch area. An outline shows the box that takes
/// touches, so a recording can be checked against it.
class Btn11 extends StatefulWidget {
  const Btn11({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Btn11> createState() => _Btn11State();
}

class _Btn11State extends State<Btn11> {
  int _taps = 0;

  void _tap() => setState(() => _taps++);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(),
          CatalogSet.cupertino => _cupertino(),
        },
        const Caption(
          'GestureDetector with HitTestBehavior.opaque around padding',
        ),
        _Outlined(
          child: GestureDetector(
            key: const Key('BTN-11-gesture'),
            behavior: HitTestBehavior.opaque,
            onTap: _tap,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Icon(c.CupertinoIcons.star, size: 16),
            ),
          ),
        ),
        Readout('Taps: $_taps'),
      ],
    );
  }

  List<Widget> _material() {
    const icon = Icon(m.Icons.close);
    return <Widget>[
      const Caption('A 16 point icon: padded to 48 points, and shrink-wrapped'),
      SampleRow(
        children: <Widget>[
          _Outlined(
            child: m.IconButton(
              key: const Key('BTN-11-padded'),
              iconSize: 16,
              style: m.IconButton.styleFrom(
                tapTargetSize: m.MaterialTapTargetSize.padded,
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
              ),
              onPressed: _tap,
              icon: icon,
            ),
          ),
          _Outlined(
            child: m.IconButton(
              key: const Key('BTN-11-shrink-wrap'),
              iconSize: 16,
              style: m.IconButton.styleFrom(
                tapTargetSize: m.MaterialTapTargetSize.shrinkWrap,
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
              ),
              onPressed: _tap,
              icon: icon,
            ),
          ),
        ],
      ),
      const Caption('VisualDensity: standard, comfortable, compact'),
      SampleRow(
        children: <Widget>[
          for (final (name, density) in <(String, m.VisualDensity)>[
            ('standard', m.VisualDensity.standard),
            ('comfortable', m.VisualDensity.comfortable),
            ('compact', m.VisualDensity.compact),
          ])
            _Outlined(
              child: m.OutlinedButton(
                key: Key('BTN-11-$name'),
                style: m.OutlinedButton.styleFrom(visualDensity: density),
                onPressed: _tap,
                child: Text(name),
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _cupertino() {
    const icon = Icon(c.CupertinoIcons.xmark, size: 16);
    return <Widget>[
      const Caption('A 16 point icon: minimumSize 44 points, and none'),
      SampleRow(
        children: <Widget>[
          _Outlined(
            child: c.CupertinoButton(
              key: const Key('BTN-11-padded'),
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(
                c.kMinInteractiveDimensionCupertino,
              ),
              onPressed: _tap,
              child: icon,
            ),
          ),
          _Outlined(
            child: c.CupertinoButton(
              key: const Key('BTN-11-shrink-wrap'),
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              onPressed: _tap,
              child: icon,
            ),
          ),
        ],
      ),
    ];
  }
}

/// Draws a thin outline over the box of its child, to show how large the child is laid out.
class _Outlined extends StatelessWidget {
  const _Outlined({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: Palette.of(context).accent),
      ),
      child: child,
    );
  }
}
