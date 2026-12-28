import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'allowed_redirects.dart';
import 'network.dart';
import 'redirects.dart';
import 'sha1.dart';

/// The longest frame the uploader reads from the backend's WebSocket.
const int _mostFrameBytes = 64 * 1024;

/// How long the opening of the WebSocket may take.
const Duration _openingLimit = Duration(seconds: 30);

/// The network on Android, iOS, macOS, Windows and Linux, through `dart:io`.
Network createNetwork() => IoNetwork();

/// Requests and WebSockets with `dart:io`. It follows redirects itself, so that
/// `allowedRedirects` and the rule about the key hold (specs/api/uploader.md, Redirects and
/// cookies). `HttpClient` keeps no cookies, and the uploader sets none (rule 5).
class IoNetwork implements Network {
  IoNetwork([HttpClient? client]) : _given = client;

  final HttpClient? _given;
  HttpClient? _made;

  /// Made when first used, so an app that never sends pays for nothing.
  HttpClient get _client => _given ?? (_made ??= HttpClient());

  @override
  bool get canCompress => true;

  @override
  PendingPost post(
    Uri address, {
    required String body,
    required bool compressed,
    required String publicApiKey,
    required AllowedRedirects redirects,
  }) {
    final _IoPost pending = _IoPost();
    pending.status = _send(
      pending,
      address,
      body,
      compressed,
      publicApiKey,
      redirects,
    );
    return pending;
  }

  Future<int> _send(
    _IoPost pending,
    Uri address,
    String text,
    bool compressed,
    String publicApiKey,
    AllowedRedirects redirects,
  ) async {
    final List<int> body = compressed ? await _packed(text) : utf8.encode(text);
    Uri target = address;
    String method = 'POST';
    for (int followed = 0; ; followed++) {
      if (pending.cancelled) throw StateError('Cancelled');
      final HttpClientRequest request = await _client.openUrl(method, target);
      pending.request = request;
      if (pending.cancelled) {
        request.abort();
        throw StateError('Cancelled');
      }
      request.followRedirects = false;
      if (carriesKey(asked: address, target: target)) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $publicApiKey',
        );
      }
      if (method == 'POST') {
        request.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/x-ndjson',
        );
        if (compressed) {
          request.headers.set(HttpHeaders.contentEncodingHeader, 'gzip');
        }
        request.contentLength = body.length;
        request.add(body);
      }
      final HttpClientResponse response = await request.close();
      await response.drain<void>();
      final int status = response.statusCode;
      if (!redirectCodes.contains(status) || followed >= mostRedirects) {
        return status;
      }
      final Uri? next = followRedirect(
        from: target,
        location: response.headers.value(HttpHeaders.locationHeader),
        allowed: redirects,
      );
      if (next == null) return status;
      method = methodAfterRedirect(method, status);
      target = next;
    }
  }

  /// [text] with gzip, made in an isolate of its own: this one draws the app.
  static Future<List<int>> _packed(String text) =>
      Isolate.run(() => gzip.encode(utf8.encode(text)));

  @override
  SocketHandle connect(
    Uri address, {
    required AllowedRedirects redirects,
    required SocketListener listener,
  }) {
    final _IoSocket socket = _IoSocket(listener);
    // A backend that never answers the opening is given up on, so that the socket is tried
    // again later; without a limit it would stay half open for good.
    _open(socket, address, redirects)
        .timeout(
          _openingLimit,
          onTimeout: () {
            socket.request?.abort();
            throw TimeoutException('The WebSocket did not open');
          },
        )
        .then(
          (WebSocket webSocket) => socket.opened(webSocket),
          onError: (Object _) => socket.lost(),
        );
    return socket;
  }

  /// Opens a WebSocket by hand, so that its redirects can be followed as [redirects] says:
  /// `WebSocket.connect` follows every one.
  Future<WebSocket> _open(
    _IoSocket socket,
    Uri address,
    AllowedRedirects redirects,
  ) async {
    Uri target = address.replace(
      scheme: address.scheme == 'wss' ? 'https' : 'http',
    );
    for (int followed = 0; ; followed++) {
      if (socket.cancelled) throw StateError('Cancelled');
      final String nonce = base64Encode(_randomBytes(16));
      final HttpClientRequest request = await _client.openUrl('GET', target);
      socket.request = request;
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.connectionHeader, 'Upgrade')
        ..set(HttpHeaders.upgradeHeader, 'websocket')
        ..set('Sec-WebSocket-Key', nonce)
        ..set('Sec-WebSocket-Version', '13')
        ..set(HttpHeaders.cacheControlHeader, 'no-cache');
      final HttpClientResponse response = await request.close();
      final int status = response.statusCode;
      if (status == HttpStatus.switchingProtocols) {
        if (!_accepted(response, nonce)) {
          (await response.detachSocket()).destroy();
          throw const WebSocketException(
            'The backend did not accept the WebSocket',
          );
        }
        final Socket raw = await response.detachSocket();
        // The backend only ever sends short messages: a frame longer than this closes the
        // socket, so a backend gone wrong cannot fill the app's memory with one.
        return WebSocket.fromUpgradedSocket(
          raw,
          serverSide: false,
          maxPayloadLength: _mostFrameBytes,
        );
      }
      // The connection of an opening that was not upgraded is not used again: the backend
      // may close it.
      (await response.detachSocket()).destroy();
      final Uri? next =
          redirectCodes.contains(status) && followed < mostRedirects
          ? followRedirect(
              from: target,
              location: response.headers.value(HttpHeaders.locationHeader),
              allowed: redirects,
            )
          : null;
      if (next == null) {
        throw WebSocketException('The WebSocket was not opened', status);
      }
      target = next;
    }
  }

  static bool _accepted(HttpClientResponse response, String nonce) {
    final List<String>? connection =
        response.headers[HttpHeaders.connectionHeader];
    final String? upgrade = response.headers.value(HttpHeaders.upgradeHeader);
    final String? accept = response.headers.value('Sec-WebSocket-Accept');
    if (connection == null ||
        !connection.any(
          (String value) => value.toLowerCase().contains('upgrade'),
        ) ||
        upgrade?.toLowerCase() != 'websocket' ||
        accept == null) {
      return false;
    }
    return accept == base64Encode(sha1(ascii.encode('$nonce$_guid')));
  }

  static const String _guid = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11';

  static Uint8List _randomBytes(int count) {
    Random random;
    try {
      random = Random.secure();
    } on UnsupportedError {
      random = Random();
    }
    return Uint8List.fromList(
      List<int>.generate(count, (_) => random.nextInt(256)),
    );
  }
}

class _IoPost implements PendingPost {
  @override
  late final Future<int> status;

  HttpClientRequest? request;
  bool cancelled = false;

  @override
  void cancel() {
    cancelled = true;
    request?.abort();
  }
}

class _IoSocket implements SocketHandle {
  _IoSocket(this._listener);

  final SocketListener _listener;
  WebSocket? _webSocket;
  HttpClientRequest? request;
  bool cancelled = false;
  bool _ended = false;

  void opened(WebSocket webSocket) {
    if (cancelled) {
      webSocket.close(1000).ignore();
      return;
    }
    _webSocket = webSocket;
    webSocket.listen(
      (Object? data) {
        if (data is String && !cancelled) _listener.onMessage(this, data);
      },
      onDone: lost,
      onError: (Object _) => lost(),
      cancelOnError: true,
    );
    _listener.onOpen(this);
  }

  void lost() {
    if (_ended || cancelled) return;
    _ended = true;
    _listener.onLost(this);
  }

  @override
  bool send(String message) {
    final WebSocket? webSocket = _webSocket;
    if (cancelled ||
        webSocket == null ||
        webSocket.readyState != WebSocket.open) {
      return false;
    }
    try {
      webSocket.add(message);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void close() {
    if (cancelled) return;
    cancelled = true;
    final WebSocket? webSocket = _webSocket;
    if (webSocket == null) {
      request?.abort();
    } else {
      webSocket.close(1000).ignore();
    }
  }
}
