import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../data/demo_images.dart';
import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'parts.dart';

// LAY-F01 to LAY-F03: widgets that draw nothing, children drawn outside their parent, and
// clips.

/// LAY-F01: one text under twenty widgets that draw nothing. Some have no render object at
/// all; some have one that paints nothing of its own.
class LayF01 extends StatefulWidget {
  const LayF01({super.key});

  @override
  State<LayF01> createState() => _LayF01State();
}

class _LayF01State extends State<LayF01> {
  final ValueNotifier<int> _value = ValueNotifier<int>(1);
  final ChangeNotifier _listenable = ChangeNotifier();
  final FocusNode _focus = FocusNode(debugLabel: 'LAY-F01');
  late final Future<int> _future = Future<int>.value(1);
  final Stream<int> _stream = const Stream<int>.empty();

  @override
  void dispose() {
    _value.dispose();
    _listenable.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final text = Text(
      'One text under twenty widgets',
      key: const Key('LAY-F01-text'),
      style: AppType.bodyLarge.copyWith(color: palette.onSurface),
    );
    // From the outside in. Each wraps the next and adds nothing that is drawn.
    final Widget tree = Builder(
      builder: (context) => StatefulBuilder(
        builder: (context, _) => KeyedSubtree(
          key: const Key('LAY-F01-keyed'),
          child: _Inherited(
            child: RepaintBoundary(
              child: Semantics(
                container: true,
                label: 'A sample text',
                child: Focus(
                  focusNode: _focus,
                  child: Listener(
                    onPointerDown: (_) {},
                    child: MouseRegion(
                      child: FutureBuilder<int>(
                        future: _future,
                        builder: (context, _) => StreamBuilder<int>(
                          stream: _stream,
                          builder: (context, _) => ValueListenableBuilder<int>(
                            valueListenable: _value,
                            builder: (context, _, _) => ListenableBuilder(
                              listenable: _listenable,
                              builder: (context, _) => MetaData(
                                metaData: 'LAY-F01',
                                child: MergeSemantics(
                                  child: NotificationListener<Notification>(
                                    onNotification: (_) => false,
                                    child: Actions(
                                      actions: const <Type, Action<Intent>>{},
                                      child: DefaultTextStyle.merge(
                                        child: TickerMode(
                                          enabled: true,
                                          child: IgnorePointer(
                                            ignoring: false,
                                            child: text,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayArea(
          key: const Key('LAY-F01-tree'),
          width: double.infinity,
          child: Padding(padding: const EdgeInsets.all(12), child: tree),
        ),
        const Readout(
          'Builder, StatefulBuilder, KeyedSubtree, an InheritedWidget, RepaintBoundary, '
          'Semantics, Focus, Listener, MouseRegion, FutureBuilder, StreamBuilder, '
          'ValueListenableBuilder, ListenableBuilder, MetaData, MergeSemantics, '
          'NotificationListener, Actions, DefaultTextStyle, TickerMode, IgnorePointer',
        ),
      ],
    );
  }
}

/// An InheritedWidget of the app's own, which passes nothing down but is in the tree.
class _Inherited extends InheritedWidget {
  const _Inherited({required super.child});

  @override
  bool updateShouldNotify(_Inherited oldWidget) => false;
}

/// LAY-F02: a child drawn outside its parent's box, with and without a clip, and a Row too
/// wide for its box behind a switch.
class LayF02 extends StatefulWidget {
  const LayF02({super.key});

  @override
  State<LayF02> createState() => _LayF02State();
}

class _LayF02State extends State<LayF02> {
  bool _overflow = false;

  Widget _stack(Clip clip) {
    return LayArea(
      width: 120,
      height: 60,
      child: Stack(
        clipBehavior: clip,
        children: const <Widget>[
          PositionedDirectional(
            start: 70,
            top: -14,
            child: NumberBox('out', index: 0, width: 64, height: 36),
          ),
          PositionedDirectional(
            start: 8,
            top: 14,
            child: NumberBox('in', index: 1, width: 40, height: 32),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Stack with Clip.none, and with Clip.hardEdge'),
        const SizedBox(height: 14),
        Row(
          key: const Key('LAY-F02-stack'),
          children: <Widget>[
            _stack(Clip.none),
            const SizedBox(width: 40),
            _stack(Clip.hardEdge),
          ],
        ),
        const Caption('OverflowBox: an 80-point child in a 40-point box'),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 20),
          child: LayArea(
            key: Key('LAY-F02-overflowbox'),
            width: 40,
            height: 40,
            child: OverflowBox(
              maxWidth: 80,
              maxHeight: 80,
              child: Opacity(
                opacity: 0.7,
                child: NumberBox('80', index: 2, width: 80, height: 80),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Caption('Transform.scale 1.6: painted bigger than its box'),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 30),
          child: LayArea(
            key: const Key('LAY-F02-transform'),
            width: 60,
            height: 40,
            child: Transform.scale(
              scale: 1.6,
              child: const NumberBox('1.6', index: 3, width: 60, height: 40),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Caption('A Row too wide for its 200-point box'),
        RowSwitch(
          key: const Key('LAY-F02-switch'),
          label: 'Show the row that overflows',
          value: _overflow,
          onChanged: (value) => setState(() => _overflow = value),
        ),
        if (_overflow)
          const LayArea(
            key: Key('LAY-F02-row'),
            width: 200,
            child: Row(
              children: <Widget>[
                NumberBox('1', index: 0, width: 90),
                NumberBox('2', index: 1, width: 90),
                NumberBox('3', index: 2, width: 90),
              ],
            ),
          ),
        Readout(
          _overflow
              ? 'A debug build paints yellow and black stripes at the edge and logs an '
                    'overflow. A release build only cuts the row.'
              : 'Off: the row is not built.',
        ),
      ],
    );
  }
}

/// LAY-F03: a photo and a row of boxes under each clip, each Clip behavior, a clip inside a
/// clip, and a clip that animates when its button is pressed.
class LayF03 extends StatefulWidget {
  const LayF03({super.key});

  @override
  State<LayF03> createState() => _LayF03State();
}

class _LayF03State extends State<LayF03> with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  )..addStatusListener((_) => setState(() {}));

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  Widget _photo() {
    final url = demoImage('catalog-photo-01')!;
    return Image.network(
      url,
      width: 72,
      height: 72,
      fit: BoxFit.cover,
      errorBuilder: (context, _, _) =>
          const NumberBox('photo', index: 4, width: 72, height: 72),
    );
  }

  Widget _boxes() {
    return const SizedBox(
      width: 72,
      height: 72,
      child: Wrap(
        children: <Widget>[
          NumberBox('1', index: 0, width: 36, height: 36),
          NumberBox('2', index: 1, width: 36, height: 36),
          NumberBox('3', index: 2, width: 36, height: 36),
          NumberBox('4', index: 3, width: 36, height: 36),
        ],
      ),
    );
  }

  Widget _clips(String id, Widget Function() child) {
    final clips = <String, Widget Function(Widget)>{
      'ClipRect, half': (w) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 0.5,
          child: w,
        ),
      ),
      'ClipRRect': (w) =>
          ClipRRect(borderRadius: BorderRadius.circular(16), child: w),
      'ClipOval': (w) => ClipOval(child: w),
      'ClipRSuperellipse': (w) =>
          ClipRSuperellipse(borderRadius: BorderRadius.circular(24), child: w),
      'ClipPath, star': (w) =>
          ClipPath(clipper: const _StarClipper(), child: w),
      'ClipPath.shape': (w) =>
          ClipPath.shape(shape: const StadiumBorder(), child: w),
    };
    return Wrap(
      key: Key('LAY-F03-$id'),
      spacing: 12,
      runSpacing: 8,
      children: <Widget>[
        for (final entry in clips.entries)
          SizedBox(
            width: 90,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(entry.key, style: AppType.labelSmall),
                const SizedBox(height: 4),
                entry.value(child()),
              ],
            ),
          ),
      ],
    );
  }

  String get _state => switch (_reveal.status) {
    AnimationStatus.forward => 'opening',
    AnimationStatus.reverse => 'closing',
    AnimationStatus.completed => 'open',
    AnimationStatus.dismissed => 'closed',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A photo under each clip'),
        _clips('photo', _photo),
        const Caption('A row of boxes under each clip'),
        _clips('boxes', _boxes),
        const Caption(
          'Clip behaviors on a ClipRRect: none, hardEdge, antiAlias, antiAliasWithSaveLayer',
        ),
        Wrap(
          key: const Key('LAY-F03-behaviors'),
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            for (final clip in Clip.values)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: clip,
                    child: _boxes(),
                  ),
                  const SizedBox(height: 2),
                  Text(clip.name, style: AppType.labelSmall),
                ],
              ),
          ],
        ),
        const Caption('A clip inside a clip: ClipOval inside ClipRRect'),
        ClipRRect(
          key: const Key('LAY-F03-nested'),
          borderRadius: BorderRadius.circular(12),
          child: ColoredBox(
            color: layBoxColor(context, 5),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: ClipOval(child: _photo()),
            ),
          ),
        ),
        const Caption('A circle clip that animates'),
        ClipPath(
          key: const Key('LAY-F03-animated'),
          clipper: _CircleRevealClipper(_reveal),
          child: _photo(),
        ),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('LAY-F03-animate'),
          label: _reveal.value > 0.5 ? 'Close the circle' : 'Open the circle',
          onPressed: () {
            if (_reveal.value > 0.5) {
              _reveal.reverse();
            } else {
              _reveal.forward();
            }
          },
        ),
        Readout('Clip: $_state'),
      ],
    );
  }
}

/// A five-pointed star, the size of the child.
class _StarClipper extends CustomClipper<Path> {
  const _StarClipper();

  @override
  Path getClip(Size size) {
    final center = size.center(Offset.zero);
    final outer = math.min(size.width, size.height) / 2;
    final inner = outer * 0.45;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldReclip(_StarClipper oldClipper) => false;
}

/// A circle whose radius follows an animation. The clip changes with no rebuild: the
/// animation asks the render object to clip again.
class _CircleRevealClipper extends CustomClipper<Path> {
  _CircleRevealClipper(this.reveal) : super(reclip: reveal);

  final Animation<double> reveal;

  @override
  Path getClip(Size size) {
    final radius = size.longestSide * 0.75 * reveal.value;
    return Path()..addOval(
      Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
    );
  }

  @override
  bool shouldReclip(_CircleRevealClipper oldClipper) =>
      reveal != oldClipper.reveal;
}
