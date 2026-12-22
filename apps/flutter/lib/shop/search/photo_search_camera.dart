import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// The camera of the search by photo. The camera package has a camera on Android, iOS and the
// web only, and none at all in a widget test; what is missing is found out at run time, when
// the user asks for the camera, and the screen shows a sentence in its place.

/// Where the camera stands.
enum CameraStage {
  /// Not asked for yet: the screen explains, and offers a button.
  notAsked,

  /// Being started; the system may be asking for the permission.
  starting,

  /// Showing its live picture.
  showing,

  /// The permission was refused.
  refused,

  /// There is no camera, or no camera plugin, here.
  missing,
}

/// The camera package has a camera on these platforms only.
bool get cameraPlatformHasIt =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// Starts and stops the camera for the photo search, and says how it went. The screen
/// listens to it. Dispose it with the screen, which stops the camera.
class PhotoSearchCamera extends ChangeNotifier {
  CameraStage _stage = cameraPlatformHasIt
      ? CameraStage.notAsked
      : CameraStage.missing;
  CameraController? _controller;
  String _problem = cameraPlatformHasIt
      ? ''
      : 'This device has no camera the app can use.';
  bool _disposed = false;

  CameraStage get stage => _stage;

  /// The live camera, while [stage] is [CameraStage.showing].
  CameraController? get controller => _controller;

  /// Why there is no camera, in one sentence, for [CameraStage.missing].
  String get problem => _problem;

  void _set(CameraStage stage, [String problem = '']) {
    if (_disposed) {
      return;
    }
    _stage = stage;
    _problem = problem;
    notifyListeners();
  }

  /// Asks for the camera, which asks the system for the permission the first time, and
  /// starts its picture: the back camera, or the front one when there is no other.
  Future<void> start() async {
    if (_stage == CameraStage.starting || _stage == CameraStage.showing) {
      return;
    }
    _set(CameraStage.starting);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _set(CameraStage.missing, 'This device has no camera the app can use.');
        return;
      }
      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      try {
        await controller.initialize();
      } on Object {
        unawaited(controller.dispose());
        rethrow;
      }
      if (_disposed) {
        unawaited(controller.dispose());
        return;
      }
      _controller = controller;
      _set(CameraStage.showing);
    } on CameraException catch (error) {
      if (_refusal(error.code)) {
        _set(CameraStage.refused);
      } else {
        _set(
          CameraStage.missing,
          'The camera could not start: ${error.description ?? error.code}.',
        );
      }
    } on MissingPluginException {
      _set(CameraStage.missing, 'This device has no camera the app can use.');
    } on UnimplementedError {
      _set(CameraStage.missing, 'This device has no camera the app can use.');
    } on PlatformException catch (error) {
      _set(
        CameraStage.missing,
        'The camera could not start: ${error.message ?? error.code}.',
      );
    }
  }

  /// The error codes the camera package gives when the permission was refused.
  static bool _refusal(String code) => const <String>{
    'CameraAccessDenied',
    'CameraAccessDeniedWithoutPrompt',
    'CameraAccessRestricted',
    'cameraPermission',
  }.contains(code);

  @override
  void dispose() {
    _disposed = true;
    final controller = _controller;
    _controller = null;
    unawaited(controller?.dispose());
    super.dispose();
  }
}

/// The camera's live picture, filling the space it is given.
class CameraPicture extends StatelessWidget {
  const CameraPicture({super.key, required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.previewSize?.height ?? 480,
          height: controller.value.previewSize?.width ?? 640,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}
