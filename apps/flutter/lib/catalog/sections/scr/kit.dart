import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';

// Small parts the rows of the Lists and scrolling section share. All are base widgets, so they
// are the same in both catalogs.

/// The fill of a block, picked by a number, so neighbouring blocks differ.
Color scrTone(Palette palette, int tone) {
  final tones = <Color>[
    palette.surfaceContainerHigh,
    palette.secondaryContainer,
    palette.accentContainer,
    palette.surfaceContainerHighest,
    palette.primaryContainer,
  ];
  return tones[tone % tones.length];
}

/// The text color that goes with [scrTone].
Color scrOnTone(Palette palette, int tone) {
  return tone % 5 == 2 ? palette.onAccentContainer : palette.onSurface;
}

/// A colored box with a centered label: a card, a cell or a tile.
class ScrBlock extends StatelessWidget {
  const ScrBlock({
    super.key,
    required this.label,
    this.tone = 0,
    this.width,
    this.height,
  });

  final String label;
  final int tone;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scrTone(palette, tone),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppType.labelMedium.copyWith(
                color: scrOnTone(palette, tone),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One plain line of a list: a number badge and a label, with a line under it.
class ScrLine extends StatelessWidget {
  const ScrLine({super.key, required this.label, this.tone = 0, this.trailing});

  final String label;
  final int tone;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: palette.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        child: Row(
          children: <Widget>[
            SizedBox.square(
              dimension: 24,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scrTone(palette, tone),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppType.bodyMedium.copyWith(color: palette.onSurface),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// A box with a border, which holds a sample that scrolls. The section screen scrolls itself,
/// so a list inside it needs a height of its own. With no height, the box takes its child's.
class ScrFrame extends StatelessWidget {
  const ScrFrame({super.key, this.height, required this.child});

  final double? height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SizedBox(
      height: height,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: palette.outlineVariant),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: ColoredBox(color: palette.surfaceContainerLow, child: child),
        ),
      ),
    );
  }
}

/// A header line of a group of rows.
class ScrHeader extends StatelessWidget {
  const ScrHeader({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ColoredBox(
      color: palette.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            label,
            style: AppType.labelLarge.copyWith(color: palette.onSurface),
          ),
        ),
      ),
    );
  }
}

/// Keeps the numbers of the rows of a list that exist right now. A row adds itself when it is
/// built for the first time and takes itself out when it is thrown away, so a readout can show
/// which rows a lazy list holds. Listeners are told after the frame, never during a build.
class BuiltRows extends ChangeNotifier {
  final Set<int> _rows = <int>{};
  bool _scheduled = false;
  bool _disposed = false;

  /// The rows that exist, in order.
  List<int> get rows => _rows.toList()..sort();

  void add(int row) {
    _rows.add(row);
    _schedule();
  }

  void remove(int row) {
    _rows.remove(row);
    _schedule();
  }

  void _schedule() {
    if (_scheduled || _disposed) {
      return;
    }
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_disposed) {
        notifyListeners();
      }
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Reports itself to a [BuiltRows] while it exists.
class TrackedRow extends StatefulWidget {
  const TrackedRow({
    super.key,
    required this.index,
    required this.tracker,
    required this.child,
  });

  final int index;
  final BuiltRows tracker;
  final Widget child;

  @override
  State<TrackedRow> createState() => _TrackedRowState();
}

class _TrackedRowState extends State<TrackedRow> {
  @override
  void initState() {
    super.initState();
    widget.tracker.add(widget.index);
  }

  @override
  void dispose() {
    widget.tracker.remove(widget.index);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Says a list of numbers as short ranges: "1–4, 9, 12–14".
String describeRows(List<int> rows) {
  if (rows.isEmpty) {
    return 'none';
  }
  final parts = <String>[];
  var start = rows.first;
  var end = rows.first;
  for (final row in rows.skip(1)) {
    if (row == end + 1) {
      end = row;
      continue;
    }
    parts.add(start == end ? '$start' : '$start–$end');
    start = row;
    end = row;
  }
  parts.add(start == end ? '$start' : '$start–$end');
  return parts.join(', ');
}
