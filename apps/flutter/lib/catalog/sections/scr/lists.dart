import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-01 to SCR-03: long lists, lists whose rows change, and horizontal lists in a vertical one.

// ---------------------------------------------------------------------------------------------
// SCR-01: 1,000 rows on a screen of their own.

/// How the list of SCR-01 is built.
enum _LongListKind { builder, separated, sliver }

/// How the rows of the builder list get their height.
enum _RowExtent { free, itemExtent, prototype }

/// The rows of SCR-01 are 1,000, in 20 groups of 50, each group under a header. The headers are
/// entries of the list like the rows, so the list has 1,020 entries.
const int _groupSize = 50;
const int _rowCount = 1000;
const int _entryCount = _rowCount + _rowCount ~/ _groupSize;
const double _rowHeight = 56;

/// The row number (from 1) of an entry, or null when the entry is a group header.
int? _rowOfEntry(int entry) {
  final group = entry ~/ (_groupSize + 1);
  final place = entry % (_groupSize + 1);
  if (place == 0) {
    return null;
  }
  return group * _groupSize + place;
}

/// The screen of SCR-01: 1,000 rows in a lazy list, built one of three ways.
class Scr01LongList extends StatefulWidget {
  const Scr01LongList({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Scr01LongList> createState() => _Scr01LongListState();
}

class _Scr01LongListState extends State<Scr01LongList> {
  final BuiltRows _built = BuiltRows();
  _LongListKind _kind = _LongListKind.builder;
  _RowExtent _extent = _RowExtent.free;

  @override
  void dispose() {
    _built.dispose();
    super.dispose();
  }

  Widget _row(BuildContext context, int row) {
    final palette = Palette.of(context);
    final tile = switch (widget.set) {
      CatalogSet.material => m.ListTile(
        leading: _Dot(tone: row),
        title: Text('Row $row'),
        trailing: Text('#${row.toString().padLeft(4, '0')}'),
      ),
      CatalogSet.cupertino => c.CupertinoListTile(
        leading: _Dot(tone: row),
        title: Text('Row $row'),
        additionalInfo: Text('#${row.toString().padLeft(4, '0')}'),
      ),
    };
    return TrackedRow(
      key: Key('SCR-01-row-$row'),
      index: row,
      tracker: _built,
      child: SizedBox(
        height: _rowHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: palette.outlineVariant)),
          ),
          child: Center(child: tile),
        ),
      ),
    );
  }

  Widget _header(int group) {
    final first = group * _groupSize + 1;
    return SizedBox(
      key: Key('SCR-01-header-${group + 1}'),
      height: _rowHeight,
      child: ScrHeader(
        label: 'Group ${group + 1}: rows $first to ${first + _groupSize - 1}',
      ),
    );
  }

  Widget _entry(BuildContext context, int entry) {
    final row = _rowOfEntry(entry);
    return row == null
        ? _header(entry ~/ (_groupSize + 1))
        : _row(context, row);
  }

  Widget _list(BuildContext context) {
    switch (_kind) {
      case _LongListKind.builder:
        return ListView.builder(
          key: Key('SCR-01-builder-${_extent.name}'),
          itemCount: _entryCount,
          itemExtent: _extent == _RowExtent.itemExtent ? _rowHeight : null,
          prototypeItem: _extent == _RowExtent.prototype
              ? SizedBox(height: _rowHeight, child: _header(0))
              : null,
          itemBuilder: _entry,
        );
      case _LongListKind.separated:
        return ListView.separated(
          key: const Key('SCR-01-separated'),
          itemCount: _entryCount,
          itemBuilder: _entry,
          separatorBuilder: (context, index) => SizedBox(
            height: 2,
            child: ColoredBox(color: Palette.of(context).outline),
          ),
        );
      case _LongListKind.sliver:
        return CustomScrollView(
          key: const Key('SCR-01-sliver'),
          slivers: <Widget>[
            for (var group = 0; group < _rowCount ~/ _groupSize; group++)
              SliverMainAxisGroup(
                slivers: <Widget>[
                  SliverToBoxAdapter(child: _header(group)),
                  SliverList.builder(
                    itemCount: _groupSize,
                    itemBuilder: (context, index) =>
                        _row(context, group * _groupSize + index + 1),
                  ),
                ],
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SetChoice<_LongListKind>(
                key: const Key('SCR-01-kind'),
                value: _kind,
                options: const <_LongListKind, String>{
                  _LongListKind.builder: 'builder',
                  _LongListKind.separated: 'separated',
                  _LongListKind.sliver: 'SliverList',
                },
                onChanged: (kind) => setState(() => _kind = kind),
              ),
              if (_kind == _LongListKind.builder) ...<Widget>[
                const SizedBox(height: 8),
                SetChoice<_RowExtent>(
                  key: const Key('SCR-01-extent'),
                  value: _extent,
                  options: const <_RowExtent, String>{
                    _RowExtent.free: 'Measured',
                    _RowExtent.itemExtent: 'itemExtent',
                    _RowExtent.prototype: 'prototype',
                  },
                  onChanged: (extent) => setState(() => _extent = extent),
                ),
              ],
              ListenableBuilder(
                listenable: _built,
                builder: (context, _) {
                  final rows = _built.rows;
                  return Readout(
                    rows.isEmpty
                        ? 'Built: none'
                        : 'Built: Row ${rows.first} to Row ${rows.last} '
                              '(${rows.length} rows)',
                    key: const Key('SCR-01-built'),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        Expanded(child: _list(context)),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.tone});

  final int tone;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 24,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scrTone(Palette.of(context), tone),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-02: rows that are inserted, removed and moved, each with an animation.

enum _AnimatedKind { list, sliver, grid }

class Scr02ItemChanges extends StatefulWidget {
  const Scr02ItemChanges({super.key});

  @override
  State<Scr02ItemChanges> createState() => _Scr02ItemChangesState();
}

class _Scr02ItemChangesState extends State<Scr02ItemChanges> {
  static const Duration _duration = Duration(milliseconds: 350);

  List<int> _items = <int>[1, 2, 3, 4];
  int _next = 5;
  int _generation = 0;
  _AnimatedKind _kind = _AnimatedKind.list;
  String _last = 'none';

  GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  GlobalKey<SliverAnimatedListState> _sliverKey =
      GlobalKey<SliverAnimatedListState>();
  GlobalKey<AnimatedGridState> _gridKey = GlobalKey<AnimatedGridState>();

  void _insertAt(int index, int item) {
    _items.insert(index, item);
    switch (_kind) {
      case _AnimatedKind.list:
        _listKey.currentState?.insertItem(index, duration: _duration);
      case _AnimatedKind.sliver:
        _sliverKey.currentState?.insertItem(index, duration: _duration);
      case _AnimatedKind.grid:
        _gridKey.currentState?.insertItem(index, duration: _duration);
    }
  }

  int _removeAt(int index) {
    final item = _items.removeAt(index);
    Widget gone(BuildContext context, Animation<double> animation) =>
        _item(context, item, animation, removed: true);
    switch (_kind) {
      case _AnimatedKind.list:
        _listKey.currentState?.removeItem(index, gone, duration: _duration);
      case _AnimatedKind.sliver:
        _sliverKey.currentState?.removeItem(index, gone, duration: _duration);
      case _AnimatedKind.grid:
        _gridKey.currentState?.removeItem(index, gone, duration: _duration);
    }
    return item;
  }

  void _insert() {
    setState(() {
      final item = _next++;
      _insertAt(0, item);
      _last = 'inserted Item $item';
    });
  }

  void _remove(int item) {
    final index = _items.indexOf(item);
    if (index < 0) {
      return;
    }
    setState(() {
      _removeAt(index);
      _last = 'removed Item $item';
    });
  }

  /// Moves the first item to the end: it leaves its place and comes in at the other end.
  void _move() {
    if (_items.length < 2) {
      return;
    }
    setState(() {
      final item = _removeAt(0);
      _insertAt(_items.length, item);
      _last = 'moved Item $item to the end';
    });
  }

  void _reset() {
    setState(() {
      _items = <int>[1, 2, 3, 4];
      _next = 5;
      _generation++;
      _listKey = GlobalKey<AnimatedListState>();
      _sliverKey = GlobalKey<SliverAnimatedListState>();
      _gridKey = GlobalKey<AnimatedGridState>();
      _last = 'reset';
    });
  }

  Widget _item(
    BuildContext context,
    int item,
    Animation<double> animation, {
    bool removed = false,
  }) {
    final close = GestureDetector(
      key: Key('SCR-02-remove-$item'),
      onTap: removed ? null : () => _remove(item),
      child: const Padding(padding: EdgeInsets.all(6), child: Text('✕')),
    );
    if (_kind == _AnimatedKind.grid) {
      return ScaleTransition(
        key: removed ? null : Key('SCR-02-item-$item'),
        scale: animation,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ScrBlock(label: 'Item $item', tone: item),
            ),
            PositionedDirectional(top: 0, end: 0, child: close),
          ],
        ),
      );
    }
    return SizeTransition(
      key: removed ? null : Key('SCR-02-item-$item'),
      sizeFactor: animation,
      child: FadeTransition(
        opacity: animation,
        child: ScrLine(label: 'Item $item', tone: item, trailing: close),
      ),
    );
  }

  Widget _sample() {
    switch (_kind) {
      case _AnimatedKind.list:
        return AnimatedList(
          key: _listKey,
          initialItemCount: _items.length,
          itemBuilder: (context, index, animation) =>
              _item(context, _items[index], animation),
        );
      case _AnimatedKind.sliver:
        return CustomScrollView(
          slivers: <Widget>[
            const SliverToBoxAdapter(
              child: ScrHeader(label: 'SliverAnimatedList'),
            ),
            SliverAnimatedList(
              key: _sliverKey,
              initialItemCount: _items.length,
              itemBuilder: (context, index, animation) =>
                  _item(context, _items[index], animation),
            ),
          ],
        );
      case _AnimatedKind.grid:
        return AnimatedGrid(
          key: _gridKey,
          padding: const EdgeInsets.all(8),
          initialItemCount: _items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.4,
          ),
          itemBuilder: (context, index, animation) =>
              _item(context, _items[index], animation),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetChoice<_AnimatedKind>(
            key: const Key('SCR-02-kind'),
            value: _kind,
            options: const <_AnimatedKind, String>{
              _AnimatedKind.list: 'AnimatedList',
              _AnimatedKind.sliver: 'Sliver',
              _AnimatedKind.grid: 'Grid',
            },
            onChanged: (kind) => setState(() => _kind = kind),
          ),
        ),
        const SizedBox(height: 10),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('SCR-02-insert'),
              label: 'Insert',
              onPressed: _insert,
            ),
            SetButton(
              key: const Key('SCR-02-move'),
              label: 'Move',
              onPressed: _move,
            ),
            SetButton(
              key: const Key('SCR-02-remove'),
              label: 'Remove',
              onPressed: _items.isEmpty ? null : () => _remove(_items.first),
            ),
            SetButton(
              key: const Key('SCR-02-reset'),
              label: 'Reset',
              onPressed: _reset,
            ),
          ],
        ),
        const SizedBox(height: 10),
        ScrFrame(
          height: 220,
          child: KeyedSubtree(
            key: ValueKey<String>('SCR-02-${_kind.name}-$_generation'),
            child: _sample(),
          ),
        ),
        Readout('Last: $_last', key: const Key('SCR-02-readout')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-03: horizontal lists inside a vertical one, as the shop's home is.

const List<String> _shelves = <String>[
  'New in',
  'Dresses',
  'Shirts',
  'Shoes',
  'Bags',
];

class Scr03Shelves extends StatelessWidget {
  const Scr03Shelves({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ScrFrame(
      height: 300,
      child: ListView.separated(
        key: const Key('SCR-03-list'),
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: _shelves.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final shelf = _shelves[index];
          final slug = shelf.toLowerCase().replaceAll(' ', '-');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, bottom: 6),
                child: Text(
                  shelf,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
              ),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  key: Key('SCR-03-shelf-$slug'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: 12,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, card) => ScrBlock(
                    key: Key('SCR-03-$slug-${card + 1}'),
                    label: '$shelf ${card + 1}',
                    tone: card + index,
                    width: 112,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
