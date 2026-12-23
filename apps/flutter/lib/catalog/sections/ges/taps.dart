import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'common.dart';

// The rows of taps and raw pointers: taps, long presses and double taps, the pointer events
// themselves with a recognizer of the app's own, and several fingers at once.

/// GES-01: a GestureDetector, an InkWell or a CupertinoButton, and a Listener, each with a
/// count, and the position of the last tap.
class Ges01 extends StatefulWidget {
  const Ges01({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Ges01> createState() => _Ges01State();
}

class _Ges01State extends State<Ges01> {
  int _taps = 0;
  String _last = 'none';

  void _tap(String which, [Offset? position]) {
    setState(() {
      _taps += 1;
      _last = position == null ? which : '$which at ${point(position)}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            GestureDetector(
              key: const Key('GES-01-detector'),
              onTapUp: (details) =>
                  _tap('GestureDetector', details.localPosition),
              child: const GestureBox(label: 'GestureDetector', width: 100),
            ),
            switch (widget.set) {
              CatalogSet.material => SizedBox(
                width: 100,
                height: 80,
                child: m.Material(
                  color: palette.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                  clipBehavior: Clip.antiAlias,
                  child: m.InkWell(
                    key: const Key('GES-01-ripple'),
                    onTapUp: (details) =>
                        _tap('InkWell', details.localPosition),
                    onTap: () {},
                    child: const Center(child: Text('InkWell')),
                  ),
                ),
              ),
              CatalogSet.cupertino => c.CupertinoButton.tinted(
                key: const Key('GES-01-button'),
                onPressed: () => _tap('CupertinoButton'),
                child: const Text('CupertinoButton'),
              ),
            },
            Listener(
              key: const Key('GES-01-listener'),
              onPointerUp: (event) => _tap('Listener', event.localPosition),
              child: const GestureBox(label: 'Listener', width: 100),
            ),
          ],
        ),
        Readout('Taps: $_taps, last: $_last', key: const Key('GES-01-result')),
      ],
    );
  }
}

/// GES-02: one box that tells a tap, a double tap, a long press, a right click and a middle
/// click apart.
class Ges02 extends StatefulWidget {
  const Ges02({super.key});

  @override
  State<Ges02> createState() => _Ges02State();
}

class _Ges02State extends State<Ges02> {
  final Map<String, int> _counts = <String, int>{
    'tap': 0,
    'double tap': 0,
    'long press': 0,
    'right click': 0,
    'middle click': 0,
  };
  String _last = 'none';

  void _got(String gesture) => setState(() {
    _counts[gesture] = _counts[gesture]! + 1;
    _last = gesture;
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          key: const Key('GES-02-target'),
          onTap: () => _got('tap'),
          onDoubleTap: () => _got('double tap'),
          onLongPress: () => _got('long press'),
          onSecondaryTap: () => _got('right click'),
          onTertiaryTapUp: (_) => _got('middle click'),
          child: const GestureBox(
            label: 'Tap, double tap, long press, right or middle click',
          ),
        ),
        Readout('Last: $_last', key: const Key('GES-02-result')),
        Readout(
          _counts.entries
              .map((entry) => '${entry.key} ${entry.value}')
              .join(', '),
          key: const Key('GES-02-counts'),
        ),
        const SizedBox(height: 8),
        const PlatformNote(
          'A right click and a middle click need a mouse: macOS, Windows, Linux, the web, or a mouse on a tablet.',
        ),
      ],
    );
  }
}

/// GES-03: a pad that draws the finger's path with CustomPaint and counts every pointer
/// event a Listener gets. A recognizer of the app's own, on a RawGestureDetector, tells a
/// swipe to the right on the same pad.
class Ges03 extends StatefulWidget {
  const Ges03({super.key});

  @override
  State<Ges03> createState() => _Ges03State();
}

class _Ges03State extends State<Ges03> {
  final List<List<Offset>> _lines = <List<Offset>>[];
  final Map<String, int> _events = <String, int>{
    'down': 0,
    'move': 0,
    'up': 0,
    'cancel': 0,
    'hover': 0,
    'scroll': 0,
  };
  int _swipes = 0;

  void _count(String event) => _events[event] = _events[event]! + 1;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Pad(
          key: const Key('GES-03-pad'),
          child: RawGestureDetector(
            gestures: <Type, GestureRecognizerFactory>{
              // Holds vertical drags, so drawing on the pad does not scroll the page.
              VerticalDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    VerticalDragGestureRecognizer
                  >(
                    VerticalDragGestureRecognizer.new,
                    (recognizer) => recognizer.onUpdate = (_) {},
                  ),
              _SwipeRightRecognizer:
                  GestureRecognizerFactoryWithHandlers<_SwipeRightRecognizer>(
                    _SwipeRightRecognizer.new,
                    (recognizer) =>
                        recognizer.onSwipe = () => setState(() => _swipes += 1),
                  ),
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) => setState(() {
                _count('down');
                _lines.add(<Offset>[event.localPosition]);
              }),
              onPointerMove: (event) => setState(() {
                _count('move');
                if (_lines.isNotEmpty) {
                  _lines.last.add(event.localPosition);
                }
              }),
              onPointerUp: (_) => setState(() => _count('up')),
              onPointerCancel: (_) => setState(() => _count('cancel')),
              onPointerHover: (_) => setState(() => _count('hover')),
              onPointerSignal: (event) {
                if (event is PointerScrollEvent) {
                  setState(() => _count('scroll'));
                }
              },
              child: CustomPaint(
                key: const Key('GES-03-draw'),
                painter: _LinesPainter(
                  lines: _lines,
                  color: palette.primary,
                  revision: _events['move']! + _events['down']!,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        Readout(
          _events.entries
              .map((entry) => '${entry.key} ${entry.value}')
              .join(', '),
          key: const Key('GES-03-result'),
        ),
        Readout(
          'Swipes to the right, by the app\'s own recognizer: $_swipes',
          key: const Key('GES-03-swipes'),
        ),
        const SizedBox(height: 8),
        SetButton(
          key: const Key('GES-03-clear'),
          label: 'Clear',
          onPressed: () => setState(() {
            _lines.clear();
            _events.updateAll((_, _) => 0);
            _swipes = 0;
          }),
        ),
      ],
    );
  }
}

/// Paints the lines of GES-03's pad.
class _LinesPainter extends CustomPainter {
  _LinesPainter({
    required this.lines,
    required this.color,
    required this.revision,
  });

  final List<List<Offset>> lines;
  final Color color;

  /// Changes whenever a point is added, so the painter repaints.
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final line in lines) {
      if (line.length == 1) {
        canvas.drawCircle(line.first, 2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      canvas.drawPath(Path()..addPolygon(line, false), paint);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter oldDelegate) =>
      oldDelegate.revision != revision ||
      oldDelegate.color != color ||
      oldDelegate.lines.length != lines.length;
}

/// A recognizer of the app's own: it wins when one pointer moves 60 points to the right, and
/// gives up when the pointer lifts first.
class _SwipeRightRecognizer extends OneSequenceGestureRecognizer {
  _SwipeRightRecognizer();

  VoidCallback? onSwipe;
  Offset? _start;
  bool _won = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _start = event.position;
    _won = false;
  }

  @override
  void handleEvent(PointerEvent event) {
    final start = _start;
    if (event is PointerMoveEvent && start != null && !_won) {
      if (event.position.dx - start.dx > 60) {
        _won = true;
        resolve(GestureDisposition.accepted);
        onSwipe?.call();
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (!_won) {
        resolve(GestureDisposition.rejected);
      }
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _start = null;
  }

  @override
  String get debugDescription => 'swipe right';
}

/// GES-07: a pad that shows a circle under each finger, with a count, and a count of taps by
/// any finger, from a MultiTapGestureRecognizer.
class Ges07 extends StatefulWidget {
  const Ges07({super.key});

  @override
  State<Ges07> createState() => _Ges07State();
}

class _Ges07State extends State<Ges07> {
  final Map<int, Offset> _pointers = <int, Offset>{};
  int _most = 0;
  int _taps = 0;

  void _move(PointerEvent event) => setState(() {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length > _most) {
      _most = _pointers.length;
    }
  });

  void _lift(PointerEvent event) =>
      setState(() => _pointers.remove(event.pointer));

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Pad(
          key: const Key('GES-07-pad'),
          child: RawGestureDetector(
            gestures: <Type, GestureRecognizerFactory>{
              // Holds vertical drags, so drawing on the pad does not scroll the page.
              VerticalDragGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    VerticalDragGestureRecognizer
                  >(
                    VerticalDragGestureRecognizer.new,
                    (recognizer) => recognizer.onUpdate = (_) {},
                  ),
              MultiTapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    MultiTapGestureRecognizer
                  >(
                    MultiTapGestureRecognizer.new,
                    (recognizer) =>
                        recognizer.onTap = (_) => setState(() => _taps += 1),
                  ),
            },
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _move,
              onPointerMove: _move,
              onPointerUp: _lift,
              onPointerCancel: _lift,
              child: Stack(
                children: <Widget>[
                  const SizedBox.expand(),
                  for (final entry in _pointers.entries)
                    Positioned(
                      key: Key('GES-07-finger-${entry.key}'),
                      left: entry.value.dx - 28,
                      top: entry.value.dy - 28,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.accent.withValues(alpha: 0.35),
                          border: Border.all(color: palette.accent, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Readout(
          'Fingers down: ${_pointers.length}, most at once: $_most, taps: $_taps',
          key: const Key('GES-07-result'),
        ),
        const SizedBox(height: 8),
        const PlatformNote(
          'A mouse is one pointer. Several fingers need a touch screen: Android, iOS, or a touch screen on the web, Windows or Linux.',
        ),
      ],
    );
  }
}
