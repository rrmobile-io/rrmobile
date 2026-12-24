import 'dart:js_interop';

/// What the uploader reads from the browser.

/// The page's host (specs/platforms/flutter.md, Uploader, rule 5).
String? platformDomain() {
  try {
    final String host = _location.hostname;
    return host.isEmpty ? null : host;
  } catch (_) {
    return null;
  }
}

/// A browser follows redirects itself, so `allowedRedirects` other than `any` is not applied
/// (Uploader, rule 9).
const bool platformFollowsRedirects = true;

/// The time zone the browser reports, such as `Europe/Berlin`.
String? platformTimeZone() {
  try {
    final String? zone = _DateTimeFormat().resolvedOptions().timeZone;
    if (zone != null && zone.isNotEmpty) return zone;
  } catch (_) {
    // An old browser without Intl.
  }
  final String name = DateTime.now().timeZoneName;
  return name.isEmpty ? null : name;
}

/// The name the visitor is kept under in `localStorage` (Uploader, rule 6).
const String visitorStorageKey = 'rrmobile-uploader';

String? readStoredVisitor() {
  try {
    return _localStorage.getItem(visitorStorageKey);
  } catch (_) {
    // Storage is turned off for this page.
    return null;
  }
}

void storeVisitor(String visitor) {
  try {
    _localStorage.setItem(visitorStorageKey, visitor);
  } catch (_) {
    // Storage is full or turned off: the visitor lasts as long as the page.
  }
}

@JS('location')
external _Location get _location;

extension type _Location._(JSObject _) implements JSObject {
  external String get hostname;
}

@JS('localStorage')
external _Storage get _localStorage;

extension type _Storage._(JSObject _) implements JSObject {
  external String? getItem(String key);

  external void setItem(String key, String value);
}

@JS('Intl.DateTimeFormat')
extension type _DateTimeFormat._(JSObject _) implements JSObject {
  external factory _DateTimeFormat();

  external _ResolvedOptions resolvedOptions();
}

extension type _ResolvedOptions._(JSObject _) implements JSObject {
  external String? get timeZone;
}
