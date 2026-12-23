import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';
import 'tiles.dart';

const int _modules = 25;
const int _margin = 2;

/// The pixels of a picture that looks like a QR code: three corner marks and a field of dots
/// picked from [seed]. It encodes nothing. One pixel is one dot, in RGBA order.
Uint8List _fakeCode(int seed) {
  const size = _modules + _margin * 2;
  final pixels = Uint8List(size * size * 4)..fillRange(0, size * size * 4, 255);
  void dot(int x, int y) {
    final i = ((y + _margin) * size + x + _margin) * 4;
    pixels[i] = 0;
    pixels[i + 1] = 0;
    pixels[i + 2] = 0;
  }

  const last = _modules - 8;
  bool inCornerMark(int x, int y) =>
      (x < 8 && y < 8) || (x >= last && y < 8) || (x < 8 && y >= last);
  final random = math.Random(seed);
  for (var y = 0; y < _modules; y++) {
    for (var x = 0; x < _modules; x++) {
      if (!inCornerMark(x, y) && random.nextBool()) {
        dot(x, y);
      }
    }
  }
  void cornerMark(int left, int top) {
    for (var dy = 0; dy <= 6; dy++) {
      for (var dx = 0; dx <= 6; dx++) {
        final ring = dx == 0 || dx == 6 || dy == 0 || dy == 6;
        final core = dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4;
        if (ring || core) {
          dot(left + dx, top + dy);
        }
      }
    }
  }

  cornerMark(0, 0);
  cornerMark(_modules - 7, 0);
  cornerMark(0, _modules - 7);
  return pixels;
}

/// GFX-05: pictures that exist only in memory: one decoded from pixels, one drawn with a
/// picture recorder, and a snapshot of a widget.
class Gfx05 extends StatefulWidget {
  const Gfx05({super.key});

  @override
  State<Gfx05> createState() => _Gfx05State();
}

class _Gfx05State extends State<Gfx05> {
  final GlobalKey _snapshotKey = GlobalKey();
  int _seed = 1;
  ui.Image? _code;
  ui.Image? _drawn;
  ui.Image? _snapshot;
  int _snapshots = 0;

  @override
  void initState() {
    super.initState();
    _drawn = _drawPicture();
    _decode();
  }

  /// Draws three shapes with a picture recorder and turns the picture into an image at once.
  ui.Image _drawPicture() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 80, 80),
      Paint()..color = const Color(0xFFECE7DF),
    );
    canvas.drawCircle(
      const Offset(28, 30),
      18,
      Paint()..color = const Color(0xFFFF4B1F),
    );
    canvas.drawPath(
      Path()
        ..moveTo(10, 72)
        ..lineTo(40, 40)
        ..lineTo(70, 72)
        ..close(),
      Paint()..color = const Color(0xFF121212),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(80, 80);
    picture.dispose();
    return image;
  }

  /// Decodes the pixels of a new pattern. The image arrives a moment later.
  void _decode() {
    const size = _modules + _margin * 2;
    final seed = _seed;
    ui.decodeImageFromPixels(
      _fakeCode(seed),
      size,
      size,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted || seed != _seed) {
          image.dispose();
          return;
        }
        setState(() {
          _code?.dispose();
          _code = image;
        });
      },
    );
  }

  void _takeSnapshot() {
    final boundary =
        _snapshotKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) {
      return;
    }
    final image = boundary.toImageSync(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    setState(() {
      _snapshot?.dispose();
      _snapshot = image;
      _snapshots += 1;
    });
  }

  @override
  void dispose() {
    _code?.dispose();
    _drawn?.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          children: <Widget>[
            GfxTile(
              tileKey: const Key('GFX-05-image'),
              label: 'decodeImageFromPixels',
              width: 100,
              height: 100,
              child: code == null
                  ? const GfxSlot('Decoding')
                  : RawImage(
                      image: code,
                      fit: BoxFit.contain,
                      // Keeps the dots sharp when the small picture is scaled up.
                      filterQuality: FilterQuality.none,
                    ),
            ),
            GfxTile(
              tileKey: const Key('GFX-05-drawn'),
              label: 'PictureRecorder',
              width: 100,
              height: 100,
              child: RawImage(image: _drawn, fit: BoxFit.contain),
            ),
          ],
        ),
        Readout(
          code == null
              ? 'Pattern $_seed: decoding'
              : 'Pattern $_seed: ${code.width} by ${code.height} pixels',
          key: const Key('GFX-05-info'),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('GFX-05-next'),
            label: 'Make another',
            onPressed: () {
              setState(() => _seed += 1);
              _decode();
            },
          ),
        ),
        const Caption(
          'RepaintBoundary.toImage: a snapshot of the card on the left',
        ),
        SampleRow(
          children: <Widget>[
            RepaintBoundary(
              key: _snapshotKey,
              child: const GfxCard(label: 'Original', width: 96),
            ),
            GfxTile(
              tileKey: const Key('GFX-05-snapshot'),
              label: 'Snapshot',
              width: 96,
              height: 48,
              child: _snapshot == null
                  ? const GfxSlot('None yet')
                  : RawImage(
                      image: _snapshot,
                      scale: ratio,
                      fit: BoxFit.contain,
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SetButton(
            key: const Key('GFX-05-take'),
            label: 'Take a snapshot',
            onPressed: _takeSnapshot,
          ),
        ),
        Readout('Snapshots: $_snapshots'),
      ],
    );
  }
}

/// GFX-06: icons whose drawing animates. Under Material, `AnimatedIcon` paints paths and the
/// Material Symbols font animates its fill and weight; under Cupertino, an `Icon` animates its
/// size and color.
class Gfx06 extends StatefulWidget {
  const Gfx06({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Gfx06> createState() => _Gfx06State();
}

class _Gfx06State extends State<Gfx06> with TickerProviderStateMixin {
  late final AnimationController _menu = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  bool _filled = false;
  bool _big = false;
  bool _loop = false;
  Timer? _timer;

  void _toggle(AnimationController controller) {
    if (controller.status == AnimationStatus.completed ||
        controller.status == AnimationStatus.forward) {
      controller.reverse();
    } else {
      controller.forward();
    }
  }

  void _setLoop(bool value) {
    setState(() => _loop = value);
    _timer?.cancel();
    _timer = null;
    if (value) {
      _timer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
        _toggle(_menu);
        _toggle(_play);
        setState(() {
          _filled = !_filled;
          _big = !_big;
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _menu.dispose();
    _play.dispose();
    super.dispose();
  }

  Widget _pressable(String key, String label, VoidCallback onTap, Widget icon) {
    return GestureDetector(
      key: Key(key),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: GfxTile(
        label: label,
        width: 88,
        height: 72,
        child: Center(child: icon),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final icons = switch (widget.set) {
      CatalogSet.material => <Widget>[
        _pressable(
          'GFX-06-menu',
          'menu_close',
          () => _toggle(_menu),
          m.AnimatedIcon(
            icon: m.AnimatedIcons.menu_close,
            progress: _menu,
            size: 40,
            color: palette.onSurface,
            semanticLabel: 'Menu',
          ),
        ),
        _pressable(
          'GFX-06-play',
          'play_pause',
          () => _toggle(_play),
          m.AnimatedIcon(
            icon: m.AnimatedIcons.play_pause,
            progress: _play,
            size: 40,
            color: palette.onSurface,
            semanticLabel: 'Play',
          ),
        ),
        _pressable(
          'GFX-06-symbol',
          _filled ? 'Symbol: filled, bold' : 'Symbol: outline',
          () => setState(() => _filled = !_filled),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _filled ? 1 : 0),
            duration: const Duration(milliseconds: 400),
            builder: (context, t, _) => Icon(
              Symbols.favorite,
              size: 40,
              fill: t,
              weight: 200 + 500 * t,
              color: palette.accent,
            ),
          ),
        ),
      ],
      CatalogSet.cupertino => <Widget>[
        _pressable(
          'GFX-06-heart',
          _big ? 'Heart: large' : 'Heart: small',
          () => setState(() => _big = !_big),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _big ? 1 : 0),
            duration: const Duration(milliseconds: 400),
            builder: (context, t, _) => Icon(
              c.CupertinoIcons.heart_fill,
              size: 24 + 20 * t,
              color: Color.lerp(palette.onSurfaceVariant, palette.accent, t),
            ),
          ),
        ),
        _pressable(
          'GFX-06-star',
          _filled ? 'Star: colored' : 'Star: plain',
          () => setState(() => _filled = !_filled),
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(
              end: _filled ? palette.accent : palette.onSurfaceVariant,
            ),
            duration: const Duration(milliseconds: 400),
            builder: (context, color, _) =>
                Icon(c.CupertinoIcons.star_fill, size: 40, color: color),
          ),
        ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(children: icons),
        const SizedBox(height: 8),
        RowSwitch(
          key: const Key('GFX-06-loop'),
          label: 'Play back and forth without end',
          value: _loop,
          onChanged: _setLoop,
        ),
      ],
    );
  }
}
