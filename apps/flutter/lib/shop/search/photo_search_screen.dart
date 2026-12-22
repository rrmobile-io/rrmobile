import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../catalog/catalog_set.dart';
import '../../settings/app_settings.dart';
import '../../theme/palette.dart';
import '../../theme/type.dart';
import '../components/components.dart';
import '../data/shop_state.dart';
import '../shop_routes.dart';
import 'photo_search_camera.dart';

/// What a search by photo "finds". The search is pretend: no picture is taken, sent or saved.
const String _photoQuery = 'dress';

/// How long the pretend search takes, as in the other apps.
const Duration _searchTime = Duration(milliseconds: 1500);

const Color _white = Color(0xFFFFFFFF);
const Color _dim = Color(0xCCFFFFFF);
const Color _black = Color(0xFF000000);

/// SHP-06, search by photo: the camera, and a button that "finds" similar items. It opens
/// over the search tab and covers the tab bar.
///
/// A demo: no picture is taken, and the result is always the same search, which the search
/// screen then shows. For a recorder the camera's picture is content with no structure, which
/// must become a placeholder. The camera starts only from the screen's own button, since it
/// asks for a permission; where there is no camera (a simulator, a desktop, a test) the screen
/// says so in a sentence and the pretend search still works. The screen is black in both
/// themes, as a camera is; its buttons are the set's own.
class PhotoSearchScreen extends StatefulWidget {
  const PhotoSearchScreen({super.key});

  @override
  State<PhotoSearchScreen> createState() => _PhotoSearchScreenState();
}

class _PhotoSearchScreenState extends State<PhotoSearchScreen> {
  final PhotoSearchCamera _camera = PhotoSearchCamera();
  bool _searching = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _camera.addListener(_changed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _camera
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  /// The pretend search: a short wait, then always the same result, back on the search.
  void _search() {
    setState(() => _searching = true);
    _timer = Timer(_searchTime, () {
      if (!mounted) {
        return;
      }
      ShopScope.read(context).setPhotoSearchQuery(_photoQuery);
      closeShopScreen(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final stage = _camera.stage;
    final Widget content = switch (stage) {
      CameraStage.notAsked ||
      CameraStage.starting ||
      CameraStage.refused => _Permission(
        refused: stage == CameraStage.refused,
        starting: stage == CameraStage.starting,
        onAllow: _camera.start,
      ),
      CameraStage.showing || CameraStage.missing => _Viewfinder(
        camera: _camera,
        searching: _searching,
        onSearch: _search,
      ),
    };
    return ShopPage(
      key: const Key('SHP-06'),
      keyPrefix: 'SHP-06',
      showBar: false,
      body: ColoredBox(
        key: const Key('SHP-06-photo-screen'),
        color: _black,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: content),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_searching,
                child: AnimatedOpacity(
                  opacity: _searching ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: _searching
                      ? const _Searching()
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            PositionedDirectional(
              top: 0,
              start: 8,
              child: _CloseButton(onPressed: () => closeShopScreen(context)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Before the camera: what the search by photo does, and the button that asks for the
/// camera. After a refusal, the way back is the system's settings.
class _Permission extends StatelessWidget {
  const _Permission({
    required this.refused,
    required this.starting,
    required this.onAllow,
  });

  final bool refused;
  final bool starting;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        key: const Key('SHP-06-camera-permission'),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const ShopIcon(ShopIcons.camera, size: 52, color: _white),
            const SizedBox(height: 16),
            Text(
              refused ? 'Camera access is off' : 'Search with your camera',
              textAlign: TextAlign.center,
              style: AppType.titleLarge.copyWith(color: _white, fontSize: 24),
            ),
            const SizedBox(height: 16),
            Text(
              refused
                  ? 'Turn on camera access for this app in Settings to search by photo.'
                  : 'Point your camera at something you like and the shop finds similar '
                        'items. No picture is taken or saved.',
              textAlign: TextAlign.center,
              style: AppType.bodyLarge.copyWith(color: _dim),
            ),
            const SizedBox(height: 24),
            _CameraButton(
              key: const Key('SHP-06-camera-allow'),
              label: refused ? 'Ask again' : 'Allow camera',
              loading: starting,
              onPressed: onAllow,
            ),
          ],
        ),
      ),
    );
  }
}

/// The camera's picture with a frame to aim, or the sentence that says there is no camera,
/// and the round button that "finds" similar items.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.camera,
    required this.searching,
    required this.onSearch,
  });

  final PhotoSearchCamera camera;
  final bool searching;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final controller = camera.controller;
    final showing = camera.stage == CameraStage.showing && controller != null;
    return Stack(
      children: <Widget>[
        if (showing) ...<Widget>[
          Positioned.fill(
            child: Semantics(
              label: 'Camera',
              child: KeyedSubtree(
                key: const Key('SHP-06-viewfinder'),
                child: CameraPicture(controller: controller),
              ),
            ),
          ),
          Center(
            child: ExcludeSemantics(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xD9FFFFFF), width: 3),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 72,
            start: 32,
            end: 32,
            child: Text(
              'Point at a dress, a bag or a pair of glasses',
              textAlign: TextAlign.center,
              style: AppType.titleMedium.copyWith(color: _white),
            ),
          ),
        ] else
          Positioned.fill(
            bottom: 160,
            child: Center(
              child: SingleChildScrollView(
                key: const Key('SHP-06-no-camera'),
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'No camera',
                      textAlign: TextAlign.center,
                      style: AppType.titleLarge.copyWith(
                        color: _white,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${camera.problem} The demo search still works: tap the '
                      'button below.',
                      textAlign: TextAlign.center,
                      style: AppType.bodyLarge.copyWith(color: _dim),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 40,
          child: Center(
            child: _Shutter(enabled: !searching, onPressed: onSearch),
          ),
        ),
      ],
    );
  }
}

/// The round white button that runs the pretend search.
class _Shutter extends StatelessWidget {
  const _Shutter({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final face = Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x80FFFFFF), width: 4),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(color: _white, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: const ShopIcon(ShopIcons.search, size: 30, color: _black),
      ),
    );
    return Semantics(
      label: 'Find similar items',
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      child: switch (SettingsScope.setOf(context)) {
        CatalogSet.material => m.IconButton(
          key: const Key('SHP-06-shutter'),
          padding: EdgeInsets.zero,
          onPressed: enabled ? onPressed : null,
          icon: face,
        ),
        CatalogSet.cupertino => c.CupertinoButton(
          key: const Key('SHP-06-shutter'),
          padding: EdgeInsets.zero,
          minimumSize: const Size(84, 84),
          onPressed: enabled ? onPressed : null,
          child: face,
        ),
      },
    );
  }
}

/// The white button of the permission page: the set's filled button, in white.
class _CameraButton extends StatelessWidget {
  const _CameraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const ShopLoadingIndicator(color: _black, size: 20)
        : Text(label, style: AppType.labelLarge.copyWith(color: _black));
    final button = switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.FilledButton(
        onPressed: loading ? null : onPressed,
        style: m.FilledButton.styleFrom(
          backgroundColor: _white,
          disabledBackgroundColor: _dim,
          foregroundColor: _black,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
        ),
        child: child,
      ),
      CatalogSet.cupertino => c.CupertinoButton.filled(
        onPressed: loading ? null : onPressed,
        color: _white,
        disabledColor: _dim,
        minimumSize: const Size.fromHeight(56),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: child,
      ),
    };
    return SizedBox(width: double.infinity, child: button);
  }
}

/// The close button at the top, in white over the black.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const glyph = ShopIcon(ShopIcons.close, color: _white, size: 24);
    return switch (SettingsScope.setOf(context)) {
      CatalogSet.material => m.IconButton(
        key: const Key('SHP-06-photo-close'),
        tooltip: 'Close the camera',
        onPressed: onPressed,
        icon: glyph,
      ),
      CatalogSet.cupertino => Semantics(
        label: 'Close the camera',
        button: true,
        excludeSemantics: true,
        child: c.CupertinoButton(
          key: const Key('SHP-06-photo-close'),
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 48),
          onPressed: onPressed,
          child: glyph,
        ),
      ),
    };
  }
}

/// What shows over the camera while the pretend search runs.
class _Searching extends StatelessWidget {
  const _Searching();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ColoredBox(
      key: const Key('SHP-06-photo-searching'),
      color: const Color(0x99000000),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          margin: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: palette.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.large),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ShopLoadingIndicator(color: palette.onSurface),
              const SizedBox(height: 16),
              Text(
                'Looking for similar items…',
                textAlign: TextAlign.center,
                style: AppType.bodyLarge.copyWith(color: palette.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
