import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import '../lay/parts.dart';
import 'enter_leave.dart';

// ANI-06: explicit transitions in a loop. They change their render object on every frame
// with no rebuild of the widgets above them. The loop is off until the row's switch is on.

/// ANI-06: each explicit transition in a loop, behind the row's switch.
class Ani06 extends StatefulWidget {
  const Ani06({super.key});

  @override
  State<Ani06> createState() => _Ani06State();
}

class _Ani06State extends State<Ani06> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  bool _running = false;

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  void _run(bool value) {
    setState(() => _running = value);
    if (value) {
      _loop.repeat(reverse: true);
    } else {
      _loop.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final first = layBoxColor(context, 0);
    final second = layBoxColor(context, 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('ANI-06-running'),
          label: 'Run the loops',
          value: _running,
          onChanged: _run,
        ),
        Readout(
          key: const Key('ANI-06-state'),
          'Running: ${_running ? 'yes' : 'no'}',
        ),
        const SizedBox(height: 8),
        Wrap(
          key: const Key('ANI-06-samples'),
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            AniCell(
              caption: 'AnimatedBuilder',
              child: AnimatedBuilder(
                animation: _loop,
                builder: (context, child) => Transform.rotate(
                  angle: _loop.value * math.pi,
                  child: child,
                ),
                child: const NumberBox('B', index: 0),
              ),
            ),
            AniCell(
              caption: 'RotationTransition',
              child: RotationTransition(
                turns: _loop,
                child: const NumberBox('R', index: 1),
              ),
            ),
            AniCell(
              caption: 'DecoratedBoxTransition',
              child: DecoratedBoxTransition(
                decoration: DecorationTween(
                  begin: BoxDecoration(
                    color: first,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  end: BoxDecoration(
                    color: second,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ).animate(_loop),
                child: const SizedBox(width: 40, height: 40),
              ),
            ),
            AniCell(
              caption: 'AlignTransition',
              child: LayArea(
                height: 44,
                child: AlignTransition(
                  alignment: AlignmentTween(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ).animate(_loop),
                  child: const NumberBox('A', index: 2, width: 32, height: 32),
                ),
              ),
            ),
            AniCell(
              caption: 'PositionedTransition',
              child: LayArea(
                height: 60,
                child: Stack(
                  children: <Widget>[
                    PositionedTransition(
                      rect: RelativeRectTween(
                        begin: const RelativeRect.fromLTRB(4, 4, 110, 26),
                        end: const RelativeRect.fromLTRB(70, 20, 4, 4),
                      ).animate(_loop),
                      child: NumberBox(
                        'P',
                        index: 3,
                        width: null,
                        height: null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AniCell(
              caption: 'RelativePositionedTransition',
              child: LayArea(
                height: 60,
                child: Stack(
                  children: <Widget>[
                    RelativePositionedTransition(
                      size: const Size(150, 60),
                      rect: RectTween(
                        begin: const Rect.fromLTWH(4, 4, 30, 30),
                        end: const Rect.fromLTWH(100, 14, 44, 42),
                      ).animate(_loop),
                      child: NumberBox(
                        'Q',
                        index: 4,
                        width: null,
                        height: null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AniCell(
              caption: 'DefaultTextStyleTransition',
              child: DefaultTextStyleTransition(
                style: TextStyleTween(
                  begin: AppType.bodySmall.copyWith(color: palette.onSurface),
                  end: AppType.titleLarge.copyWith(color: palette.accent),
                ).animate(_loop),
                child: const Text('Style'),
              ),
            ),
            AniCell(
              caption: 'MatrixTransition',
              child: MatrixTransition(
                animation: _loop,
                onTransform: (value) => Matrix4.identity()
                  ..setEntry(3, 2, 0.004)
                  ..rotateY(value * math.pi),
                child: const NumberBox('M', index: 5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
