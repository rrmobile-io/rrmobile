import '../../event.dart';

/// The calls of the app that are the host's while the Flutter recorder is a guest: of the native
/// recorder on Android and iOS, and of rrweb on the web.
abstract interface class HostCalls {
  void setScreenName(String name);

  void addCustomEvent(String tag, Object? payload);

  void addAnnotation(RRAnnotation annotation);

  void takeFullSnapshot({required bool isCheckout});
}
