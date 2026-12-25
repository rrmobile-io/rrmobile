/// The package's side on the web. Flutter runs it when the engine starts in a page, before the
/// app's `main`: it is not for apps.
library;

import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'src/internal/web/flutter_elements.dart';

/// Keeps Flutter's own elements out of what rrweb records in this page, from the engine's start
/// and whether or not the app ever records (specs/feature-specs/016-flutter-on-the-web.md,
/// rules 11 and 59).
class RRMobileRecordWeb {
  static void registerWith(Registrar registrar) => markFlutterElements();
}
