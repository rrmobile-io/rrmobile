import 'dart:async';

import 'package:camera/camera.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart' hide Caption;

import '../../../shell/controls.dart';
import '../../../theme/palette.dart';
import '../../catalog_set.dart';
import '../../row.dart';

// PLC-05 and PLC-06: pictures that come from native code, not from widgets: a video and the
// camera. Their frames reach Flutter through a Texture, or a <video> element on the web.

const String _clip = 'assets/catalog/plc/product_clip.mp4';

/// PLC-05: the bundled clip with the controls Chewie draws, and with none. Paused until the
/// switch is on.
class Plc05 extends StatefulWidget {
  const Plc05({super.key, required this.set});

  final CatalogSet set;

  @override
  State<Plc05> createState() => _Plc05State();
}

class _Plc05State extends State<Plc05> {
  /// video_player has a player on these platforms only.
  static bool get _platformHasIt =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  VideoPlayerController? _withControls;
  VideoPlayerController? _bare;
  ChewieController? _chewie;
  bool _playing = false;
  bool _ready = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    if (!_platformHasIt) {
      _problem =
          'video_player has no player on $platformLabel. See the video on Android, iOS, '
          'macOS and the web.';
      return;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    final withControls = VideoPlayerController.asset(_clip);
    final bare = VideoPlayerController.asset(_clip);
    try {
      await Future.wait(<Future<void>>[
        withControls.initialize(),
        bare.initialize(),
      ]);
      await Future.wait(<Future<void>>[
        withControls.setVolume(0),
        bare.setVolume(0),
        withControls.setLooping(true),
        bare.setLooping(true),
      ]);
    } on Object catch (error) {
      // No player is registered here (as in a test), or the clip could not be read. A
      // controller whose player was never made is not disposed: it holds nothing.
      if (mounted) {
        setState(() => _problem = 'The video could not be played here: $error');
      }
      return;
    }
    if (!mounted) {
      unawaited(withControls.dispose());
      unawaited(bare.dispose());
      return;
    }
    withControls.addListener(_tick);
    setState(() {
      _withControls = withControls;
      _bare = bare;
      _chewie = _makeChewie(withControls);
      _ready = true;
    });
  }

  ChewieController _makeChewie(VideoPlayerController controller) {
    final palette = Palette.of(context);
    return ChewieController(
      videoPlayerController: controller,
      looping: true,
      allowFullScreen: false,
      allowMuting: false,
      showOptions: false,
      // The controls of the set in force, so the Cupertino catalog shows Cupertino controls.
      customControls: switch (widget.set) {
        CatalogSet.material => const MaterialControls(),
        CatalogSet.cupertino => CupertinoControls(
          backgroundColor: palette.inverseSurface.withValues(alpha: 0.6),
          iconColor: palette.inverseOnSurface,
        ),
      },
    );
  }

  void _tick() {
    if (mounted) {
      setState(() {});
    }
  }

  void _setPlaying(bool playing) {
    setState(() => _playing = playing);
    for (final controller in <VideoPlayerController?>[_withControls, _bare]) {
      if (controller == null) {
        continue;
      }
      unawaited(playing ? controller.play() : controller.pause());
    }
  }

  @override
  void dispose() {
    _withControls?.removeListener(_tick);
    _chewie?.dispose();
    unawaited(_withControls?.dispose());
    unawaited(_bare?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_problem != null) {
      return PlatformNote(_problem!, key: const Key('PLC-05-note'));
    }
    if (!_ready) {
      return const Readout('Loading the clip');
    }
    final palette = Palette.of(context);
    final seconds =
        _withControls!.value.position.inMilliseconds /
        Duration.millisecondsPerSecond;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        RowSwitch(
          key: const Key('PLC-05-playing'),
          label: 'Play',
          value: _playing,
          onChanged: _setPlaying,
        ),
        const Caption('With controls Flutter draws: Chewie'),
        _VideoBox(
          key: const Key('PLC-05-controls'),
          color: palette.inverseSurface,
          child: Chewie(controller: _chewie!),
        ),
        Readout(
          'time: ${seconds.toStringAsFixed(1)} s',
          key: const Key('PLC-05-time'),
        ),
        const Caption('Without controls: VideoPlayer'),
        _VideoBox(
          key: const Key('PLC-05-bare'),
          color: palette.inverseSurface,
          child: AspectRatio(
            aspectRatio: _bare!.value.aspectRatio,
            child: VideoPlayer(_bare!),
          ),
        ),
      ],
    );
  }
}

/// A box of 288 by 162 for a video.
class _VideoBox extends StatelessWidget {
  const _VideoBox({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: SizedBox(
        width: 288,
        height: 162,
        child: ColoredBox(
          color: color,
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// PLC-06: the camera's live picture, after Start is pressed, since it asks for a permission.
class Plc06 extends StatefulWidget {
  const Plc06({super.key});

  @override
  State<Plc06> createState() => _Plc06State();
}

class _Plc06State extends State<Plc06> {
  /// The camera package has a camera on these platforms only.
  static bool get _platformHasIt =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  CameraController? _camera;
  bool _starting = false;
  String _state = 'not started';
  String? _problem;

  Future<void> _start() async {
    setState(() {
      _starting = true;
      _problem = null;
      _state = 'looking for a camera';
    });
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _fail(
          'No camera. This device has none: a simulator has none, and an emulator has one '
          'only when its settings give it one.',
        );
        return;
      }
      final back = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.low,
        enableAudio: false,
      );
      try {
        await controller.initialize();
      } on Object {
        unawaited(controller.dispose());
        rethrow;
      }
      if (!mounted) {
        unawaited(controller.dispose());
        return;
      }
      setState(() {
        _camera = controller;
        _starting = false;
        _state = 'showing ${back.lensDirection.name} camera';
      });
    } on CameraException catch (error) {
      _fail(
        'The camera did not start: ${error.description ?? error.code}. If it was '
        'refused, allow it in the system settings.',
      );
    } on MissingPluginException {
      _fail('There is no camera plugin on $platformLabel.');
    } on PlatformException catch (error) {
      _fail('The camera did not start: ${error.message ?? error.code}.');
    } on UnimplementedError {
      _fail('There is no camera plugin on $platformLabel.');
    } on Object catch (error) {
      _fail('The camera did not start: $error');
    }
  }

  void _fail(String problem) {
    if (!mounted) {
      return;
    }
    setState(() {
      _starting = false;
      _problem = problem;
      _state = 'not started';
    });
  }

  void _stop() {
    final camera = _camera;
    setState(() {
      _camera = null;
      _state = 'stopped';
    });
    unawaited(camera?.dispose());
  }

  @override
  void dispose() {
    unawaited(_camera?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_platformHasIt) {
      return PlatformNote(
        'No camera: the camera package has none on $platformLabel. See it on Android, iOS '
        'and the web.',
        key: const Key('PLC-06-note'),
      );
    }
    final camera = _camera;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (camera != null) ...<Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: SizedBox(
              key: const Key('PLC-06-preview'),
              width: 288,
              height: 216,
              child: ColoredBox(
                color: const Color(0xFF000000),
                child: Center(child: CameraPreview(camera)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SetButton(
            key: const Key('PLC-06-stop'),
            label: 'Stop',
            onPressed: _stop,
          ),
        ] else
          SetButton(
            key: const Key('PLC-06-start'),
            label: 'Start the camera',
            filled: true,
            onPressed: _starting ? null : _start,
          ),
        if (_problem != null) ...<Widget>[
          const SizedBox(height: 10),
          PlatformNote(_problem!, key: const Key('PLC-06-no-camera')),
        ],
        Readout('camera: $_state', key: const Key('PLC-06-state')),
      ],
    );
  }
}
