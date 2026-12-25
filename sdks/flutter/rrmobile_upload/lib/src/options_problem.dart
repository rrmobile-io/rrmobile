import 'upload_options.dart';

/// What is wrong with [options], or null.
String? problemWith(UploadOptions options) {
  if (options.sessionTimeout < 0) {
    return 'sessionTimeout must be 0 or more, but is ${options.sessionTimeout}';
  }
  if (options.maxQueueBytes <= 0) {
    return 'maxQueueBytes must be more than 0, but is ${options.maxQueueBytes}';
  }
  for (final Object value in options.meta.values) {
    if (value is! String && value is! num && value is! bool) {
      return 'meta values must be strings, numbers or booleans';
    }
  }
  return null;
}
