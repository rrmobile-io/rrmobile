import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'sdk/recording.dart';
import 'settings/app_settings.dart';

/// Starts the app. On desktop, `--route=/material/catalog/TXT` opens it on that screen, as a
/// link does on a phone and a URL does on the web.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  final settings = await AppSettings.load();
  Recording.instance.startAtLaunch();
  runApp(
    RRMobileDemoApp(
      settings: settings,
      initialLocation: routeFromArguments(args),
    ),
  );
}

/// The path given with `--route=`, if any.
String? routeFromArguments(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('--route=')) {
      return arg.substring('--route='.length);
    }
  }
  return null;
}
