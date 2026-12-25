/// Where one recording's events go (specs/api/uploader.md, Addresses).
class Addresses {
  const Addresses._(this.socket, this.post, {required this.idInAddress});

  /// The WebSocket address: `ws` or `wss`, with `token` set to the key (Addresses, rule 2).
  final Uri socket;

  /// The POST address: without a `/ws` at the end of its path and without `token`
  /// (Addresses, rule 3).
  final Uri post;

  /// False when the recording ID travels as the query parameter `recordingId`, because
  /// `serverUrl` had no `{recordingId}` (Addresses, rule 1).
  final bool idInAddress;

  /// The addresses for [recordingId], or null when [serverUrl] is not an http, https, ws or
  /// wss URL with a host.
  static Addresses? of(
    String serverUrl,
    String recordingId,
    String publicApiKey,
  ) {
    String text = serverUrl.trim();
    final String lower = text.toLowerCase();
    if (lower.startsWith('ws://')) text = 'http://${text.substring(5)}';
    if (lower.startsWith('wss://')) text = 'https://${text.substring(6)}';
    text = text
        .replaceAll('{recordingId}', recordingId)
        .replaceAll(
          RegExp('%7BrecordingId%7D', caseSensitive: false),
          recordingId,
        );
    final bool idInAddress = text.contains(recordingId);
    Uri? url = Uri.tryParse(text);
    if (url == null || !url.hasScheme || url.host.isEmpty) return null;
    final String scheme = url.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    if (!idInAddress) url = _withQuery(url, 'recordingId', recordingId);

    String path = url.path;
    if (path.endsWith('/ws')) path = path.substring(0, path.length - 3);
    if (path.isEmpty) path = '/';
    final Uri post = _withQuery(url.replace(path: path), 'token', null);

    Uri socket = url.replace(scheme: scheme == 'https' ? 'wss' : 'ws');
    if (publicApiKey.isNotEmpty) {
      socket = _withQuery(socket, 'token', publicApiKey);
    }
    return Addresses._(socket, post, idInAddress: idInAddress);
  }

  /// [url] with the query parameter [name] set to [value], or taken away when [value] is null.
  static Uri _withQuery(Uri url, String name, String? value) {
    final Map<String, List<String>> query = <String, List<String>>{
      ...url.queryParametersAll,
    };
    if (value == null) {
      if (!query.containsKey(name)) return url;
      query.remove(name);
    } else {
      query[name] = <String>[value];
    }
    if (query.isNotEmpty) return url.replace(queryParameters: query);
    return Uri(
      scheme: url.scheme,
      userInfo: url.userInfo,
      host: url.host,
      port: url.hasPort ? url.port : null,
      path: url.path,
      fragment: url.hasFragment ? url.fragment : null,
    );
  }
}
