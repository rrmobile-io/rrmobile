import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:video_player/video_player.dart';

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';

/// The silent demo clip that ships with the app.
const String productClip = 'assets/shop/product_clip.mp4';

/// A short silent clip that loops, from `video_player`, with a play and pause button of the
/// set in the middle. It is paused until the user plays it, and pauses again when another
/// screen covers this one. Where `video_player` has no player (Linux, Windows, a test), or the
/// clip cannot be read, a plain box says so in a sentence. A recorder gets no structure from a
/// video: it shows a placeholder.
///
/// Its parts are keyed `SHP-07-video` (the box) and `SHP-07-video-play` (the button), as in the
/// Android app.
class ProductVideo extends StatefulWidget {
  const ProductVideo({super.key});

  @override
  State<ProductVideo> createState() => _ProductVideoState();
}

class _ProductVideoState extends State<ProductVideo> {
  /// video_player has a player on these platforms only.
  static bool get _platformHasIt =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  VideoPlayerController? _controller;
  bool _ready = false;
  bool _playing = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    if (!_platformHasIt) {
      _problem = 'The video does not play on this platform.';
      return;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    final controller = VideoPlayerController.asset(productClip);
    try {
      await controller.initialize();
      await controller.setVolume(0);
      await controller.setLooping(true);
    } on Object {
      // No player is registered here (as in a test), or the clip could not be read. A
      // controller whose player was never made holds nothing to dispose.
      if (mounted) {
        setState(() => _problem = 'The video cannot play here.');
      }
      return;
    }
    if (!mounted) {
      unawaited(controller.dispose());
      return;
    }
    controller.addListener(_onChange);
    setState(() {
      _controller = controller;
      _ready = true;
    });
  }

  void _onChange() {
    final playing = _controller?.value.isPlaying ?? false;
    if (mounted && playing != _playing) {
      setState(() => _playing = playing);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another screen covers this one: the clip stops, as it does in the other apps when the
    // screen is left.
    if (!TickerMode.valuesOf(context).enabled && _playing) {
      unawaited(_controller?.pause());
    }
  }

  void _toggle() {
    final controller = _controller;
    if (controller == null) {
      return;
    }
    unawaited(_playing ? controller.pause() : controller.play());
  }

  @override
  void dispose() {
    _controller?.removeListener(_onChange);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return ClipRRect(
      key: const Key('SHP-07-video'),
      borderRadius: BorderRadius.circular(AppRadius.medium),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (_ready && controller != null)
                Center(
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: VideoPlayer(controller),
                  ),
                ),
              if (_problem != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _problem!,
                      key: const Key('SHP-07-video-note'),
                      textAlign: TextAlign.center,
                      style: AppType.bodyMedium.copyWith(
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                top: 12,
                start: 12,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x80000000),
                      borderRadius: BorderRadius.circular(AppRadius.extraSmall),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Text(
                        'Demo clip',
                        style: AppType.labelMedium.copyWith(
                          color: const Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_ready)
                Center(
                  child: _PlayButton(playing: _playing, onPressed: _toggle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round play and pause button over the clip: a filled icon button under Material, a
/// round [c.CupertinoButton] under Cupertino.
class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = playing ? 'Pause video' : 'Play video';
    const ink = Color(0xFF000000);
    const fill = Color(0xE6FFFFFF);
    switch (SettingsScope.setOf(context)) {
      case CatalogSet.material:
        return m.IconButton.filled(
          key: const Key('SHP-07-video-play'),
          tooltip: label,
          onPressed: onPressed,
          style: m.IconButton.styleFrom(
            backgroundColor: fill,
            foregroundColor: ink,
          ),
          icon: Icon(playing ? m.Icons.pause : m.Icons.play_arrow),
        );
      case CatalogSet.cupertino:
        return Semantics(
          label: label,
          button: true,
          excludeSemantics: true,
          child: c.CupertinoButton(
            key: const Key('SHP-07-video-play'),
            onPressed: onPressed,
            padding: EdgeInsets.zero,
            minimumSize: const Size(48, 48),
            color: fill,
            borderRadius: BorderRadius.circular(24),
            child: Icon(
              playing
                  ? c.CupertinoIcons.pause_fill
                  : c.CupertinoIcons.play_fill,
              color: ink,
              size: 22,
            ),
          ),
        );
    }
  }
}
