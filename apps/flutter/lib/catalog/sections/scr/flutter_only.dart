import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-F01 to SCR-F03: what Flutter's lazy lists do that a recorder must know about: rows built
// off screen, lists that grow from the bottom or from a center, and headers that stay.

// ---------------------------------------------------------------------------------------------
// SCR-F01: which rows are built, which are in the cache area, and which are kept alive.

const double _f01Extent = 44;

/// The cache area of the list: 3 rows' worth above and below what is on screen.
const double _f01Cache = 3 * _f01Extent;

class ScrF01BuiltRows extends StatefulWidget {
  const ScrF01BuiltRows({super.key});

  @override
  State<ScrF01BuiltRows> createState() => _ScrF01BuiltRowsState();
}

class _ScrF01BuiltRowsState extends State<ScrF01BuiltRows> {
  final BuiltRows _built = BuiltRows();
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _built.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// The rows from [first] to [last], numbered from 1, whose boxes reach into the range of
  /// offsets from [start] to [end].
  (int, int) _rowsIn(double start, double end) {
    final first = (start / _f01Extent).floor() + 1;
    final last = (end / _f01Extent).ceil();
    return (first < 1 ? 1 : first, last);
  }

  Widget _readout(BuildContext context) {
    final built = _built.rows;
    if (!_controller.hasClients || built.isEmpty) {
      return const Readout('Built: none', key: Key('SCR-F01-readout'));
    }
    final position = _controller.position;
    final pixels = position.pixels;
    final viewport = position.viewportDimension;
    final (firstOn, lastOn) = _rowsIn(pixels, pixels + viewport);
    final (firstCache, lastCache) = _rowsIn(
      pixels - _f01Cache,
      pixels + viewport + _f01Cache,
    );
    final onScreen = <int>[];
    final cache = <int>[];
    final alive = <int>[];
    for (final row in built) {
      if (row >= firstOn && row <= lastOn) {
        onScreen.add(row);
      } else if (row >= firstCache && row <= lastCache) {
        cache.add(row);
      } else {
        alive.add(row);
      }
    }
    return Column(
      key: const Key('SCR-F01-readout'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout('Built: ${built.length} rows'),
        Readout('On screen: ${describeRows(onScreen)}'),
        Readout('Built in the cache area, off screen: ${describeRows(cache)}'),
        Readout('Kept alive far off screen: ${describeRows(alive)}'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption(
          'ListView.builder of 200 rows, cache area of 3 rows, every tenth row kept alive',
        ),
        ScrFrame(
          height: 220,
          child: ListView.builder(
            key: const Key('SCR-F01-list'),
            controller: _controller,
            itemExtent: _f01Extent,
            scrollCacheExtent: const ScrollCacheExtent.pixels(_f01Cache),
            itemCount: 200,
            itemBuilder: (context, index) => _F01Row(
              key: Key('SCR-F01-row-${index + 1}'),
              row: index + 1,
              tracker: _built,
            ),
          ),
        ),
        ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[_built, _controller]),
          builder: (context, _) => _readout(context),
        ),
      ],
    );
  }
}

/// A row that reports itself while it exists. Every tenth row asks to be kept alive, so it
/// stays built when it scrolls far away.
class _F01Row extends StatefulWidget {
  const _F01Row({super.key, required this.row, required this.tracker});

  final int row;
  final BuiltRows tracker;

  @override
  State<_F01Row> createState() => _F01RowState();
}

class _F01RowState extends State<_F01Row> with AutomaticKeepAliveClientMixin {
  bool get _keeps => widget.row % 10 == 0;

  @override
  bool get wantKeepAlive => _keeps;

  @override
  void initState() {
    super.initState();
    widget.tracker.add(widget.row);
  }

  @override
  void dispose() {
    widget.tracker.remove(widget.row);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = Palette.of(context);
    return ScrLine(
      label: 'Row ${widget.row}',
      tone: widget.row,
      trailing: _keeps
          ? Text(
              'kept alive',
              style: AppType.labelSmall.copyWith(color: palette.accent),
            )
          : null,
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-F02: a chat that grows from the bottom, and a list that grows both ways from a center.

class ScrF02Reversed extends StatefulWidget {
  const ScrF02Reversed({super.key});

  @override
  State<ScrF02Reversed> createState() => _ScrF02ReversedState();
}

class _ScrF02ReversedState extends State<ScrF02Reversed> {
  static const Key _center = ValueKey<String>('SCR-F02-center');

  /// Oldest first. The reversed list shows the last message at its bottom.
  final List<String> _messages = <String>[
    for (var i = 1; i <= 8; i++) 'Message $i',
  ];
  int _above = 5;
  int _below = 5;

  void _send() {
    setState(() => _messages.add('Message ${_messages.length + 1}'));
  }

  Widget _bubble(BuildContext context, int index) {
    final palette = Palette.of(context);
    final mine = index.isEven;
    return Align(
      key: Key('SCR-F02-message-${index + 1}'),
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: mine ? palette.primary : palette.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              _messages[index],
              style: AppType.bodyMedium.copyWith(
                color: mine ? palette.onPrimary : palette.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption(
          'ListView with reverse: the newest message at the bottom',
        ),
        ScrFrame(
          height: 200,
          child: ListView.builder(
            key: const Key('SCR-F02-chat'),
            reverse: true,
            itemCount: _messages.length,
            // Index 0 is at the bottom of a reversed list, so it is the newest message.
            itemBuilder: (context, index) =>
                _bubble(context, _messages.length - 1 - index),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('SCR-F02-send'),
            label: 'Send a message',
            onPressed: _send,
          ),
        ),
        const Caption(
          'CustomScrollView with center: rows above grow up, rows below grow down',
        ),
        ScrFrame(
          height: 200,
          child: CustomScrollView(
            key: const Key('SCR-F02-center-list'),
            center: _center,
            anchor: 0.4,
            slivers: <Widget>[
              SliverList.builder(
                itemCount: _above,
                itemBuilder: (context, index) => ScrLine(
                  key: Key('SCR-F02-above-${index + 1}'),
                  label: 'Above ${index + 1}',
                  tone: index + 2,
                ),
              ),
              SliverList.builder(
                key: _center,
                itemCount: _below,
                itemBuilder: (context, index) => ScrLine(
                  key: Key('SCR-F02-below-${index + 1}'),
                  label: index == 0
                      ? 'Below 1, the center'
                      : 'Below ${index + 1}',
                  tone: index,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('SCR-F02-add-above'),
              label: 'Add above',
              onPressed: () => setState(() => _above++),
            ),
            SetButton(
              key: const Key('SCR-F02-add-below'),
              label: 'Add below',
              onPressed: () => setState(() => _below++),
            ),
          ],
        ),
        Readout(
          'Messages: ${_messages.length} · Above: $_above · Below: $_below',
          key: const Key('SCR-F02-readout'),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-F03: headers that stay at the top while their section scrolls.

class _StayingHeader extends SliverPersistentHeaderDelegate {
  const _StayingHeader({
    required this.label,
    required this.color,
    required this.ink,
  });

  final String label;
  final Color color;
  final Color ink;

  @override
  double get maxExtent => 44;

  @override
  double get minExtent => 44;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(label, style: AppType.labelLarge.copyWith(color: ink)),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_StayingHeader oldDelegate) =>
      label != oldDelegate.label ||
      color != oldDelegate.color ||
      ink != oldDelegate.ink;
}

class ScrF03StayingHeaders extends StatelessWidget {
  const ScrF03StayingHeaders({super.key});

  SliverList _lines(String prefix, int count, [int tone = 0]) {
    return SliverList.builder(
      itemCount: count,
      itemBuilder: (context, index) => ScrLine(
        key: Key('SCR-F03-$prefix-${index + 1}'),
        label: '$prefix ${index + 1}',
        tone: index + tone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption(
          'SliverMainAxisGroup with a PinnedHeaderSliver per section',
        ),
        ScrFrame(
          height: 220,
          child: CustomScrollView(
            key: const Key('SCR-F03-sections'),
            slivers: <Widget>[
              for (final section in <String>['A', 'B', 'C', 'D'])
                SliverMainAxisGroup(
                  key: Key('SCR-F03-section-$section'),
                  slivers: <Widget>[
                    PinnedHeaderSliver(
                      child: ScrHeader(label: 'Section $section'),
                    ),
                    _lines('Item $section', 6),
                  ],
                ),
            ],
          ),
        ),
        const Caption('SliverPersistentHeader, pinned, then one floating'),
        ScrFrame(
          height: 220,
          child: CustomScrollView(
            key: const Key('SCR-F03-persistent'),
            slivers: <Widget>[
              SliverPersistentHeader(
                key: const Key('SCR-F03-pinned'),
                pinned: true,
                delegate: _StayingHeader(
                  label: 'Pinned header',
                  color: palette.accentContainer,
                  ink: palette.onAccentContainer,
                ),
              ),
              _lines('Line', 4),
              SliverPersistentHeader(
                key: const Key('SCR-F03-floating'),
                floating: true,
                delegate: _StayingHeader(
                  label: 'Floating header: scroll up a little to see it',
                  color: palette.secondaryContainer,
                  ink: palette.onSecondaryContainer,
                ),
              ),
              _lines('More', 20, 2),
            ],
          ),
        ),
        const Caption(
          'SliverResizingHeader, and a SliverFloatingHeader under it',
        ),
        ScrFrame(
          height: 220,
          child: CustomScrollView(
            key: const Key('SCR-F03-resizing'),
            slivers: <Widget>[
              SliverResizingHeader(
                key: const Key('SCR-F03-resizing-header'),
                minExtentPrototype: const SizedBox(height: 40),
                maxExtentPrototype: const SizedBox(height: 96),
                child: ColoredBox(
                  color: palette.accentContainer,
                  child: Center(
                    child: Text(
                      'Resizing header',
                      style: AppType.titleMedium.copyWith(
                        color: palette.onAccentContainer,
                      ),
                    ),
                  ),
                ),
              ),
              SliverFloatingHeader(
                key: const Key('SCR-F03-floating-header'),
                child: SizedBox(
                  height: 40,
                  child: ScrHeader(label: 'Floating header'),
                ),
              ),
              _lines('Row', 24, 1),
            ],
          ),
        ),
      ],
    );
  }
}
