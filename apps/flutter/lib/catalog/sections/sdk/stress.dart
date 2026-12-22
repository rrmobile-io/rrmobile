import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../sdk/markers.dart';
import '../../../sdk/recording.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../demo_link.dart';
import '../../row.dart';

// SDK-07: a screen where everything moves at once, to see what a recording costs: tiles that
// turn, grow and change color, a bar that runs, a spinner and a list that scrolls by itself.
// It is still until the switch is turned on, as every endless motion in the catalog is.

/// The row: a button that opens the stress test.
class Sdk07 extends StatelessWidget {
  const Sdk07({super.key});

  @override
  Widget build(BuildContext context) {
    return DemoButton(id: 'SDK-07-stress', label: 'Open the stress test');
  }
}

/// How long one turn of the screen's clock lasts. Each tile runs at its own pace on it.
const Duration _clock = Duration(seconds: 60);

const int _rowCount = 200;
const double _rowHeight = 44;
const Color _blue = Color(0xFF2F6BFF);

/// The screen SDK-07 opens.
class StressTestScreen extends StatefulWidget {
  const StressTestScreen({super.key, required this.set});

  final CatalogSet set;

  @override
  State<StressTestScreen> createState() => _StressTestScreenState();
}

class _StressTestScreenState extends State<StressTestScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    duration: _clock,
  );
  final ScrollController _list = ScrollController();
  Timer? _scroller;
  bool _running = false;
  int _row = 0;
  int _step = 1;

  @override
  void dispose() {
    _scroller?.cancel();
    _time.dispose();
    _list.dispose();
    super.dispose();
  }

  void _setRunning(bool running) {
    setState(() => _running = running);
    _scroller?.cancel();
    _scroller = null;
    if (running) {
      _time.repeat();
      // Four rows a second, down to the end of the list and back up.
      _scroller = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (_row + _step < 0 || _row + _step >= _rowCount) {
          _step = -_step;
        }
        _row += _step;
        if (_list.hasClients) {
          final end = _list.position.maxScrollExtent;
          _list.animateTo(
            math.min(_row * _rowHeight, end),
            duration: const Duration(milliseconds: 200),
            curve: Curves.linear,
          );
        }
      });
    } else {
      _time.stop();
      _time.value = 0;
    }
  }

  /// Seconds on the screen's clock.
  double get _seconds => _time.value * _clock.inMilliseconds / 1000;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      key: const Key('SDK-07-stress'),
      padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          RowSwitch(
            key: const Key('SDK-07-run'),
            label: 'Move everything',
            value: _running,
            onChanged: _setRunning,
          ),
          const SizedBox(height: 12),
          RRBlock(
            key: const Key('SDK-07-rates'),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: palette.outline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ListenableBuilder(
                  listenable: Recording.instance,
                  builder: (context, _) => Text(
                    '${Recording.instance.eventCount} events',
                    style: AppType.bodySmall.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _bar(palette),
          const SizedBox(height: 12),
          AnimatedBuilder(
            key: const Key('SDK-07-tiles'),
            animation: _time,
            builder: (context, _) => Wrap(
              runSpacing: 8,
              children: <Widget>[
                for (var index = 0; index < 8; index++) _tile(palette, index),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _spinner(palette),
              const SizedBox(width: 8),
              Text(
                'A spinner',
                style: AppType.bodySmall.copyWith(
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              key: const Key('SDK-07-list'),
              borderRadius: BorderRadius.circular(AppRadius.medium),
              child: ColoredBox(
                color: palette.surfaceContainerLow,
                child: ListView.builder(
                  controller: _list,
                  itemCount: _rowCount,
                  itemExtent: _rowHeight,
                  itemBuilder: (context, index) => _listRow(palette, index),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A bar that runs from end to end. It runs the same way in both layout directions, like
  /// the time it stands for.
  Widget _bar(Palette palette) {
    return Directionality(
      key: const Key('SDK-07-progress'),
      textDirection: TextDirection.ltr,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(
          height: 4,
          child: ColoredBox(
            color: palette.surfaceContainerHighest,
            child: LayoutBuilder(
              builder: (context, constraints) => AnimatedBuilder(
                animation: _time,
                builder: (context, _) {
                  if (!_running) {
                    return const SizedBox.shrink();
                  }
                  final width = constraints.maxWidth;
                  final phase = (_seconds / 1.4) % 1;
                  return Stack(
                    children: <Widget>[
                      Positioned(
                        left: phase * width * 1.3 - width * 0.3,
                        top: 0,
                        bottom: 0,
                        width: width * 0.3,
                        child: ColoredBox(color: palette.accent),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A tile that turns, grows and changes color, each tile at its own pace.
  Widget _tile(Palette palette, int index) {
    final turn = (_seconds / (1.4 + index * 0.09)) % 1;
    final grow = _backAndForth(_seconds / (0.7 + index * 0.04));
    final mix = _backAndForth(_seconds / (1.0 + index * 0.06));
    return FractionallySizedBox(
      widthFactor: 0.25,
      child: SizedBox(
        height: 64,
        child: Center(
          child: Transform.rotate(
            angle: turn * 2 * math.pi,
            child: Transform.scale(
              scale: 0.9 + 0.2 * grow,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Color.lerp(palette.accentContainer, _blue, mix),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Runs from 0 to 1 and back to 0 for every 2 of [value].
  double _backAndForth(double value) {
    final phase = value % 2;
    return phase <= 1 ? phase : 2 - phase;
  }

  Widget _spinner(Palette palette) {
    return switch (widget.set) {
      CatalogSet.material => SizedBox(
        width: 24,
        height: 24,
        // A spinner with a value is still; with none it turns without end.
        child: m.CircularProgressIndicator(
          key: const Key('SDK-07-spinner'),
          value: _running ? null : 0.25,
          strokeWidth: 3,
        ),
      ),
      CatalogSet.cupertino => c.CupertinoActivityIndicator(
        key: const Key('SDK-07-spinner'),
        animating: _running,
      ),
    };
  }

  Widget _listRow(Palette palette, int index) {
    final cents = 1200 + index * 35;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: index.isEven ? palette.accent : _blue,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Row ${index + 1}',
              style: AppType.bodyMedium.copyWith(color: palette.onSurface),
            ),
          ),
          Text(
            '\$${(cents / 100).toStringAsFixed(2)}',
            style: AppType.bodyMedium.copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
