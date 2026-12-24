import 'dart:io' show Platform;

/// The version of the operating system, from what Dart gives. On iOS and macOS that is a text
/// such as `Version 26.5 (Build 23F77)`, of which the number is the version. On Android it is
/// the ID of the system's build, which is not a version, so there is none.
String? osVersion() {
  try {
    final String given = Platform.operatingSystemVersion.trim();
    if (given.isEmpty || Platform.isAndroid) {
      return null;
    }
    if (Platform.isIOS || Platform.isMacOS) {
      final RegExpMatch? match = RegExp(
        r'Version\s+(\d+(?:\.\d+)*)',
      ).firstMatch(given);
      return match?.group(1) ?? given;
    }
    return given;
  } catch (_) {
    return null;
  }
}
