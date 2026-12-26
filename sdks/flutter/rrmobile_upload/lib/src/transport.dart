import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'addresses.dart';
import 'network.dart';
import 'outgoing.dart';
import 'timing.dart';
import 'upload_options.dart';

/// Writes a line to the platform's log. [error] may be null.
typedef UploaderLog = void Function(String message, Object? error);

/// Sends one recording's events: over a WebSocket while it is open and usable, otherwise by
/// POST from a queue in memory. The rules are in specs/api/uploader.md, Sending.
///
/// Everything runs on the root isolate. Nothing here waits for the network or throws.
class Transport {
  Transport({
    required this._network,
    required this.addresses,
    required this.options,
    required this.timing,
    required this.log,
    required this.onLoss,
    required this.onRoom,
  }) : _postWait = options.sendInterval;

  final Network _network;
  final Addresses addresses;
  final UploadOptions options;
  final Timing timing;
  final UploaderLog log;

  /// The queue is full and events are being dropped. Called in a microtask of its own.
  final void Function() onLoss;

  /// The queue has been sent after a loss. Called in a microtask of its own.
  final void Function() onRoom;

  final ListQueue<Outgoing> _queue = ListQueue<Outgoing>();
  int _queuedBytes = 0;

  SocketHandle? _socket;
  bool _open = false;

  /// The backend answered with an error. Nothing more goes over the socket until the app
  /// returns from the background (WebSocket, rule 5).
  bool _rejected = false;
  int _failures = 0;
  Timer? _reconnect;

  bool _posting = false;
  int _postWait;
  Timer? _look;

  bool _background = false;
  bool _closed = false;
  bool _dropping = false;

  /// [onRoom] was called for the current loss.
  bool _askedForRoom = false;

  late final SocketListener _listener = _Listener(this);

  /// The number of events in the queue. For tests.
  int get queueLength => _queue.length;

  void send(Outgoing item) {
    if (_closed) return;
    if (_dropping) {
      // Queue limit, rule 4: accepted again from the next meta event. Rule 3: a
      // recording-meta event is never dropped.
      if (item.isMeta) {
        _dropping = false;
      } else if (!item.isRecordingMeta) {
        return;
      }
    }
    if (_oversized(item)) {
      _postAlone(item);
      return;
    }
    if (_socket == null && !_background) _connect();
    if (_usable() && _drainToSocket() && _socket!.send(item.json)) return;
    if (_queue.isNotEmpty &&
        !item.isRecordingMeta &&
        _queuedBytes + item.bytes > options.maxQueueBytes) {
      // Queue limit, rules 1 and 2: this event and every one after it is dropped, once
      // reported. What the queue holds is kept.
      _dropping = true;
      _askedForRoom = false;
      scheduleMicrotask(onLoss);
      return;
    }
    _add(item);
    if (_look == null && !_posting) _lookIn(_postWait);
  }

  /// The app went to the background: send what waits and hold no socket (In the background,
  /// rules 1 to 3).
  void background() {
    if (_closed) return;
    _background = true;
    _reconnect?.cancel();
    _reconnect = null;
    if (_usable()) _drainToSocket();
    _dropSocket();
    _rejected = false;
    if (_queue.isNotEmpty && !_posting) {
      _look?.cancel();
      _look = null;
      _postNext();
    }
  }

  /// The app returned. The socket is opened by the next event (In the background, rule 4).
  void foreground() {
    _background = false;
  }

  /// Ends this transport. With [closing], that event is sent last and what the queue still
  /// holds is sent once (stop, rule 1). Without it the queue is thrown away: the recorder
  /// never emitted.
  void close(Outgoing? closing) {
    if (_closed) return;
    _closed = true;
    _look?.cancel();
    _look = null;
    _reconnect?.cancel();
    _reconnect = null;
    if (closing == null) {
      _queue.clear();
      _queuedBytes = 0;
    } else if (!(_usable() &&
        _drainToSocket() &&
        _socket!.send(closing.json))) {
      _add(closing);
    }
    _dropSocket();
    if (_queue.isNotEmpty && !_posting) _postNext();
  }

  bool _usable() => _open && !_rejected && _socket != null;

  /// An event this large never goes over the WebSocket (WebSocket, rule 6).
  bool _oversized(Outgoing item) => item.bytes > options.maxSocketMessageBytes;

  void _add(Outgoing item) {
    _queue.addLast(item);
    _queuedBytes += item.bytes;
  }

  /// Sends the queue over the socket, up to an event too large for it. True when the queue is
  /// empty afterwards.
  bool _drainToSocket() {
    final SocketHandle? socket = _socket;
    if (socket == null) return false;
    while (_queue.isNotEmpty) {
      final Outgoing item = _queue.first;
      if (_oversized(item) || !socket.send(item.json)) return false;
      _queue.removeFirst();
      _queuedBytes -= item.bytes;
    }
    _sent();
    return true;
  }

  /// The queue is empty because it was sent.
  void _sent() {
    if (_dropping && !_askedForRoom && !_closed) {
      _askedForRoom = true;
      scheduleMicrotask(onRoom);
    }
  }

  void _dropSocket() {
    _socket?.close();
    _socket = null;
    _open = false;
  }

  void _connect() {
    try {
      _socket = _network.connect(
        addresses.socket,
        redirects: options.allowedRedirects,
        listener: _listener,
      );
    } catch (error) {
      _socket = null;
      log('Could not open the WebSocket', error);
    }
  }

  void _lookIn(int wait) {
    _look = Timer(_duration(wait), _lookNow);
  }

  void _lookNow() {
    _look = null;
    if (_closed || _posting || _queue.isEmpty) return;
    if (_usable() && _drainToSocket()) return;
    _postNext();
  }

  /// Sends the front of the queue in one request, up to `maxRequestBytes`, and the rest in
  /// the requests after it (POST, rule 2).
  void _postNext() {
    final List<Outgoing> batch = <Outgoing>[];
    int size = 0;
    while (_queue.isNotEmpty) {
      final Outgoing item = _queue.first;
      final int separator = batch.isEmpty ? 0 : 1;
      if (batch.isNotEmpty &&
          size + separator + item.bytes > options.maxRequestBytes) {
        break;
      }
      batch.add(_queue.removeFirst());
      _queuedBytes -= item.bytes;
      size += separator + item.bytes;
    }
    if (batch.isEmpty) return;
    _posting = true;
    _post(batch.map((Outgoing item) => item.json).join('\n')).then((
      String? failure,
    ) {
      if (failure == null) {
        _posted();
      } else {
        _failed(batch, failure);
      }
    });
  }

  void _posted() {
    _posting = false;
    _postWait = options.sendInterval;
    if (_queue.isEmpty) {
      _sent();
    } else if (_closed || !(_usable() && _drainToSocket())) {
      _postNext();
    }
  }

  void _failed(List<Outgoing> batch, String failure) {
    _posting = false;
    log(
      _closed
          ? 'Could not send the last events'
          : 'Could not POST events; they will be sent again',
      failure,
    );
    // After stop there is one attempt only.
    if (_closed) return;
    batch.reversed.forEach(_putBack);
    _postWait = min(
      _postWait * 2,
      max(options.maxRetryInterval, options.sendInterval),
    );
    if (_look == null) _lookIn(_postWait);
  }

  void _putBack(Outgoing item) {
    _queue.addFirst(item);
    _queuedBytes += item.bytes;
  }

  /// An event too large for the socket: a request of its own, at once. When that fails it waits
  /// in the queue (WebSocket, rule 6).
  void _postAlone(Outgoing item) {
    _post(item.json).then((String? failure) {
      if (failure == null) return;
      log(
        _closed
            ? 'Could not send an oversized event'
            : 'Could not POST an oversized event; it will be sent again',
        failure,
      );
      if (_closed) return;
      _putBack(item);
      if (_look == null && !_posting) _lookIn(_postWait);
    });
  }

  /// Sends [body] and completes with null when it was accepted, or with what went wrong. A
  /// request with no answer within `requestTimeout` is given up (POST, rule 3).
  Future<String?> _post(String body) {
    final Completer<String?> done = Completer<String?>();
    final PendingPost pending;
    try {
      pending = _network.post(
        addresses.post,
        body: body,
        publicApiKey: options.publicApiKey,
        redirects: options.allowedRedirects,
      );
    } catch (error) {
      return Future<String?>.value('$error');
    }
    final Timer timeout = Timer(_duration(options.requestTimeout), () {
      if (done.isCompleted) return;
      pending.cancel();
      done.complete('No answer within ${options.requestTimeout} ms');
    });
    pending.status.then(
      (int status) {
        timeout.cancel();
        if (done.isCompleted) return;
        done.complete(
          status >= 200 && status < 300
              ? null
              : 'Bad response from POST: $status',
        );
      },
      onError: (Object error) {
        timeout.cancel();
        if (!done.isCompleted) done.complete('$error');
      },
    );
    return done.future;
  }

  void _opened(SocketHandle socket) {
    if (!identical(socket, _socket)) return;
    _open = true;
    _failures = 0;
    if (!_rejected) _drainToSocket();
  }

  void _message(SocketHandle socket, String text) {
    final Object? message;
    try {
      message = jsonDecode(text);
    } on FormatException {
      return;
    }
    if (message is! Map) return;
    final Object? type = message['type'];
    if (type == 'error' ||
        (type == 'upstream-result' && message['ok'] != true)) {
      // Only the start of what the backend said goes to the log.
      final String said = text.length > 200
          ? '${text.substring(0, 200)}…'
          : text;
      log(
        'The backend refused the WebSocket; sending by POST instead: $said',
        null,
      );
      if (identical(socket, _socket)) _rejected = true;
    }
  }

  /// The socket failed or the backend closed it. Opens it again after a wait that doubles
  /// (WebSocket, rule 4).
  void _lost(SocketHandle socket) {
    if (!identical(socket, _socket)) return;
    _socket = null;
    _open = false;
    if (_closed || _background) return;
    final int wait =
        timing.reconnectFirst << min(_failures, timing.reconnectDoublings);
    _failures++;
    _reconnect = Timer(Duration(milliseconds: wait), () {
      _reconnect = null;
      if (!_closed && !_background && _socket == null) _connect();
    });
    // What was waiting for the socket goes by POST in the meantime.
    if (_queue.isNotEmpty && _look == null && !_posting) _lookIn(_postWait);
  }
}

/// A browser's timer takes no longer time than this, and ends at once when given one.
Duration _duration(int milliseconds) =>
    Duration(milliseconds: min(milliseconds, 0x7fffffff));

class _Listener implements SocketListener {
  _Listener(this._transport);

  final Transport _transport;

  @override
  void onOpen(SocketHandle socket) => _transport._opened(socket);

  @override
  void onMessage(SocketHandle socket, String message) =>
      _transport._message(socket, message);

  @override
  void onLost(SocketHandle socket) => _transport._lost(socket);
}
