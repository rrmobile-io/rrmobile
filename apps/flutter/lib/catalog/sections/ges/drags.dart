import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'common.dart';

// The rows of drags: free and along a line, a drag that snaps, two-finger scale and turn, and
// drag and drop.

/// GES-04: a box dragged freely inside a DragBoundary, and a knob dragged along a line, with
/// the velocity at the end of each drag.
class Ges04 extends StatefulWidget {
  const Ges04({super.key});

  @override
  State<Ges04> createState() => _Ges04State();
}

class _Ges04State extends State<Ges04> {
  static const Size _box = Size(72, 56);
  static const double _knob = 36;

  Offset _free = const Offset(16, 16);
  double _along = 0;
  String _end = 'no drag yet';

  String _velocity(Velocity velocity) {
    final v = velocity.pixelsPerSecond;
    return '(${v.dx.round()}, ${v.dy.round()}) points/s';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Pan, inside a DragBoundary'),
        Pad(
          height: 180,
          child: DragBoundary(
            child: Stack(
              children: <Widget>[
                const SizedBox.expand(),
                Positioned(
                  left: _free.dx,
                  top: _free.dy,
                  child: Builder(
                    builder: (boxContext) => GestureDetector(
                      key: const Key('GES-04-block'),
                      onPanUpdate: (details) {
                        final boundary = DragBoundary.forRectOf(
                          boxContext,
                          useGlobalPosition: false,
                        );
                        final moved = boundary.nearestPositionWithinBoundary(
                          (_free + details.delta) & _box,
                        );
                        setState(() => _free = moved.topLeft);
                      },
                      onPanEnd: (details) => setState(
                        () => _end =
                            'pan ended at ${_velocity(details.velocity)}',
                      ),
                      child: GestureBox(
                        label: 'Drag me',
                        width: _box.width,
                        height: _box.height,
                        color: palette.primary,
                        textColor: palette.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Caption('A horizontal drag, along a line'),
        SizedBox(
          height: 48,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final travel = math.max(0.0, constraints.maxWidth - _knob);
              return Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(height: 4, color: palette.outlineVariant),
                  Positioned(
                    left: _along.clamp(0.0, travel),
                    child: GestureDetector(
                      key: const Key('GES-04-knob'),
                      onHorizontalDragUpdate: (details) => setState(
                        () => _along = (_along + details.delta.dx).clamp(
                          0.0,
                          travel,
                        ),
                      ),
                      onHorizontalDragEnd: (details) => setState(
                        () => _end =
                            'line drag ended at ${_velocity(details.velocity)}',
                      ),
                      child: Container(
                        width: _knob,
                        height: _knob,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Readout(
          'Box at ${point(_free)}, knob at ${_along.round()}',
          key: const Key('GES-04-result'),
        ),
        Readout('Last: $_end', key: const Key('GES-04-velocity')),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('GES-04-reset'),
          label: 'Reset',
          onPressed: () => setState(() {
            _free = const Offset(16, 16);
            _along = 0;
            _end = 'no drag yet';
          }),
        ),
      ],
    );
  }
}

/// GES-05: a knob with three resting places, driven by an AnimationController the drag moves
/// and a fling sends to the next place, and a DraggableScrollableSheet that snaps.
class Ges05 extends StatefulWidget {
  const Ges05({super.key});

  @override
  State<Ges05> createState() => _Ges05State();
}

class _Ges05State extends State<Ges05> with SingleTickerProviderStateMixin {
  static const List<double> _stops = <double>[0, 0.5, 1];
  static const double _knob = 40;

  late final AnimationController _position = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  double _travel = 1;
  int _resting = 0;
  double _sheet = 0.2;

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _settle(double velocity) {
    var target = 0;
    if (velocity.abs() > 400) {
      // A fling goes to the next place in its direction.
      final current = _position.value;
      target = velocity > 0
          ? _stops.indexWhere((stop) => stop > current + 0.01)
          : _stops.lastIndexWhere((stop) => stop < current - 0.01);
      if (target < 0) {
        target = velocity > 0 ? _stops.length - 1 : 0;
      }
    } else {
      var best = double.infinity;
      for (var i = 0; i < _stops.length; i++) {
        final distance = (_stops[i] - _position.value).abs();
        if (distance < best) {
          best = distance;
          target = i;
        }
      }
    }
    _position.animateTo(_stops[target], curve: Curves.easeOut);
    setState(() => _resting = target);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A drag that drives an AnimationController'),
        SizedBox(
          key: const Key('GES-05-track'),
          height: 56,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _travel = math.max(1.0, constraints.maxWidth - _knob);
              return Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(height: 6, color: palette.outlineVariant),
                  for (final stop in _stops)
                    Positioned(
                      left: stop * _travel + _knob / 2 - 4,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.outline,
                        ),
                      ),
                    ),
                  AnimatedBuilder(
                    animation: _position,
                    builder: (context, child) => Positioned(
                      left: _position.value * _travel,
                      child: child!,
                    ),
                    child: GestureDetector(
                      key: const Key('GES-05-knob'),
                      onHorizontalDragStart: (_) => _position.stop(),
                      onHorizontalDragUpdate: (details) => _position.value =
                          (_position.value + details.delta.dx / _travel).clamp(
                            0.0,
                            1.0,
                          ),
                      onHorizontalDragEnd: (details) =>
                          _settle(details.velocity.pixelsPerSecond.dx),
                      child: Container(
                        width: _knob,
                        height: _knob,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Readout(
          'Resting at: ${_resting + 1} of 3',
          key: const Key('GES-05-result'),
        ),
        const Caption('A DraggableScrollableSheet with snap: 20%, 50% and 90%'),
        Pad(
          height: 220,
          child: NotificationListener<DraggableScrollableNotification>(
            onNotification: (notification) {
              setState(() => _sheet = notification.extent);
              return false;
            },
            child: DraggableScrollableSheet(
              key: const Key('GES-05-sheet'),
              initialChildSize: 0.2,
              minChildSize: 0.2,
              maxChildSize: 0.9,
              snap: true,
              snapSizes: const <double>[0.5],
              builder: (context, controller) => DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceContainerHigh,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.medium),
                  ),
                ),
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(12),
                  children: <Widget>[
                    Text(
                      'Drag this sheet up',
                      style: AppType.bodyMedium.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    for (var i = 1; i <= 8; i++)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          'Line $i',
                          style: AppType.bodySmall.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Readout(
          'Sheet: ${(_sheet * 100).round()}%',
          key: const Key('GES-05-sheet-result'),
        ),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('GES-05-reset'),
          label: 'Reset',
          onPressed: () {
            _position.animateTo(0, curve: Curves.easeOut);
            setState(() => _resting = 0);
          },
        ),
      ],
    );
  }
}

/// GES-06: a photo that zooms, turns and moves under two fingers or a trackpad, by the scale
/// callbacks of a GestureDetector, with buttons that do the same; and an InteractiveViewer.
class Ges06 extends StatefulWidget {
  const Ges06({super.key});

  @override
  State<Ges06> createState() => _Ges06State();
}

class _Ges06State extends State<Ges06> {
  final TransformationController _viewer = TransformationController();
  double _scale = 1;
  double _turn = 0;
  Offset _offset = Offset.zero;
  double _startScale = 1;
  double _startTurn = 0;
  double _viewerScale = 1;

  @override
  void initState() {
    super.initState();
    _viewer.addListener(_viewerChanged);
  }

  @override
  void dispose() {
    _viewer.removeListener(_viewerChanged);
    _viewer.dispose();
    super.dispose();
  }

  void _viewerChanged() =>
      setState(() => _viewerScale = _viewer.value.getMaxScaleOnAxis());

  Widget _photo() =>
      Image.asset('assets/catalog/gfx/catalog_bag.png', fit: BoxFit.contain);

  @override
  Widget build(BuildContext context) {
    final degrees = (_turn * 180 / math.pi).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('GestureDetector, scale callbacks'),
        Pad(
          height: 200,
          child: GestureDetector(
            key: const Key('GES-06-card'),
            behavior: HitTestBehavior.opaque,
            onScaleStart: (_) {
              _startScale = _scale;
              _startTurn = _turn;
            },
            onScaleUpdate: (details) => setState(() {
              _scale = (_startScale * details.scale).clamp(0.5, 4.0);
              _turn = _startTurn + details.rotation;
              _offset += details.focalPointDelta;
            }),
            child: Transform.translate(
              offset: _offset,
              child: Transform.rotate(
                angle: _turn,
                child: Transform.scale(
                  scale: _scale,
                  child: Center(child: SizedBox(width: 140, child: _photo())),
                ),
              ),
            ),
          ),
        ),
        Readout(
          'Scale ×${_scale.toStringAsFixed(2)}, turn $degrees°, moved ${point(_offset)}',
          key: const Key('GES-06-result'),
        ),
        const SizedBox(height: 8),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            SetButton(
              key: const Key('GES-06-zoom'),
              label: 'Zoom in',
              onPressed: () =>
                  setState(() => _scale = (_scale * 1.25).clamp(0.5, 4.0)),
            ),
            SetButton(
              key: const Key('GES-06-turn'),
              label: 'Turn 15°',
              onPressed: () => setState(() => _turn += math.pi / 12),
            ),
            SetButton(
              key: const Key('GES-06-reset'),
              label: 'Reset',
              onPressed: () => setState(() {
                _scale = 1;
                _turn = 0;
                _offset = Offset.zero;
                _viewer.value = Matrix4.identity();
              }),
            ),
          ],
        ),
        const Caption('InteractiveViewer'),
        Pad(
          height: 180,
          child: InteractiveViewer(
            key: const Key('GES-06-viewer'),
            transformationController: _viewer,
            minScale: 0.5,
            maxScale: 4,
            child: Center(child: SizedBox(width: 140, child: _photo())),
          ),
        ),
        Readout(
          'Viewer scale ×${_viewerScale.toStringAsFixed(2)}',
          key: const Key('GES-06-viewer-result'),
        ),
      ],
    );
  }
}

/// GES-08: three chips dragged into two boxes. The chip being dragged is drawn in the
/// navigator's Overlay. Gloves starts its drag on a long press.
class Ges08 extends StatefulWidget {
  const Ges08({super.key});

  @override
  State<Ges08> createState() => _Ges08State();
}

class _Ges08State extends State<Ges08> {
  static const List<String> _items = <String>['Socks', 'Scarf', 'Gloves'];
  final Map<String, String> _place = <String, String>{
    for (final item in _items) item: 'shelf',
  };
  int _drops = 0;

  void _drop(String item, String place) => setState(() {
    _place[item] = place;
    _drops += 1;
  });

  Widget _chip(String item) {
    final chip = _Chip(
      label: item,
      key: Key('GES-08-chip-${item.toLowerCase()}'),
    );
    final feedback = _Chip(
      label: item,
      key: const Key('GES-08-feedback'),
      lifted: true,
    );
    final ghost = Opacity(opacity: 0.3, child: _Chip(label: item));
    if (item == 'Gloves') {
      return LongPressDraggable<String>(
        data: item,
        feedback: feedback,
        childWhenDragging: ghost,
        child: chip,
      );
    }
    return Draggable<String>(
      data: item,
      feedback: feedback,
      childWhenDragging: ghost,
      child: chip,
    );
  }

  Widget _area(String place, String label) {
    final palette = Palette.of(context);
    return DragTarget<String>(
      key: Key('GES-08-$place'),
      onAcceptWithDetails: (details) => _drop(details.data, place),
      builder: (context, candidates, _) => Container(
        constraints: const BoxConstraints(minHeight: 72),
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: candidates.isEmpty
              ? palette.surfaceContainerLow
              : palette.accentContainer,
          border: Border.all(
            color: candidates.isEmpty ? palette.outlineVariant : palette.accent,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: AppType.labelMedium.copyWith(
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final item in _items)
                  if (_place[item] == place) _chip(item),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String inPlace(String place) {
      final items = _items.where((item) => _place[item] == place);
      return items.isEmpty ? 'none' : items.join(', ');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _area('shelf', 'Shelf (Gloves needs a long press)'),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(child: _area('bag', 'Bag')),
            const SizedBox(width: 10),
            Expanded(child: _area('basket', 'Basket')),
          ],
        ),
        Readout(
          'Bag: ${inPlace('bag')}; basket: ${inPlace('basket')}; drops: $_drops',
          key: const Key('GES-08-result'),
        ),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('GES-08-reset'),
          label: 'Reset',
          onPressed: () => setState(() {
            _place.updateAll((_, _) => 'shelf');
            _drops = 0;
          }),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, this.lifted = false});

  final String label;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    // The feedback is drawn in the Overlay, which has no text style of the page.
    return DefaultTextStyle(
      style: AppType.labelLarge.copyWith(color: palette.onPrimary),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: palette.primary,
          borderRadius: BorderRadius.circular(20),
          boxShadow: lifted
              ? <BoxShadow>[
                  BoxShadow(
                    color: palette.scrim.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(label),
      ),
    );
  }
}
