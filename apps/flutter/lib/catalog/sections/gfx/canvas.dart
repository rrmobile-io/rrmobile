import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../row.dart';
import 'tiles.dart';

/// GFX-07: drawing with a canvas instead of with widgets.
class Gfx07 extends StatelessWidget {
  const Gfx07({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final direction = Directionality.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('Shapes, filled and outlined, with each cap and join'),
        SizedBox(
          key: const Key('GFX-07-shapes'),
          height: 150,
          width: double.infinity,
          child: CustomPaint(painter: _ShapesPainter(palette)),
        ),
        const Caption('A gradient, a picture, a text and a shadow'),
        SizedBox(
          key: const Key('GFX-07-fills'),
          height: 110,
          width: double.infinity,
          child: CustomPaint(painter: _FillsPainter(palette, direction)),
        ),
        const Caption(
          'save, translate, rotate, scale, clipRect, clipPath and saveLayer',
        ),
        SizedBox(
          key: const Key('GFX-07-transforms'),
          height: 110,
          width: double.infinity,
          child: CustomPaint(painter: _TransformsPainter(palette)),
        ),
        const Caption(
          'A painter behind its child, and a foregroundPainter over it',
        ),
        SampleRow(
          children: <Widget>[
            CustomPaint(
              key: const Key('GFX-07-behind'),
              painter: _RingPainter(palette.accent),
              child: SizedBox(
                width: 120,
                height: 64,
                child: Center(
                  child: Text(
                    'Behind',
                    style: AppType.labelLarge.copyWith(
                      color: palette.onSurface,
                    ),
                  ),
                ),
              ),
            ),
            CustomPaint(
              key: const Key('GFX-07-over'),
              foregroundPainter: _RingPainter(palette.accent),
              child: const GfxCard(label: 'Over', width: 120),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShapesPainter extends CustomPainter {
  _ShapesPainter(this.palette);

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = palette.accent;
    final stroke = Paint()
      ..color = palette.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRect(const Rect.fromLTWH(8, 8, 44, 32), fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 8, 44, 32),
        const Radius.circular(10),
      ),
      stroke,
    );
    canvas.drawCircle(const Offset(134, 24), 16, fill);
    canvas.drawOval(const Rect.fromLTWH(160, 10, 52, 28), stroke);
    canvas.drawArc(
      const Rect.fromLTWH(222, 8, 36, 36),
      0,
      math.pi * 1.4,
      true,
      fill,
    );
    canvas.drawArc(
      const Rect.fromLTWH(268, 8, 36, 36),
      math.pi / 4,
      math.pi * 1.2,
      false,
      stroke,
    );

    // Lines with each cap.
    var y = 64.0;
    for (final cap in StrokeCap.values) {
      canvas.drawLine(
        Offset(16, y),
        Offset(92, y),
        Paint()
          ..color = palette.onSurface
          ..strokeWidth = 10
          ..strokeCap = cap,
      );
      y += 20;
    }

    // An open path with each join.
    var x = 116.0;
    for (final join in StrokeJoin.values) {
      final path = Path()
        ..moveTo(x, 120)
        ..lineTo(x + 20, 64)
        ..lineTo(x + 40, 120);
      canvas.drawPath(
        path,
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeJoin = join,
      );
      x += 56;
    }

    // Points.
    canvas.drawPoints(
      ui.PointMode.points,
      <Offset>[for (var i = 0; i < 6; i++) Offset(16 + i * 14.0, 138)],
      Paint()
        ..color = palette.onSurfaceVariant
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ShapesPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

class _FillsPainter extends CustomPainter {
  _FillsPainter(this.palette, this.direction);

  final Palette palette;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    const gradientRect = Rect.fromLTWH(8, 8, 80, 80);
    canvas.drawRRect(
      RRect.fromRectAndRadius(gradientRect, const Radius.circular(12)),
      Paint()
        ..shader = ui.Gradient.linear(
          gradientRect.topLeft,
          gradientRect.bottomRight,
          <Color>[palette.accent, palette.primary],
        ),
    );

    // A picture recorded once and drawn twice.
    final recorder = ui.PictureRecorder();
    final pictureCanvas = Canvas(recorder);
    pictureCanvas.drawCircle(
      const Offset(14, 14),
      12,
      Paint()..color = palette.accent,
    );
    pictureCanvas.drawRect(
      const Rect.fromLTWH(10, 10, 20, 20),
      Paint()..color = palette.onSurface.withValues(alpha: 0.6),
    );
    final picture = recorder.endRecording();
    canvas.save();
    canvas.translate(100, 12);
    canvas.drawPicture(picture);
    canvas.translate(0, 40);
    canvas.drawPicture(picture);
    canvas.restore();
    picture.dispose();

    final text = TextPainter(
      text: TextSpan(
        text: 'Text on a canvas',
        style: AppType.titleMedium.copyWith(color: palette.onSurface),
      ),
      textDirection: direction,
    )..layout(maxWidth: 140);
    text.paint(canvas, const Offset(146, 12));
    text.dispose();

    final shadowPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(156, 50, 90, 40),
          const Radius.circular(8),
        ),
      );
    canvas.drawShadow(shadowPath, const Color(0xFF000000), 6, false);
    canvas.drawPath(
      shadowPath,
      Paint()..color = palette.surfaceContainerLowest,
    );
  }

  @override
  bool shouldRepaint(_FillsPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.direction != direction;
}

class _TransformsPainter extends CustomPainter {
  _TransformsPainter(this.palette);

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final square = Paint()..color = palette.accent;
    final outline = Paint()
      ..color = palette.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Turned about its center.
    canvas.save();
    canvas.translate(40, 50);
    canvas.rotate(math.pi / 6);
    canvas.drawRect(const Rect.fromLTWH(-20, -20, 40, 40), square);
    canvas.restore();

    // Scaled from its corner.
    canvas.save();
    canvas.translate(80, 20);
    canvas.scale(1.6, 0.8);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 30, 40), outline);
    canvas.restore();

    // Cut by a rectangle.
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(150, 20, 30, 60));
    canvas.drawCircle(const Offset(165, 50), 30, square);
    canvas.restore();

    // Cut by a path.
    canvas.save();
    canvas.clipPath(
      Path()
        ..moveTo(200, 80)
        ..lineTo(225, 20)
        ..lineTo(250, 80)
        ..close(),
    );
    canvas.drawRect(
      const Rect.fromLTWH(195, 15, 60, 70),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(195, 15),
          const Offset(255, 85),
          <Color>[palette.primary, palette.accent],
        ),
    );
    canvas.restore();

    // Two circles drawn on a layer of their own, then blended in at half opacity.
    canvas.saveLayer(
      const Rect.fromLTWH(256, 10, 64, 80),
      Paint()..color = const Color(0x80000000),
    );
    canvas.drawCircle(const Offset(276, 40), 18, square);
    canvas.drawCircle(
      const Offset(296, 60),
      18,
      Paint()..color = palette.primary,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TransformsPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

/// A dashed-looking ring around the whole area, used behind and over a child.
class _RingPainter extends CustomPainter {
  _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(12)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawLine(
      rect.topLeft + const Offset(8, 8),
      rect.bottomRight - const Offset(8, 8),
      Paint()
        ..color = color.withValues(alpha: 0.5)
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.color != color;
}

/// GFX-51: a clock hand a painter redraws on every frame, with no rebuild. The painter listens
/// to a value a ticker changes, through `CustomPainter(repaint:)`.
class Gfx51 extends StatefulWidget {
  const Gfx51({super.key});

  @override
  State<Gfx51> createState() => _Gfx51State();
}

class _Gfx51State extends State<Gfx51> with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _offset = Duration.zero;
  Duration _last = Duration.zero;
  bool _running = false;

  void _tick(Duration elapsed) {
    _last = elapsed;
    _seconds.value = (_offset + elapsed).inMicroseconds / 1e6;
  }

  void _setRunning(bool value) {
    setState(() => _running = value);
    if (value) {
      _ticker.start();
    } else {
      // Keep the hand where it stopped.
      _offset += _last;
      _last = Duration.zero;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-51-clock'),
              label: 'Ticker and repaint',
              width: 110,
              height: 110,
              child: CustomPaint(painter: _ClockPainter(_seconds, palette)),
            ),
            GfxTile(
              tileKey: const Key('GFX-51-repeating'),
              label: 'RepeatingAnimationBuilder',
              width: 110,
              height: 110,
              child: RepeatingAnimationBuilder<double>(
                animatable: Tween<double>(begin: 0, end: 1),
                duration: const Duration(seconds: 2),
                paused: !_running,
                builder: (context, turn, child) =>
                    Transform.rotate(angle: turn * math.pi * 2, child: child),
                child: Center(
                  child: Container(
                    width: 6,
                    height: 70,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        RowSwitch(
          key: const Key('GFX-51-run'),
          label: 'Run the clock',
          value: _running,
          onChanged: _setRunning,
        ),
      ],
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter(this.seconds, this.palette) : super(repaint: seconds);

  final ValueNotifier<double> seconds;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 8;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final direction = Offset(math.sin(angle), -math.cos(angle));
      canvas.drawLine(
        center + direction * (radius - 6),
        center + direction * radius,
        Paint()
          ..color = palette.onSurfaceVariant
          ..strokeWidth = 2,
      );
    }
    final angle = seconds.value / 60 * math.pi * 2 * 10;
    final hand = Offset(math.sin(angle), -math.cos(angle)) * (radius - 10);
    canvas.drawLine(
      center,
      center + hand,
      Paint()
        ..color = palette.accent
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 4, Paint()..color = palette.onSurface);
  }

  @override
  bool shouldRepaint(_ClockPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.seconds != seconds;
}

/// GFX-52: shaders. A fragment shader fills a box, and another filters a card through
/// `ImageFilter.shader`. Both are still until the row's switch is on. A recorder cannot read
/// what a shader draws: it meets a painted box with no structure inside.
class Gfx52 extends StatefulWidget {
  const Gfx52({super.key});

  @override
  State<Gfx52> createState() => _Gfx52State();
}

class _Gfx52State extends State<Gfx52> with SingleTickerProviderStateMixin {
  ui.FragmentShader? _waves;
  ui.FragmentShader? _gray;
  String? _failure;
  bool _running = false;
  double _seconds = 0;
  Duration _last = Duration.zero;
  late final Ticker _ticker = createTicker(_tick);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final waves = await ui.FragmentProgram.fromAsset(
        'shaders/catalog_waves.frag',
      );
      final gray = await ui.FragmentProgram.fromAsset(
        'shaders/catalog_gray.frag',
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _waves = waves.fragmentShader();
        _gray = gray.fragmentShader();
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() => _failure = '$error');
      }
    }
  }

  void _tick(Duration elapsed) {
    setState(() {
      _seconds += (elapsed - _last).inMicroseconds / 1e6;
      _last = elapsed;
    });
  }

  void _setRunning(bool value) {
    setState(() => _running = value);
    if (value) {
      _last = Duration.zero;
      _ticker.start();
    } else {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _waves?.dispose();
    _gray?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final waves = _waves;
    final gray = _gray;
    if (_failure != null) {
      return PlatformNote(
        key: const Key('GFX-52-note'),
        'The shaders did not load here: $_failure',
      );
    }
    final filterSupported = ui.ImageFilter.isShaderFilterSupported;
    // The amount of gray swings between 0 and 1 while the switch is on, and rests at 1.
    final amount = _running ? 0.5 + 0.5 * math.cos(_seconds * 2) : 1.0;
    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[palette.accent, palette.primaryContainer],
        ),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          'A card under a filter',
          style: AppType.labelLarge.copyWith(color: palette.onAccent),
        ),
      ),
    );
    if (gray != null && filterSupported) {
      gray.setFloat(2, amount);
      card = ImageFiltered(
        key: const Key('GFX-52-filter'),
        imageFilter: ui.ImageFilter.shader(gray),
        child: card,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('A FragmentShader that fills a box'),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: SizedBox(
            key: const Key('GFX-52-fill'),
            height: 72,
            width: double.infinity,
            child: waves == null
                ? ColoredBox(color: palette.surfaceContainer)
                : CustomPaint(
                    painter: _WavesPainter(
                      shader: waves,
                      seconds: _seconds,
                      first: palette.accent,
                      second: palette.primary,
                    ),
                  ),
          ),
        ),
        const Caption('ImageFilter.shader over a card'),
        card,
        if (!filterSupported)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: PlatformNote(
              'This renderer cannot filter with a shader, so the card is shown '
              'as it is. Impeller can; the web cannot.',
            ),
          ),
        const SizedBox(height: 12),
        RowSwitch(
          label: 'Run the shaders',
          value: _running,
          onChanged: _setRunning,
        ),
        Readout(
          key: const Key('GFX-52-result'),
          'Shaders: ${waves == null ? 'loading' : 'loaded'}; '
          'ImageFilter.shader: ${filterSupported ? 'supported' : 'not supported'}',
        ),
      ],
    );
  }
}

class _WavesPainter extends CustomPainter {
  _WavesPainter({
    required this.shader,
    required this.seconds,
    required this.first,
    required this.second,
  });

  final ui.FragmentShader shader;
  final double seconds;
  final Color first;
  final Color second;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, seconds)
      ..setFloat(3, first.r)
      ..setFloat(4, first.g)
      ..setFloat(5, first.b)
      ..setFloat(6, first.a)
      ..setFloat(7, second.r)
      ..setFloat(8, second.g)
      ..setFloat(9, second.b)
      ..setFloat(10, second.a);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_WavesPainter oldDelegate) {
    return oldDelegate.seconds != seconds ||
        oldDelegate.first != first ||
        oldDelegate.second != second;
  }
}
