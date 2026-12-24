import 'dart:async';

import 'package:flutter/foundation.dart';

import '../catalog/catalog_set.dart';
import 'recording.dart';

/// The live demo of www.rrmobile.io. The website runs this app, on a phone in the browser or as
/// its web build in a frame, and passes it a one-time token, `rrmobileDemo`: on Android a string
/// extra of the launch intent, on iOS a user default, both read by the app's native code, and on
/// the web a part of the address's fragment, `#rrmobileDemo=<token>`. A token is 32 lowercase
/// hex characters.
///
/// With one, the app opens the shop, puts the token in its recording's metadata as `demo`, so
/// the website can find the visitor's own replay by it, and stops recording after [seconds].
/// Any other value is ignored, and without a token the app is unchanged, as the other example
/// apps do.
///
/// Demo mode is app code: the SDK gains nothing for it.
class DemoMode extends ChangeNotifier {
  DemoMode._();

  static final DemoMode instance = DemoMode._();

  /// How long a demo records on a phone. The website's config holds the same length: change
  /// both together.
  static const int phoneSeconds = 30;

  /// How long a demo records on the web, where the app runs in the visitor's own browser and
  /// no phone is rented for it. The website's config holds the same length.
  static const int webSeconds = 120;

  /// How long a demo records: [webSeconds] on the web and [phoneSeconds] on a phone.
  static int secondsFor({required bool web}) => web ? webSeconds : phoneSeconds;

  /// How long this platform's demo records.
  static const int seconds = kIsWeb ? webSeconds : phoneSeconds;

  /// The name the token travels under, on every platform.
  static const String parameter = 'rrmobileDemo';

  static final RegExp _token = RegExp(r'^[0-9a-f]{32}$');

  /// [value] when it is a token, and null for anything else.
  static String? tokenOf(Object? value) =>
      value is String && _token.hasMatch(value) ? value : null;

  /// The token in the fragment of a web address, such as `rrmobileDemo=0123…`, or null.
  static String? tokenInFragment(String fragment) {
    for (final part in fragment.split('&')) {
      if (part.startsWith('$parameter=')) {
        return tokenOf(part.substring(parameter.length + 1));
      }
    }
    return null;
  }

  /// The shop a demo opens: Cupertino's on iOS, and Material's on Android and on the web.
  static CatalogSet setFor(TargetPlatform platform, {required bool web}) =>
      !web && platform == TargetPlatform.iOS
      ? CatalogSet.cupertino
      : CatalogSet.material;

  /// The token this launch was given, or null: from the page's address on the web, and from
  /// the app's native code on Android and iOS. The desktop apps have no demo.
  static Future<String?> launchToken() async {
    if (kIsWeb) {
      return tokenInFragment(Uri.base.fragment);
    }
    return tokenOf(await Recording.instance.launchDemoToken());
  }

  bool _active = false;
  bool _ended = false;
  Timer? _timer;

  /// True once [begin] was given a token.
  bool get active => _active;

  /// True once the demo's time is up and the recording has stopped.
  bool get ended => _ended;

  /// The widget set of the shop this platform's demo opens.
  CatalogSet get set => setFor(defaultTargetPlatform, web: kIsWeb);

  /// The path of that shop.
  String get location => '/${set.name}/shop';

  /// Starts demo mode: joins the recording to [token] and stops recording after [seconds].
  /// Once per launch.
  void begin(String token) {
    if (_active) {
      return;
    }
    _active = true;
    Recording.instance.joinDemo(token);
    _timer = Timer(const Duration(seconds: seconds), _end);
  }

  void _end() {
    Recording.instance.stop();
    _ended = true;
    notifyListeners();
  }

  /// Puts demo mode back as a launch finds it. For the app's tests.
  @visibleForTesting
  void reset() {
    _timer?.cancel();
    _timer = null;
    _active = false;
    _ended = false;
  }
}
