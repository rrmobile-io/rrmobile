import 'package:flutter/widgets.dart';

import '../../theme/palette.dart';
import '../components/components.dart';
import '../data/shop_data.dart';

/// The photos of a product, one page each in a [PageView], with dots below that say which
/// page shows. Each photo can be pinched from 1 to 4 times its size, turned with two fingers
/// and dragged while it is zoomed; a double tap puts it back. The first photo carries
/// [heroTag], so the photo the user tapped in a list grows into it.
///
/// While a photo is zoomed the pager does not turn its pages, and [onZoomChanged] tells the
/// screen, so the page does not scroll either: a drag then moves the photo.
///
/// Its parts are keyed as in the other apps: `SHP-07-photos` (the pager), `SHP-07-photo-0` to
/// `-2` (the photos) and `SHP-07-photo-dots`.
class ProductPhotoPager extends StatefulWidget {
  const ProductPhotoPager({
    super.key,
    required this.product,
    required this.heroTag,
    required this.onZoomChanged,
  });

  final Product product;
  final Object heroTag;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<ProductPhotoPager> createState() => _ProductPhotoPagerState();
}

class _ProductPhotoPagerState extends State<ProductPhotoPager> {
  final PageController _pages = PageController();
  int _page = 0;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _zoom(bool zoomed) {
    if (zoomed == _zoomed) {
      return;
    }
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final photos = widget.product.photos;
    final screen = MediaQuery.sizeOf(context);
    // Nearly square on a phone held upright. Held sideways that would be taller than the
    // screen, so the height stops at 60% of the screen's height, as in the Android app.
    final height = (screen.width / 0.95).clamp(0.0, screen.height * 0.6);
    return Column(
      children: <Widget>[
        SizedBox(
          height: height,
          child: PageView.builder(
            key: const Key('SHP-07-photos'),
            controller: _pages,
            itemCount: photos.length,
            physics: _zoomed
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => _ZoomablePhoto(
              key: Key('SHP-07-photo-$index'),
              url: photos[index],
              label:
                  '${widget.product.name}, photo ${index + 1} of ${photos.length}',
              heroTag: index == 0 ? widget.heroTag : null,
              onZoomChanged: _zoom,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: 'Photo ${_page + 1} of ${photos.length}',
          excludeSemantics: true,
          child: Row(
            key: const Key('SHP-07-photo-dots'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var index = 0; index < photos.length; index += 1)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: index == _page ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: index == _page
                        ? palette.primary
                        : palette.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One photo that can be zoomed, turned and dragged with the fingers, made of base widgets
/// and the same in both sets. The soft backdrop stays put; only the photo moves, clipped to
/// its page.
class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    super.key,
    required this.url,
    required this.label,
    required this.heroTag,
    required this.onZoomChanged,
  });

  final String url;
  final String label;
  final Object? heroTag;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  double _scale = 1;
  double _angle = 0;
  Offset _offset = Offset.zero;

  // The values when the gesture now running began.
  double _startScale = 1;
  double _startAngle = 0;
  Offset _startOffset = Offset.zero;
  Offset _startFocal = Offset.zero;

  // True while a double tap puts the photo back, which it does with an animation; a gesture
  // moves the photo with no delay.
  bool _resetting = false;

  void _onStart(ScaleStartDetails details) {
    _resetting = false;
    _startScale = _scale;
    _startAngle = _angle;
    _startOffset = _offset;
    _startFocal = details.focalPoint;
  }

  void _onUpdate(ScaleUpdateDetails details) {
    setState(() {
      _scale = (_startScale * details.scale).clamp(1.0, 4.0);
      if (details.pointerCount > 1) {
        _angle = _startAngle + details.rotation;
      }
      // A drag moves the photo only while it is zoomed, as in the other apps.
      if (_scale > 1) {
        _offset = _startOffset + (details.focalPoint - _startFocal);
      }
    });
    widget.onZoomChanged(_scale > 1);
  }

  void _onEnd(ScaleEndDetails details) {
    if (_scale == 1) {
      setState(() => _offset = Offset.zero);
    }
    widget.onZoomChanged(_scale > 1);
  }

  void _reset() {
    setState(() {
      _resetting = true;
      _scale = 1;
      _angle = 0;
      _offset = Offset.zero;
    });
    widget.onZoomChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Semantics(
      image: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: _onStart,
        onScaleUpdate: _onUpdate,
        onScaleEnd: _onEnd,
        onDoubleTap: _reset,
        child: ColoredBox(
          color: palette.surfaceContainerHigh,
          child: ClipRect(
            child: AnimatedContainer(
              duration: _resetting
                  ? const Duration(milliseconds: 300)
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              transformAlignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(_offset.dx, _offset.dy, 0, 1)
                ..scaleByDouble(_scale, _scale, 1, 1)
                ..rotateZ(_angle),
              child: ShopImage(
                url: widget.url,
                padding: 24,
                heroTag: widget.heroTag,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
