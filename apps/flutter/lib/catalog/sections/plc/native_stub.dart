// Off the web the app's native views are registered by its Android, iOS and macOS code, so
// there is nothing to register from Dart.

/// Registers the web's native views. Does nothing off the web.
void registerNativeViews({
  required String labelType,
  required String circlesType,
  required String Function(int viewId) circlesChannel,
}) {}
