import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import '../lay/parts.dart';

// ANI-09 and ANI-10: animations a finger drives, and the settings that slow or stop them.

/// ANI-09: a card dragged with a finger that springs back, and one that is flung along a
/// track and slows down.
class Ani09 extends StatefulWidget {
  const Ani09({super.key});

  @override
  State<Ani09> createState() => _Ani09State();
}

class _Ani09State extends State<Ani09> with TickerProviderStateMixin {
  // The spring runs from 1 (where the finger let go) to 0 (home).
  late final AnimationController _spring = AnimationController.unbounded(
    vsync: this,
  )..addListener(_springTick);

  // The flung card's position along its track, in points.
  late final AnimationController _fling = AnimationController.unbounded(
    vsync: this,
  )..addListener(() => setState(() {}));

  Offset _drag = Offset.zero;
  Offset _letGo = Offset.zero;
  String _springState = 'still';
  String _flingState = 'still';
  double _track = 200;

  static const SpringDescription _description = SpringDescription(
    mass: 1,
    stiffness: 260,
    damping: 14,
  );

  @override
  void dispose() {
    _spring.dispose();
    _fling.dispose();
    super.dispose();
  }

  void _springTick() {
    setState(() {
      _drag = _letGo * _spring.value;
      if (!_spring.isAnimating) {
        _springState = 'still';
      }
    });
  }

  void _springBack() {
    _letGo = _drag;
    setState(() => _springState = 'springing back');
    _spring.value = 1;
    _spring.animateWith(SpringSimulation(_description, 1, 0, 0)).whenComplete(
      () {
        if (mounted) {
          setState(() => _springState = 'still');
        }
      },
    );
  }

  void _flingWith(double velocity) {
    setState(
      () => _flingState = 'flung at ${velocity.toStringAsFixed(0)} pt/s',
    );
    _fling
        .animateWith(
          BoundedFrictionSimulation(0.05, _fling.value, velocity, 0, _track),
        )
        .whenComplete(() {
          if (mounted) {
            setState(() => _flingState = 'slowed to a stop');
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Drag the card: it springs back (SpringSimulation)'),
        LayArea(
          width: double.infinity,
          height: 120,
          child: Center(
            child: Transform.translate(
              offset: _drag,
              child: GestureDetector(
                key: const Key('ANI-09-card'),
                onPanStart: (_) {
                  _spring.stop();
                  setState(() => _springState = 'dragging');
                },
                onPanUpdate: (details) =>
                    setState(() => _drag += details.delta),
                onPanEnd: (_) => _springBack(),
                child: const NumberBox('Drag', index: 0, width: 80, height: 56),
              ),
            ),
          ),
        ),
        Readout(key: const Key('ANI-09-state'), 'Spring card: $_springState'),
        const Caption(
          'Fling the card sideways: it slows down (FrictionSimulation)',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            _track = math.max(0.0, constraints.maxWidth - 80 - 8);
            final x = _fling.value.clamp(0.0, _track);
            final rtl = Directionality.of(context) == TextDirection.rtl;
            return LayArea(
              key: const Key('ANI-09-track'),
              height: 64,
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: rtl ? null : 4 + x,
                    right: rtl ? 4 + x : null,
                    top: 4,
                    child: GestureDetector(
                      key: const Key('ANI-09-fling'),
                      onHorizontalDragStart: (_) {
                        _fling.stop();
                        setState(() => _flingState = 'dragging');
                      },
                      onHorizontalDragUpdate: (details) {
                        final delta = rtl
                            ? -details.delta.dx
                            : details.delta.dx;
                        _fling.value = (_fling.value + delta).clamp(
                          0.0,
                          _track,
                        );
                      },
                      onHorizontalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        _flingWith(rtl ? -velocity : velocity);
                      },
                      child: const NumberBox(
                        'Fling',
                        index: 1,
                        width: 80,
                        height: 54,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Readout('Flung card: $_flingState'),
      ],
    );
  }
}

/// ANI-10: the system's setting, a switch that stops every ticker under it, and a slider that
/// slows every animation in the app.
class Ani10 extends StatefulWidget {
  const Ani10({super.key});

  @override
  State<Ani10> createState() => _Ani10State();
}

class _Ani10State extends State<Ani10> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  bool _running = false;
  bool _tickersOn = true;
  bool _moved = false;
  double _dilation = 1;

  @override
  void dispose() {
    _loop.dispose();
    // The slow-down is for the whole app; it must not outlive this row.
    timeDilation = 1;
    super.dispose();
  }

  void _run(bool value) {
    setState(() => _running = value);
    if (value) {
      _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final disabled = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Readout(
          key: const Key('ANI-10-disabled'),
          'MediaQuery.disableAnimations: ${disabled ? 'on' : 'off'} (the system setting)',
        ),
        const Caption('TickerMode'),
        RowSwitch(
          key: const Key('ANI-10-run'),
          label: 'Run the loop',
          value: _running,
          onChanged: _run,
        ),
        RowSwitch(
          key: const Key('ANI-10-tickers'),
          label: 'Tickers on under the TickerMode',
          value: _tickersOn,
          onChanged: (value) => setState(() => _tickersOn = value),
        ),
        const SizedBox(height: 8),
        TickerMode(
          enabled: _tickersOn,
          child: RotationTransition(
            key: const Key('ANI-10-animated'),
            turns: _loop,
            child: const NumberBox('T', index: 2, width: 44, height: 44),
          ),
        ),
        Readout(
          'Loop: ${_running ? (_tickersOn ? 'running' : 'held by TickerMode') : 'off'}',
        ),
        const Caption('timeDilation: slows every animation in the app'),
        SetSlider(
          key: const Key('ANI-10-scale'),
          value: _dilation,
          min: 1,
          max: 10,
          divisions: 9,
          onChanged: (value) {
            setState(() => _dilation = value);
            timeDilation = value;
          },
        ),
        Readout('timeDilation: ${_dilation.toStringAsFixed(0)}×'),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('ANI-10-move'),
          label: 'Move the box',
          onPressed: () => setState(() => _moved = !_moved),
        ),
        const SizedBox(height: 8),
        LayArea(
          height: 40,
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 500),
            alignment: _moved
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: NumberBox('M', index: 3, width: 32, height: 32),
            ),
          ),
        ),
        Readout(
          key: const Key('ANI-10-took'),
          'The move takes ${(500 * _dilation).toStringAsFixed(0)} ms',
        ),
        Text(
          'The slider is set back to 1× when this screen closes.',
          style: AppType.bodySmall.copyWith(color: palette.onSurfaceVariant),
        ),
      ],
    );
  }
}
