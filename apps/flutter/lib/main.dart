import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'sdk/demo_mode.dart';
import 'sdk/recording.dart';
import 'settings/app_settings.dart';

/// Starts the app. On desktop, `--route=/material/catalog/TXT` opens it on that screen, as a
/// link does on a phone and a URL does on the web. Started with a demo token by
/// www.rrmobile.io, it opens the shop in demo mode (`sdk/demo_mode.dart`).
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  final settings = await AppSettings.load();
  final demoToken = await DemoMode.launchToken();
  Recording.instance.startAtLaunch();
  var initialLocation = routeFromArguments(args);
  if (demoToken != null) {
    final demo = DemoMode.instance..begin(demoToken);
    // The root is built with the shop's set from its first frame.
    settings.set = demo.set;
    initialLocation = demo.location;
  }
  runApp(RRMobileDemoApp(settings: settings, initialLocation: initialLocation));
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
