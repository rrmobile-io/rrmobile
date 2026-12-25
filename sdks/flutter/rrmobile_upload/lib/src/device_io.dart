import 'dart:io';

/// What the uploader reads from the system on Android, iOS, macOS, Windows and Linux.

/// No domain: Dart cannot ask for the app's ID without a plugin (specs/platforms/flutter.md,
/// Uploader, rule 5).
String? platformDomain() => null;

/// `dart:io` follows no redirect by itself, so `allowedRedirects` applies.
const bool platformFollowsRedirects = false;

/// The device's time zone as a name such as `Europe/Berlin`, from `TZ` or the link
/// `/etc/localtime` where the system has them, and otherwise the name Dart gives, such as
/// `CET`.
String? platformTimeZone() {
  try {
    final String? tz = Platform.environment['TZ'];
    if (tz != null && _isZoneName(tz)) {
      return tz.startsWith(':') ? tz.substring(1) : tz;
    }
  } catch (_) {
    // No environment to read.
  }
  try {
    final File link = File('/etc/localtime');
    if (link.existsSync()) {
      final String target = link.resolveSymbolicLinksSync();
      final int at = target.indexOf('zoneinfo/');
      if (at >= 0) {
        final String name = target.substring(at + 'zoneinfo/'.length);
        if (_isZoneName(name)) return name;
      }
    }
  } catch (_) {
    // The sandbox does not let the app read it.
  }
  final String name = DateTime.now().timeZoneName;
  return name.isEmpty ? null : name;
}

bool _isZoneName(String name) =>
    RegExp(r'^:?[A-Za-z_]+(/[A-Za-z0-9_+\-]+)+$').hasMatch(name) ||
    name == 'UTC';

/// Off the web the visitor is kept for the life of the process only (Uploader, rule 6).
String? readStoredVisitor() => null;

void storeVisitor(String visitor) {}
