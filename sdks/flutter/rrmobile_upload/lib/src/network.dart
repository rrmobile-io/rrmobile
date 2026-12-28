import 'allowed_redirects.dart';
import 'transport_io.dart'
    if (dart.library.js_interop) 'transport_web.dart'
    as platform;

/// The requests and sockets the uploader uses: `dart:io` on Android, iOS, macOS, Windows and
/// Linux, the browser's `fetch` and `WebSocket` on the web (specs/platforms/flutter.md,
/// Uploader, rule 4). Tests put a made-up network behind it.
///
/// No method throws, and no callback is called before the method that set it up has returned.
abstract interface class Network {
  /// Whether [post] can compress what it sends. It cannot on the web.
  bool get canCompress;

  /// Sends [body] as ndjson, with gzip when [compressed], to [address], with `Authorization: Bearer <publicApiKey>` for the
  /// scheme, host and port of [address] only. Follows redirects as [redirects] says.
  PendingPost post(
    Uri address, {
    required String body,
    required bool compressed,
    required String publicApiKey,
    required AllowedRedirects redirects,
  });

  /// Opens a WebSocket to [address], a `ws` or `wss` URL. Follows redirects of the opening as
  /// [redirects] says.
  SocketHandle connect(
    Uri address, {
    required AllowedRedirects redirects,
    required SocketListener listener,
  });
}

/// A request on its way.
abstract interface class PendingPost {
  /// The status of the last answer. A redirect that was not followed is its own status. An
  /// error when there was no answer.
  Future<int> get status;

  /// Gives the request up. [status] may then never complete.
  void cancel();
}

/// One WebSocket, from its opening to its end.
abstract interface class SocketHandle {
  /// Hands [message] to the open socket. False when it is not open.
  bool send(String message);

  /// Closes an open socket after what it was handed, or gives up one that is opening. The
  /// listener hears nothing more of it.
  void close();
}

/// What a [SocketHandle] tells. Each call names the handle, so that a late call of a socket
/// that was already replaced can be told apart.
abstract interface class SocketListener {
  void onOpen(SocketHandle socket);

  /// A text message from the backend. Binary messages are not passed on.
  void onMessage(SocketHandle socket, String message);

  /// The socket could not open, failed, or was closed by the backend. Called once.
  void onLost(SocketHandle socket);
}

/// The network of the platform the app runs on.
Network createNetwork() => platform.createNetwork();
