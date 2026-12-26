import 'package:flutter/foundation.dart';

/// One script the web needs, named by its address and its integrity hash, as the `scriptUrl`
/// and `scriptIntegrity` of a web view are (`specs/feature-specs/016-flutter-on-the-web.md`,
/// rule 39).
@immutable
class WebScript {
  const WebScript({required this.url, required this.integrity});

  final String url;

  /// The script's hash, such as `sha384-…`. The browser loads nothing else from [url].
  final String integrity;
}

/// The scripts a recording on the web needs that are not the package's own: rrweb's recorder
/// and the converter. One that is left out comes from the page, where the app added it, or
/// else from the package's default address for it at an open CDN, loaded with its hash.
@immutable
class WebScripts {
  const WebScripts({this.rrweb, this.converter});

  /// rrweb's recorder, as a script that sets `rrweb` or `rrwebRecord` on the page.
  final WebScript? rrweb;

  /// The converter, as a script that sets `rrmobileConverter` on the page: an object with the
  /// converter's `Converter` and `rrwebIdOf`.
  final WebScript? converter;
}

/// The options of a recorded web view, as `specs/api/web-views.md` defines them.
@immutable
class WebViewOptions {
  const WebViewOptions({
    required this.allowedOrigins,
    this.scriptUrl,
    this.scriptIntegrity,
    this.keepDataUrls = false,
  });

  /// The origins whose pages are recorded, such as `https://help.example.com`.
  final List<String> allowedOrigins;

  /// Where the page loads rrweb's recorder from. Set together with [scriptIntegrity].
  final String? scriptUrl;
  final String? scriptIntegrity;
  final bool keepDataUrls;

  @override
  bool operator ==(Object other) =>
      other is WebViewOptions &&
      listEquals(other.allowedOrigins, allowedOrigins) &&
      other.scriptUrl == scriptUrl &&
      other.scriptIntegrity == scriptIntegrity &&
      other.keepDataUrls == keepDataUrls;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(allowedOrigins),
    scriptUrl,
    scriptIntegrity,
    keepDataUrls,
  );
}
