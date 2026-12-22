import 'package:flutter/widgets.dart';

import 'rrmobile.dart';

/// Names each screen by its route, in place of a call to `RRMobile.setScreenName` on every
/// navigation. Give it to a `Navigator`, or to the `navigatorObservers` of the app or of its
/// router.
///
/// The name is the route's `settings.name`. A route with no name, such as most dialogs and
/// sheets, leaves the name as it is.
class RRScreenObserver extends NavigatorObserver {
  RRScreenObserver({this.nameOf});

  /// Turns a route into a screen name. Null, the default, takes `settings.name`. A function
  /// that returns null for a route leaves the name as it is.
  final String? Function(Route<dynamic> route)? nameOf;

  void _name(Route<dynamic>? route) {
    if (route == null) {
      return;
    }
    final String? name = nameOf == null ? route.settings.name : nameOf!(route);
    if (name != null && name.isNotEmpty) {
      RRMobile.setScreenName(name);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _name(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _name(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Only the route in front names the screen. One taken out from under it changes nothing.
    if (route.isCurrent) {
      _name(previousRoute);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null && newRoute.isCurrent) {
      _name(newRoute);
    }
  }
}
