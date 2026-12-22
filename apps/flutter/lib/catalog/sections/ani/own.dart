import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../row.dart';
import '../lay/parts.dart';
import 'enter_leave.dart';

// ANI-51 and ANI-F01: animations the app builds from the parts Flutter gives, and changes
// that reach the screen with no widget rebuilt.

/// ANI-51: a Ticker of the app's own, a staggered entrance, keyframes in a sequence, and an
/// AnimatedWidget and an ImplicitlyAnimatedWidget the app wrote.
class Ani51 extends StatefulWidget {
  const Ani51({super.key});

  @override
  State<Ani51> createState() => _Ani51State();
}

class _Ani51State extends State<Ani51> with TickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  int _frames = 0;
  Duration _elapsed = Duration.zero;

  late final AnimationController _stagger = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..addStatusListener((_) => setState(() {}));

  late final AnimationController _keys = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..addStatusListener((_) => setState(() {}));

  // Keyframes: grow, hold, shrink part way, grow again.
  late final Animation<double> _width = TweenSequence<double>(
    <TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 40,
          end: 200,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem<double>(tween: ConstantTween<double>(200), weight: 20),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 200, end: 100),
        weight: 20,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 100, end: 160),
        weight: 20,
      ),
    ],
  ).animate(_keys);

  double _level = 0.2;

  @override
  void dispose() {
    _ticker.dispose();
    _stagger.dispose();
    _keys.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    setState(() {
      _frames++;
      _elapsed = elapsed;
    });
    if (elapsed >= const Duration(seconds: 1)) {
      _ticker.stop();
    }
  }

  void _runTicker() {
    if (_ticker.isActive) {
      return;
    }
    setState(() {
      _frames = 0;
      _elapsed = Duration.zero;
    });
    _ticker.start();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A Ticker of the app’s own, for one second'),
        SetButton(
          key: const Key('ANI-51-ticker'),
          label: 'Run the ticker',
          onPressed: _runTicker,
        ),
        Readout(
          'Ticker: ${_ticker.isActive ? 'running' : 'stopped'}; '
          '$_frames frames in ${_elapsed.inMilliseconds} ms',
        ),
        const Caption('A staggered entrance: five Intervals of one controller'),
        SetButton(
          key: const Key('ANI-51-stagger'),
          label: 'Play the entrance',
          onPressed: () => _stagger.forward(from: 0),
        ),
        Readout('Entrance: ${aniStatus(_stagger.status)}'),
        const SizedBox(height: 8),
        Row(
          key: const Key('ANI-51-steps'),
          children: <Widget>[
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _Entrance(
                  animation: CurvedAnimation(
                    parent: _stagger,
                    curve: Interval(
                      i * 0.15,
                      i * 0.15 + 0.4,
                      curve: Curves.easeOut,
                    ),
                  ),
                  child: NumberBox('${i + 1}', index: i, width: 44, height: 44),
                ),
              ),
          ],
        ),
        const Caption('Keyframes in a TweenSequence'),
        SetButton(
          key: const Key('ANI-51-keyframes'),
          label: 'Play the keyframes',
          onPressed: () => _keys.forward(from: 0),
        ),
        Readout('Keyframes: ${aniStatus(_keys.status)}'),
        const SizedBox(height: 8),
        AnimatedBuilder(
          key: const Key('ANI-51-values'),
          animation: _width,
          builder: (context, _) => NumberBox(
            '${_width.value.round()}',
            index: 1,
            width: _width.value,
            height: 32,
          ),
        ),
        const Caption('An AnimatedWidget of the app’s own, on the keyframes'),
        _Wobble(
          key: const Key('ANI-51-animatable'),
          animation: _keys,
          child: const NumberBox('W', index: 2),
        ),
        const Caption('An ImplicitlyAnimatedWidget of the app’s own'),
        SetButton(
          key: const Key('ANI-51-level-change'),
          label: 'Change the level',
          onPressed: () => setState(() => _level = _level < 0.5 ? 0.9 : 0.2),
        ),
        const SizedBox(height: 8),
        AnimatedLevel(
          key: const Key('ANI-51-transition'),
          level: _level,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOut,
        ),
        Readout('Level: ${(_level * 100).round()}%'),
      ],
    );
  }
}

/// Fades a child in and lifts it up as its animation runs.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.8),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}

/// An AnimatedWidget of the app's own: tilts its child back and forth as the animation runs.
class _Wobble extends AnimatedWidget {
  const _Wobble({
    super.key,
    required Animation<double> animation,
    required this.child,
  }) : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final value = (listenable as Animation<double>).value;
    return Transform.rotate(
      angle: math.sin(value * math.pi * 4) * 0.4,
      child: child,
    );
  }
}

/// An ImplicitlyAnimatedWidget of the app's own: a bar that animates to a new level.
class AnimatedLevel extends ImplicitlyAnimatedWidget {
  const AnimatedLevel({
    super.key,
    required this.level,
    required super.duration,
    super.curve,
  });

  /// From 0 to 1.
  final double level;

  @override
  AnimatedWidgetBaseState<AnimatedLevel> createState() => _AnimatedLevelState();
}

class _AnimatedLevelState extends AnimatedWidgetBaseState<AnimatedLevel> {
  Tween<double>? _level;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _level = visitor(
      _level,
      widget.level,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    final level = _level?.evaluate(animation) ?? widget.level;
    return LayArea(
      height: 24,
      width: double.infinity,
      child: FractionallySizedBox(
        widthFactor: level.clamp(0.0, 1.0),
        alignment: AlignmentDirectional.centerStart,
        child: ColoredBox(color: layBoxColor(context, 0)),
      ),
    );
  }
}

/// Counts builds and paints of ANI-F01's samples. Plain fields, not notifiers: changing a
/// notifier during a build is not allowed, and the count is read after the run.
class _Counts {
  int builds = 0;
  int paints = 0;
}

/// ANI-F01: four boxes that change opacity, position and drawing with no widget rebuilt.
/// The samples are built once and kept, so a rebuild of the row does not rebuild them; the
/// readout counts their builds and the painter's paints.
class AniF01 extends StatefulWidget {
  const AniF01({super.key});

  @override
  State<AniF01> createState() => _AniF01State();
}

class _AniF01State extends State<AniF01> with SingleTickerProviderStateMixin {
  final _Counts _counts = _Counts();

  late final AnimationController _controller =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _controller.reverse();
        }
        setState(() {});
      });

  // Built once: the same widget object every time the row builds.
  late final Widget _samples = _F01Samples(
    animation: _controller,
    counts: _counts,
  );

  int _buildsAtStart = 0;
  int _paintsAtStart = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _play() {
    _buildsAtStart = _counts.builds;
    _paintsAtStart = _counts.paints;
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final running = _controller.isAnimating;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SetButton(
          key: const Key('ANI-F01-play'),
          label: 'Play',
          onPressed: running ? null : _play,
        ),
        Readout(
          key: const Key('ANI-F01-state'),
          running
              ? 'Running…'
              : 'Last run: ${_counts.builds - _buildsAtStart} rebuilds of the boxes, '
                    '${_counts.paints - _paintsAtStart} paints of the drawing',
        ),
        const SizedBox(height: 8),
        _samples,
      ],
    );
  }
}

class _F01Samples extends StatelessWidget {
  const _F01Samples({required this.animation, required this.counts});

  final Animation<double> animation;
  final _Counts counts;

  @override
  Widget build(BuildContext context) {
    counts.builds++;
    final palette = Palette.of(context);
    return Wrap(
      key: const Key('ANI-F01-samples'),
      spacing: 12,
      runSpacing: 12,
      children: <Widget>[
        AniCell(
          width: 140,
          caption: 'FadeTransition',
          child: FadeTransition(
            opacity: Tween<double>(begin: 1, end: 0.15).animate(animation),
            child: const NumberBox('1', index: 0),
          ),
        ),
        AniCell(
          width: 140,
          caption: 'SlideTransition',
          child: ClipRect(
            child: SizedBox(
              width: 140,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset.zero,
                  end: const Offset(2, 0),
                ).animate(animation),
                child: const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: NumberBox('2', index: 1),
                ),
              ),
            ),
          ),
        ),
        AniCell(
          width: 140,
          caption: 'Flow',
          child: SizedBox(
            width: 140,
            height: 44,
            child: Flow(
              delegate: _SlideFlowDelegate(animation),
              children: const <Widget>[NumberBox('3', index: 2)],
            ),
          ),
        ),
        AniCell(
          width: 140,
          caption: 'CustomPainter, repaint',
          child: CustomPaint(
            size: const Size(140, 44),
            painter: _ArcPainter(
              animation: animation,
              color: palette.accent,
              track: palette.outlineVariant,
              counts: counts,
            ),
          ),
        ),
      ],
    );
  }
}

/// Moves its one child along at paint time.
class _SlideFlowDelegate extends FlowDelegate {
  _SlideFlowDelegate(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paintChildren(FlowPaintingContext context) {
    final child = context.getChildSize(0)!;
    final travel = context.size.width - child.width;
    context.paintChild(
      0,
      transform: Matrix4.translationValues(travel * animation.value, 0, 0),
    );
  }

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      constraints.loosen();

  @override
  bool shouldRepaint(_SlideFlowDelegate oldDelegate) =>
      animation != oldDelegate.animation;
}

/// Draws an arc that grows with the animation. The animation repaints it directly.
class _ArcPainter extends CustomPainter {
  _ArcPainter({
    required this.animation,
    required this.color,
    required this.track,
    required this.counts,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final Color track;
  final _Counts counts;

  @override
  void paint(Canvas canvas, Size size) {
    counts.paints++;
    final center = Offset(22, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: 18);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, 18, stroke..color = track);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * animation.value,
      false,
      stroke..color = color,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) =>
      color != oldDelegate.color || track != oldDelegate.track;
}
