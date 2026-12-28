import 'dart:async';
import 'dart:js_interop';

import 'allowed_redirects.dart';
import 'network.dart';

/// The network on the web, through the browser's `fetch` and `WebSocket`.
Network createNetwork() => WebNetwork();

/// Requests with `fetch` and sockets with `WebSocket`. The browser follows redirects itself
/// and keeps the key to the origin that was asked (specs/platforms/flutter.md, Uploader,
/// rule 9). `credentials: 'omit'` sends and stores no cookie (specs/api/uploader.md,
/// Redirects and cookies, rule 5).
class WebNetwork implements Network {
  // A page may send the header to another site only when that site allows it (specs/api/uploader.md,
  // Compressed requests, rule 7).
  @override
  bool get canCompress => false;

  @override
  PendingPost post(
    Uri address, {
    required String body,
    required bool compressed,
    required String publicApiKey,
    required AllowedRedirects redirects,
  }) {
    final _WebPost pending = _WebPost();
    try {
      final _AbortController controller = _AbortController();
      pending.controller = controller;
      final JSObject headers =
          <String, String>{
                'Content-Type': 'application/x-ndjson',
                'Authorization': 'Bearer $publicApiKey',
              }.jsify()!
              as JSObject;
      pending.status = _fetch(
        address.toString(),
        _RequestInit(
          method: 'POST',
          headers: headers,
          body: body,
          credentials: 'omit',
          redirect: 'follow',
          signal: controller.signal,
        ),
      ).toDart.then((_Response response) => response.status);
    } catch (error) {
      pending.status = Future<int>.error(error);
    }
    return pending;
  }

  @override
  SocketHandle connect(
    Uri address, {
    required AllowedRedirects redirects,
    required SocketListener listener,
  }) {
    final _WebSocketHandle handle = _WebSocketHandle(listener);
    try {
      final _BrowserWebSocket socket = _BrowserWebSocket(address.toString());
      handle.socket = socket;
      socket
        ..onopen = ((JSAny? _) => handle.opened()).toJS
        ..onmessage = ((_MessageEvent event) => handle.message(event.data)).toJS
        ..onclose = ((JSAny? _) => handle.lost()).toJS
        ..onerror = ((JSAny? _) => handle.lost()).toJS;
    } catch (_) {
      // A URL the browser refuses: the socket is lost, after this call has returned.
      scheduleMicrotask(handle.lost);
    }
    return handle;
  }
}

class _WebPost implements PendingPost {
  @override
  late final Future<int> status;

  _AbortController? controller;

  @override
  void cancel() {
    try {
      controller?.abort();
    } catch (_) {
      // Nothing to give up.
    }
  }
}

class _WebSocketHandle implements SocketHandle {
  _WebSocketHandle(this._listener);

  final SocketListener _listener;
  _BrowserWebSocket? socket;
  bool _ended = false;

  void opened() {
    if (!_ended) _listener.onOpen(this);
  }

  void message(JSAny? data) {
    if (_ended || data == null || !data.isA<JSString>()) return;
    _listener.onMessage(this, (data as JSString).toDart);
  }

  void lost() {
    if (_ended) return;
    _ended = true;
    _detach();
    _listener.onLost(this);
  }

  @override
  bool send(String message) {
    final _BrowserWebSocket? socket = this.socket;
    if (_ended || socket == null || socket.readyState != 1) return false;
    try {
      socket.send(message);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void close() {
    if (_ended) return;
    _ended = true;
    final _BrowserWebSocket? socket = _detach();
    try {
      socket?.close(1000);
    } catch (_) {
      // Already closed.
    }
  }

  _BrowserWebSocket? _detach() {
    final _BrowserWebSocket? socket = this.socket;
    if (socket != null) {
      socket
        ..onopen = null
        ..onmessage = null
        ..onclose = null
        ..onerror = null;
    }
    return socket;
  }
}

@JS('fetch')
external JSPromise<_Response> _fetch(String url, _RequestInit init);

extension type _RequestInit._(JSObject _) implements JSObject {
  external factory _RequestInit({
    String method,
    JSObject headers,
    String body,
    String credentials,
    String redirect,
    JSObject signal,
  });
}

extension type _Response._(JSObject _) implements JSObject {
  external int get status;
}

@JS('AbortController')
extension type _AbortController._(JSObject _) implements JSObject {
  external factory _AbortController();

  external JSObject get signal;

  external void abort();
}

@JS('WebSocket')
extension type _BrowserWebSocket._(JSObject _) implements JSObject {
  external factory _BrowserWebSocket(String url);

  external int get readyState;

  external void send(String data);

  external void close([int code]);

  external set onopen(JSFunction? handler);

  external set onmessage(JSFunction? handler);

  external set onclose(JSFunction? handler);

  external set onerror(JSFunction? handler);
}

extension type _MessageEvent._(JSObject _) implements JSObject {
  external JSAny? get data;
}
