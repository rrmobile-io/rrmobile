import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../row.dart';
import 'parts.dart';

// LAY-09: layouts the app writes itself: a delegate for many children, a delegate for one,
// a Flow that places its children at paint time, and a render object of the app's own.

/// LAY-09: a circle of boxes laid out by a delegate, the same with Flow, a single child placed
/// by a delegate, and a RenderBox the app wrote.
class Lay09 extends StatefulWidget {
  const Lay09({super.key});

  @override
  State<Lay09> createState() => _Lay09State();
}

class _Lay09State extends State<Lay09> with SingleTickerProviderStateMixin {
  // Turns the Flow's circle. It runs only when its button is pressed.
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..addStatusListener((_) => setState(() {}));

  static const int _count = 6;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _play() {
    if (_turn.status == AnimationStatus.completed) {
      _turn.reverse();
    } else {
      _turn.forward();
    }
  }

  String get _state => switch (_turn.status) {
    AnimationStatus.forward => 'turning forward',
    AnimationStatus.reverse => 'turning back',
    AnimationStatus.completed => 'turned by a sixth',
    AnimationStatus.dismissed => 'at rest',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('CustomMultiChildLayout with LayoutId: a circle of six'),
        LayArea(
          key: const Key('LAY-09-layout'),
          width: 170,
          height: 170,
          child: CustomMultiChildLayout(
            delegate: _CircleLayoutDelegate(_count),
            children: <Widget>[
              for (var i = 0; i < _count; i++)
                LayoutId(
                  id: i,
                  child: NumberBox('${i + 1}', index: i),
                ),
            ],
          ),
        ),
        const Caption('Flow: the same circle, moved at paint time'),
        LayArea(
          key: const Key('LAY-09-flow'),
          width: 170,
          height: 170,
          child: Flow(
            delegate: _CircleFlowDelegate(_turn),
            children: <Widget>[
              for (var i = 0; i < _count; i++)
                NumberBox(String.fromCharCode(65 + i), index: i),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('LAY-09-turn'),
          label: 'Turn the circle',
          onPressed: _play,
        ),
        Readout('Flow: $_state'),
        const Caption('CustomSingleChildLayout: one child at the bottom end'),
        LayArea(
          key: const Key('LAY-09-single'),
          width: 200,
          height: 70,
          child: CustomSingleChildLayout(
            delegate: _CornerDelegate(Directionality.of(context)),
            child: const NumberBox('1', index: 2, width: 60, height: 30),
          ),
        ),
        const Caption('A RenderBox of the app: five dots it paints itself'),
        const LayArea(
          key: Key('LAY-09-render'),
          width: 200,
          child: Padding(padding: EdgeInsets.all(8), child: DotRow(count: 5)),
        ),
      ],
    );
  }
}

/// Places its children on a circle.
class _CircleLayoutDelegate extends MultiChildLayoutDelegate {
  _CircleLayoutDelegate(this.count);

  final int count;

  @override
  void performLayout(Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 24;
    for (var i = 0; i < count; i++) {
      if (!hasChild(i)) {
        continue;
      }
      final child = layoutChild(i, BoxConstraints.loose(size));
      final angle = -math.pi / 2 + i * 2 * math.pi / count;
      final position =
          center +
          Offset(math.cos(angle), math.sin(angle)) * radius -
          Offset(child.width / 2, child.height / 2);
      positionChild(i, position);
    }
  }

  @override
  bool shouldRelayout(_CircleLayoutDelegate oldDelegate) =>
      count != oldDelegate.count;
}

/// Paints its children on a circle, turned by an animation. The children are laid out once;
/// only their painting moves, with no new layout and no rebuild.
class _CircleFlowDelegate extends FlowDelegate {
  _CircleFlowDelegate(this.turn) : super(repaint: turn);

  final Animation<double> turn;

  @override
  void paintChildren(FlowPaintingContext context) {
    final size = context.size;
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 24;
    final count = context.childCount;
    for (var i = 0; i < count; i++) {
      final child = context.getChildSize(i)!;
      final angle = -math.pi / 2 + (i + turn.value) * 2 * math.pi / count;
      final position =
          center +
          Offset(math.cos(angle), math.sin(angle)) * radius -
          Offset(child.width / 2, child.height / 2);
      context.paintChild(
        i,
        transform: Matrix4.translationValues(position.dx, position.dy, 0),
      );
    }
  }

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      constraints.loosen();

  @override
  bool shouldRepaint(_CircleFlowDelegate oldDelegate) =>
      turn != oldDelegate.turn;
}

/// Places one child at the bottom end of its box.
class _CornerDelegate extends SingleChildLayoutDelegate {
  const _CornerDelegate(this.direction);

  final TextDirection direction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final dy = size.height - childSize.height - 6;
    final dx = direction == TextDirection.ltr
        ? size.width - childSize.width - 6
        : 6.0;
    return Offset(dx, dy);
  }

  @override
  bool shouldRelayout(_CornerDelegate oldDelegate) =>
      direction != oldDelegate.direction;
}

/// A widget for the app's own render object: a row of dots in the palette's colors.
class DotRow extends LeafRenderObjectWidget {
  const DotRow({super.key, required this.count});

  final int count;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderDotRow(count, _colors(context));
  }

  @override
  void updateRenderObject(BuildContext context, RenderDotRow renderObject) {
    renderObject
      ..count = count
      ..colors = _colors(context);
  }

  List<Color> _colors(BuildContext context) {
    return <Color>[for (var i = 0; i < count; i++) layBoxColor(context, i)];
  }
}

/// Lays itself out as wide as it may be and 24 high, and paints its dots evenly spaced.
class RenderDotRow extends RenderBox {
  RenderDotRow(this._count, List<Color> colors)
    : _colors = List<Color>.of(colors);

  int _count;
  set count(int value) {
    if (value != _count) {
      _count = value;
      markNeedsPaint();
    }
  }

  List<Color> _colors;
  set colors(List<Color> value) {
    _colors = value;
    markNeedsPaint();
  }

  @override
  void performLayout() {
    size = constraints.constrain(
      Size(constraints.hasBoundedWidth ? constraints.maxWidth : 160, 24),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final step = size.width / _count;
    for (var i = 0; i < _count; i++) {
      final paint = Paint()..color = _colors[i % _colors.length];
      context.canvas.drawCircle(
        offset + Offset(step * (i + 0.5), size.height / 2),
        10,
        paint,
      );
    }
  }
}
