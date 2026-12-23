import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'kit.dart';

// SCR-10 to SCR-13: lists driven by a drag past their edge, rows that swipe, scrollbars and
// overscroll.

// ---------------------------------------------------------------------------------------------
// SCR-10: pull to refresh, on a screen of its own.

enum _RefreshKind { standard, adaptive, noSpinner }

class Scr10Refresh extends StatefulWidget {
  const Scr10Refresh({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Scr10Refresh> createState() => _Scr10RefreshState();
}

class _Scr10RefreshState extends State<Scr10Refresh> {
  final GlobalKey<m.RefreshIndicatorState> _indicator =
      GlobalKey<m.RefreshIndicatorState>();
  _RefreshKind _kind = _RefreshKind.standard;
  final List<int> _rows = <int>[for (var i = 1; i <= 12; i++) i];
  int _refreshes = 0;
  bool _refreshing = false;
  String _status = 'idle';
  Timer? _timer;
  Completer<void>? _done;

  @override
  void dispose() {
    _timer?.cancel();
    if (_done != null && !_done!.isCompleted) {
      _done!.complete();
    }
    super.dispose();
  }

  /// Waits two seconds, then adds a row at the top.
  Future<void> _refresh() {
    if (_done != null && !_done!.isCompleted) {
      return _done!.future;
    }
    final done = Completer<void>();
    _done = done;
    setState(() {
      _refreshing = true;
      _status = 'refreshing';
    });
    _timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _refreshing = false;
        _refreshes++;
        _rows.insert(0, 100 + _refreshes);
        _status = 'done, $_refreshes so far';
      });
      done.complete();
    });
    return done.future;
  }

  /// The button, for platforms with no touch: Material's indicator can be shown in code, the
  /// Cupertino control cannot, so there the button runs the refresh and a line shows it.
  void _start() {
    switch (widget.set) {
      case CatalogSet.material:
        final indicator = _indicator.currentState;
        if (indicator != null && _kind != _RefreshKind.noSpinner) {
          indicator.show();
        } else {
          _refresh();
        }
      case CatalogSet.cupertino:
        _refresh();
    }
  }

  Widget _row(int row) {
    final label = row > 100 ? 'New row ${row - 100}' : 'Row $row';
    return ScrLine(key: Key('SCR-10-row-$row'), label: label, tone: row);
  }

  Widget _busyLine(BuildContext context) {
    final palette = Palette.of(context);
    return ColoredBox(
      key: const Key('SCR-10-busy'),
      color: palette.accentContainer,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: <Widget>[
            if (widget.set == CatalogSet.cupertino) ...<Widget>[
              const c.CupertinoActivityIndicator(radius: 8),
              const SizedBox(width: 10),
            ],
            Text(
              'Refreshing…',
              style: AppType.bodyMedium.copyWith(
                color: palette.onAccentContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _material(BuildContext context) {
    final list = ListView(
      key: const Key('SCR-10-list'),
      physics: const AlwaysScrollableScrollPhysics(),
      children: <Widget>[
        if (_kind == _RefreshKind.noSpinner && _refreshing) _busyLine(context),
        for (final row in _rows) _row(row),
      ],
    );
    return switch (_kind) {
      _RefreshKind.standard => m.RefreshIndicator(
        key: _indicator,
        onRefresh: _refresh,
        child: list,
      ),
      _RefreshKind.adaptive => m.RefreshIndicator.adaptive(
        key: _indicator,
        onRefresh: _refresh,
        child: list,
      ),
      _RefreshKind.noSpinner => m.RefreshIndicator.noSpinner(
        key: _indicator,
        onRefresh: _refresh,
        onStatusChange: (status) {
          if (status != null && mounted) {
            setState(() => _status = 'pull: ${status.name}');
          }
        },
        child: list,
      ),
    };
  }

  Widget _cupertino(BuildContext context) {
    return CustomScrollView(
      key: const Key('SCR-10-list'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: <Widget>[
        c.CupertinoSliverRefreshControl(
          key: const Key('SCR-10-control'),
          onRefresh: _refresh,
        ),
        if (_refreshing) SliverToBoxAdapter(child: _busyLine(context)),
        SliverList.list(children: <Widget>[for (final row in _rows) _row(row)]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (widget.set == CatalogSet.material) ...<Widget>[
                SetChoice<_RefreshKind>(
                  key: const Key('SCR-10-kind'),
                  value: _kind,
                  options: const <_RefreshKind, String>{
                    _RefreshKind.standard: 'Default',
                    _RefreshKind.adaptive: 'adaptive',
                    _RefreshKind.noSpinner: 'noSpinner',
                  },
                  onChanged: (kind) => setState(() => _kind = kind),
                ),
                const SizedBox(height: 8),
              ],
              SetButton(
                key: const Key('SCR-10-start'),
                label: 'Refresh now',
                onPressed: _refreshing ? null : _start,
              ),
              Readout('Refresh: $_status', key: const Key('SCR-10-readout')),
            ],
          ),
        ),
        Expanded(
          child: switch (widget.set) {
            CatalogSet.material => _material(context),
            CatalogSet.cupertino => _cupertino(context),
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-11: rows that swipe away, and rows that slide open to show two actions.

class Scr11Swipe extends StatefulWidget {
  const Scr11Swipe({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Scr11Swipe> createState() => _Scr11SwipeState();
}

class _Scr11SwipeState extends State<Scr11Swipe> {
  List<int> _dismissible = <int>[1, 2, 3, 4];
  String _last = 'none';

  void _reset() {
    setState(() {
      _dismissible = <int>[1, 2, 3, 4];
      _last = 'reset';
    });
  }

  Widget _background(BuildContext context, {required bool start}) {
    final palette = Palette.of(context);
    final color = start ? palette.secondaryContainer : palette.errorContainer;
    final ink = start ? palette.onSecondaryContainer : palette.onErrorContainer;
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Align(
          alignment: start
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          child: Text(
            start ? 'Archive' : 'Delete',
            style: AppType.labelLarge.copyWith(color: ink),
          ),
        ),
      ),
    );
  }

  /// An action of a sliding row. Material uses the package's own action, which is a Material
  /// button; Cupertino uses one made of base widgets, so no Material is in its tree.
  Widget _action(
    BuildContext context, {
    required int row,
    required String label,
    required Color color,
    required Color ink,
  }) {
    void run(BuildContext context) {
      setState(() => _last = '$label on Slide $row');
    }

    return switch (widget.set) {
      CatalogSet.material => SlidableAction(
        key: Key('SCR-11-slide-$row-${label.toLowerCase()}'),
        onPressed: run,
        backgroundColor: color,
        foregroundColor: ink,
        label: label,
      ),
      CatalogSet.cupertino => Expanded(
        child: Builder(
          builder: (context) => GestureDetector(
            key: Key('SCR-11-slide-$row-${label.toLowerCase()}'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Slidable.of(context)?.close();
              run(context);
            },
            child: ColoredBox(
              color: color,
              child: Center(
                child: Text(
                  label,
                  style: AppType.labelLarge.copyWith(color: ink),
                ),
              ),
            ),
          ),
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption(
          'Dismissible: swipe toward the end to archive, the start to delete',
        ),
        ScrFrame(
          child: Column(
            children: <Widget>[
              for (final row in _dismissible)
                Dismissible(
                  key: Key('SCR-11-dismiss-$row'),
                  background: _background(context, start: true),
                  secondaryBackground: _background(context, start: false),
                  onDismissed: (direction) {
                    setState(() {
                      _dismissible.remove(row);
                      _last = direction == DismissDirection.startToEnd
                          ? 'archived Row $row'
                          : 'deleted Row $row';
                    });
                  },
                  child: ScrLine(label: 'Row $row', tone: row),
                ),
            ],
          ),
        ),
        const Caption('Slidable: slide open to show two actions'),
        ScrFrame(
          child: SlidableAutoCloseBehavior(
            child: Column(
              children: <Widget>[
                for (var row = 1; row <= 3; row++)
                  Slidable(
                    key: Key('SCR-11-slide-$row'),
                    groupTag: 'SCR-11',
                    startActionPane: ActionPane(
                      motion: const DrawerMotion(),
                      extentRatio: 0.45,
                      children: <Widget>[
                        _action(
                          context,
                          row: row,
                          label: 'Pin',
                          color: palette.secondaryContainer,
                          ink: palette.onSecondaryContainer,
                        ),
                        _action(
                          context,
                          row: row,
                          label: 'Share',
                          color: palette.primaryContainer,
                          ink: palette.onPrimaryContainer,
                        ),
                      ],
                    ),
                    endActionPane: ActionPane(
                      motion: const BehindMotion(),
                      extentRatio: 0.45,
                      children: <Widget>[
                        _action(
                          context,
                          row: row,
                          label: 'Flag',
                          color: palette.accentContainer,
                          ink: palette.onAccentContainer,
                        ),
                        _action(
                          context,
                          row: row,
                          label: 'Delete',
                          color: palette.error,
                          ink: palette.onError,
                        ),
                      ],
                    ),
                    child: ScrLine(label: 'Slide $row', tone: row + 2),
                  ),
              ],
            ),
          ),
        ),
        Readout('Last: $_last', key: const Key('SCR-11-readout')),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('SCR-11-reset'),
          label: 'Reset',
          onPressed: _reset,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-12: scrollbars.

/// A list of 40 lines in a box, with a scrollbar built around it by [bar]. The scroll behavior
/// draws no scrollbar of its own, so desktop and the web do not show a second one.
class _BarBox extends StatefulWidget {
  const _BarBox({required this.id, required this.label, required this.bar});

  final String id;
  final String label;
  final Widget Function(ScrollController controller, Widget list) bar;

  @override
  State<_BarBox> createState() => _BarBoxState();
}

class _BarBoxState extends State<_BarBox> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ListView.builder(
      controller: _controller,
      itemCount: 40,
      itemBuilder: (context, index) =>
          ScrLine(label: 'Line ${index + 1}', tone: index),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Caption(widget.label),
        ScrFrame(
          height: 140,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false),
            child: KeyedSubtree(
              key: Key(widget.id),
              child: widget.bar(_controller, list),
            ),
          ),
        ),
      ],
    );
  }
}

class Scr12Scrollbars extends StatelessWidget {
  const Scr12Scrollbars({super.key, required this.set});

  final CatalogSet set;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final raw = _BarBox(
      id: 'SCR-12-raw',
      label: 'RawScrollbar, thick, with a track',
      bar: (controller, list) => RawScrollbar(
        controller: controller,
        thumbVisibility: true,
        trackVisibility: true,
        thickness: 12,
        radius: const Radius.circular(6),
        thumbColor: palette.accent,
        trackColor: palette.surfaceContainerHighest,
        trackBorderColor: palette.outlineVariant,
        interactive: true,
        child: list,
      ),
    );
    final boxes = switch (set) {
      CatalogSet.material => <Widget>[
        _BarBox(
          id: 'SCR-12-always',
          label: 'Scrollbar, always shown',
          bar: (controller, list) => m.Scrollbar(
            controller: controller,
            thumbVisibility: true,
            child: list,
          ),
        ),
        _BarBox(
          id: 'SCR-12-scrolling',
          label: 'Scrollbar, while scrolling',
          bar: (controller, list) =>
              m.Scrollbar(controller: controller, child: list),
        ),
        _BarBox(
          id: 'SCR-12-drag',
          label: 'Scrollbar, drag the thumb',
          bar: (controller, list) => m.Scrollbar(
            controller: controller,
            thumbVisibility: true,
            interactive: true,
            thickness: 10,
            child: list,
          ),
        ),
        _BarBox(
          id: 'SCR-12-theme',
          label: 'ScrollbarTheme, thick, with a track',
          bar: (controller, list) => m.ScrollbarTheme(
            data: m.ScrollbarThemeData(
              thickness: const WidgetStatePropertyAll<double>(14),
              thumbColor: WidgetStatePropertyAll<Color>(palette.primary),
              trackColor: WidgetStatePropertyAll<Color>(
                palette.surfaceContainerHighest,
              ),
              radius: const Radius.circular(7),
            ),
            child: m.Scrollbar(
              controller: controller,
              thumbVisibility: true,
              trackVisibility: true,
              child: list,
            ),
          ),
        ),
        raw,
      ],
      CatalogSet.cupertino => <Widget>[
        _BarBox(
          id: 'SCR-12-always',
          label: 'CupertinoScrollbar, always shown',
          bar: (controller, list) => c.CupertinoScrollbar(
            controller: controller,
            thumbVisibility: true,
            child: list,
          ),
        ),
        _BarBox(
          id: 'SCR-12-scrolling',
          label: 'CupertinoScrollbar, while scrolling',
          bar: (controller, list) =>
              c.CupertinoScrollbar(controller: controller, child: list),
        ),
        _BarBox(
          id: 'SCR-12-drag',
          label: 'CupertinoScrollbar, press and drag',
          bar: (controller, list) => c.CupertinoScrollbar(
            controller: controller,
            thumbVisibility: true,
            thickness: 6,
            thicknessWhileDragging: 12,
            child: list,
          ),
        ),
        raw,
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < boxes.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: boxes[i]),
              const SizedBox(width: 8),
              Expanded(
                child: i + 1 < boxes.length ? boxes[i + 1] : const SizedBox(),
              ),
            ],
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------
// SCR-13: physics and overscroll indicators.

class Scr13Overscroll extends StatefulWidget {
  const Scr13Overscroll({super.key});

  @override
  State<Scr13Overscroll> createState() => _Scr13OverscrollState();
}

class _Scr13OverscrollState extends State<Scr13Overscroll> {
  double _stretch = 0.3;

  Widget _list(String id, ScrollPhysics physics) {
    return ListView.builder(
      key: Key(id),
      physics: physics,
      itemCount: 12,
      itemBuilder: (context, index) =>
          ScrLine(label: 'Line ${index + 1}', tone: index),
    );
  }

  /// A box with a list in it. The app's scroll behavior adds no indicator and no scrollbar, so
  /// each box shows only the effect it names.
  Widget _box(BuildContext context, String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Caption(label),
        ScrFrame(
          height: 130,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(overscroll: false, scrollbars: false),
            child: child,
          ),
        ),
      ],
    );
  }

  Widget _pair(Widget a, Widget b) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: a),
        const SizedBox(width: 8),
        Expanded(child: b),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    const bouncing = BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
    const clamping = ClampingScrollPhysics();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _pair(
          _box(
            context,
            'BouncingScrollPhysics',
            _list('SCR-13-bouncing', bouncing),
          ),
          _box(
            context,
            'ClampingScrollPhysics',
            _list('SCR-13-clamping', clamping),
          ),
        ),
        _pair(
          _box(
            context,
            'StretchingOverscrollIndicator',
            StretchingOverscrollIndicator(
              axisDirection: AxisDirection.down,
              child: _list('SCR-13-stretching', clamping),
            ),
          ),
          _box(
            context,
            'GlowingOverscrollIndicator',
            GlowingOverscrollIndicator(
              axisDirection: AxisDirection.down,
              color: palette.accent,
              child: _list('SCR-13-glowing', clamping),
            ),
          ),
        ),
        _pair(
          _box(
            context,
            'ScrollConfiguration: bounce for all',
            ScrollConfiguration(
              behavior: const _BounceEverywhere(),
              child: _list(
                'SCR-13-configuration',
                const AlwaysScrollableScrollPhysics(),
              ),
            ),
          ),
          _box(
            context,
            'StretchEffect, held',
            StretchEffect(
              key: const Key('SCR-13-stretch-effect'),
              stretchStrength: _stretch,
              axis: Axis.vertical,
              child: _list('SCR-13-stretched', clamping),
            ),
          ),
        ),
        const Caption('The stretch of the StretchEffect box'),
        SetSlider(
          key: const Key('SCR-13-strength'),
          value: _stretch,
          min: -1,
          max: 1,
          onChanged: (value) => setState(() => _stretch = value),
        ),
        Readout(
          'Stretch: ${_stretch.toStringAsFixed(2)}',
          key: const Key('SCR-13-readout'),
        ),
      ],
    );
  }
}

/// A scroll behavior that makes every list under it bounce, whatever the platform.
class _BounceEverywhere extends ScrollBehavior {
  const _BounceEverywhere();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
