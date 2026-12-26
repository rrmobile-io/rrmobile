import 'upload_options.dart';

/// What is wrong with [options], or null.
String? problemWith(UploadOptions options) {
  for (final Object value in options.meta.values) {
    if (value is! String && value is! num && value is! bool) {
      return 'meta values must be strings, numbers or booleans';
    }
  }
  return null;
}
