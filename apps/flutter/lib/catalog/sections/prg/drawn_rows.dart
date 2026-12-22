import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../../theme/type.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// Rows PRG-51, PRG-53 and PRG-F01 of the Progress and loading section: a gauge the app draws,
// indicators in the app's own style, and a loading shimmer.

/// PRG-51: a half circle with a value and a label, drawn by the app with CustomPaint.
class Prg51 extends StatefulWidget {
  const Prg51({super.key});

  @override
  State<Prg51> createState() => _Prg51State();
}

class _Prg51State extends State<Prg51> {
  double _value = 0.62;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final percent = (_value * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Center(
          child: SizedBox(
            width: 200,
            height: 112,
            child: CustomPaint(
              key: const Key('PRG-51-ring'),
              painter: _GaugePainter(
                value: _value,
                track: palette.surfaceContainerHighest,
                fill: palette.accent,
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '$percent%',
                      key: const Key('PRG-51-value'),
                      style: AppType.titleLarge.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                    Text(
                      'Storage used',
                      style: AppType.bodySmall.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SetSlider(
          key: const Key('PRG-51-slider'),
          value: _value,
          onChanged: (value) => setState(() => _value = value),
        ),
        Readout('Value: $percent percent', key: const Key('PRG-51-readout')),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.value, required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final radius = math.min(size.width / 2, size.height) - stroke / 2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height - stroke / 2),
      radius: radius,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * value,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) =>
      value != oldDelegate.value ||
      track != oldDelegate.track ||
      fill != oldDelegate.fill;
}

/// PRG-53: indicators in the app's own style. Material sets them with ProgressIndicatorTheme;
/// Cupertino has no such theme, so the app builds its bar with FractionallySizedBox.
class Prg53 extends StatefulWidget {
  const Prg53({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Prg53> createState() => _Prg53State();
}

class _Prg53State extends State<Prg53> {
  int _steps = 3;
  static const int _total = 5;

  double get _value => _steps / _total;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ...switch (widget.set) {
          CatalogSet.material => _material(palette),
          CatalogSet.cupertino => _cupertino(palette),
        },
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            SetButton(
              key: const Key('PRG-53-less'),
              label: 'Less',
              onPressed: _steps > 0 ? () => setState(() => _steps--) : null,
            ),
            const SizedBox(width: 8),
            SetButton(
              key: const Key('PRG-53-more'),
              label: 'More',
              onPressed: _steps < _total
                  ? () => setState(() => _steps++)
                  : null,
            ),
          ],
        ),
        Readout('Step $_steps of $_total', key: const Key('PRG-53-steps')),
      ],
    );
  }

  List<Widget> _material(Palette palette) {
    return <Widget>[
      const Caption(
        'ProgressIndicatorTheme: a thick rounded bar with a gap, and a thin ring',
      ),
      m.ProgressIndicatorTheme(
        data: m.ProgressIndicatorThemeData(
          color: palette.accent,
          linearTrackColor: palette.accentContainer,
          circularTrackColor: palette.accentContainer,
          linearMinHeight: 14,
          borderRadius: BorderRadius.circular(7),
          trackGap: 6,
          stopIndicatorColor: palette.accent,
          strokeWidth: 2,
          strokeCap: StrokeCap.round,
          strokeAlign: m.CircularProgressIndicator.strokeAlignInside,
          // ignore: deprecated_member_use
          year2023: false,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            m.LinearProgressIndicator(
              key: const Key('PRG-53-bar'),
              value: _value,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 48,
              height: 48,
              child: m.CircularProgressIndicator(
                key: const Key('PRG-53-ring'),
                value: _value,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _cupertino(Palette palette) {
    Widget bar(Key key, double height) => ClipRRect(
      key: key,
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: palette.accentContainer,
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: _value,
          heightFactor: 1,
          child: ColoredBox(color: palette.accent),
        ),
      ),
    );
    return <Widget>[
      const Caption('A thick rounded bar, made with FractionallySizedBox'),
      bar(const Key('PRG-53-bar'), 14),
      const Caption('A thin bar of the same kind'),
      bar(const Key('PRG-53-thin'), 3),
    ];
  }
}

/// PRG-F01: grey boxes in the shape of a card, with a band of light that crosses them while
/// the row's switch is on. A ShaderMask paints the band over the boxes.
class PrgF01 extends StatefulWidget {
  const PrgF01({super.key});

  @override
  State<PrgF01> createState() => _PrgF01State();
}

class _PrgF01State extends State<PrgF01> with SingleTickerProviderStateMixin {
  late final AnimationController _band = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
    value: 0.5,
  );
  bool _running = false;

  @override
  void dispose() {
    _band.dispose();
    super.dispose();
  }

  void _toggle(bool on) {
    setState(() => _running = on);
    if (on) {
      _band.repeat();
    } else {
      _band
        ..stop()
        ..value = 0.5;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final base = palette.surfaceContainerHighest;
    final light = palette.surfaceContainerLowest;
    Widget block(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(AppRadius.extraSmall),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('PRG-F01-run'),
          label: 'Run the shimmer',
          value: _running,
          onChanged: _toggle,
        ),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: _band,
          builder: (context, child) {
            // The band moves from beyond the left edge to beyond the right edge.
            final x = -2 + _band.value * 4;
            return ShaderMask(
              key: const Key('PRG-F01-band'),
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment(x - 1, 0),
                end: Alignment(x + 1, 0),
                colors: <Color>[base, light, base],
                stops: const <double>[0.3, 0.5, 0.7],
              ).createShader(bounds),
              child: child,
            );
          },
          child: Row(
            key: const Key('PRG-F01-blocks'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              block(72, 72),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    block(double.infinity, 14),
                    const SizedBox(height: 8),
                    block(160, 14),
                    const SizedBox(height: 8),
                    block(90, 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
