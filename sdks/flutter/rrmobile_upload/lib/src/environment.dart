import 'dart:math';
import 'dart:ui';

import 'device_io.dart'
    if (dart.library.js_interop) 'device_web.dart'
    as device;

/// The size of the app's view in logical pixels, and its pixels per logical pixel.
typedef ScreenSize = ({int width, int height, double devicePixelRatio});

/// What the uploader reads from the app and the device for the recording's metadata
/// (specs/api/uploader.md, Recording metadata). Tests put made-up values behind it.
abstract interface class UploaderEnvironment {
  /// The `domain` when the app gives none: the page's host on the web, otherwise null.
  String? get defaultDomain;

  /// True on the web, where the browser follows redirects itself.
  bool get followsRedirectsItself;

  /// The user's first language, such as `en-US`.
  String? language();

  /// The device's time zone. Read only with `includePii`.
  String? timeZone();

  /// The visitor, made when first asked for. Read only with `includePii`.
  String visitor();

  /// The size of the app's view. Read only with `includePii`.
  ScreenSize? screen();
}

/// The environment of a Flutter app.
class FlutterEnvironment implements UploaderEnvironment {
  FlutterEnvironment([PlatformDispatcher? dispatcher])
    : _dispatcher = dispatcher;

  final PlatformDispatcher? _dispatcher;

  /// Kept for the life of the process (specs/platforms/flutter.md, Uploader, rule 6).
  static String? _visitor;

  PlatformDispatcher get _platform =>
      _dispatcher ?? PlatformDispatcher.instance;

  @override
  String? get defaultDomain => device.platformDomain();

  @override
  bool get followsRedirectsItself => device.platformFollowsRedirects;

  @override
  String? language() {
    final List<Locale> locales = _platform.locales;
    final Locale locale = locales.isNotEmpty ? locales.first : _platform.locale;
    final String tag = locale.toLanguageTag();
    return tag.isEmpty || tag == 'und' ? null : tag;
  }

  @override
  String? timeZone() => device.platformTimeZone();

  @override
  String visitor() {
    final String? known = _visitor ?? device.readStoredVisitor();
    if (known != null && known.isNotEmpty) return _visitor = known;
    final String made = randomUuid();
    device.storeVisitor(made);
    return _visitor = made;
  }

  @override
  ScreenSize? screen() {
    final Iterable<FlutterView> views = _platform.views;
    if (views.isEmpty) return null;
    return screenOf(views.first);
  }

  /// The size of [view] in logical pixels: its physical size divided by its device pixel
  /// ratio (specs/platforms/flutter.md, Uploader, rule 7).
  static ScreenSize? screenOf(FlutterView view) {
    final double ratio = view.devicePixelRatio;
    if (ratio <= 0) return null;
    final Size size = view.physicalSize / ratio;
    return (
      width: size.width.round(),
      height: size.height.round(),
      devicePixelRatio: ratio,
    );
  }
}

/// A random UUID, version 4, in lowercase with hyphens (specs/api/uploader.md, Recording ID,
/// rule 1).
String randomUuid([Random? random]) {
  Random source;
  if (random != null) {
    source = random;
  } else {
    try {
      source = Random.secure();
    } on UnsupportedError {
      source = Random();
    }
  }
  final List<int> bytes = List<int>.generate(16, (_) => source.nextInt(256));
  bytes[6] = (bytes[6] & 0x0F) | 0x40;
  bytes[8] = (bytes[8] & 0x3F) | 0x80;
  final String hex = bytes
      .map((int byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
