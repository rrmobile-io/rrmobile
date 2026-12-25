import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'addresses.dart';
import 'allowed_redirects.dart';
import 'network.dart';

/// The numbers of specs/api/uploader.md, Sending. They are rrweb's; tests use shorter times.
class Timing {
  Timing({
    this.postEvery = 5000,
    this.postEveryMax = 60000,
    this.postTimeout = 30000,
    int? reconnectFirst,
    this.reconnectDoublings = 6,
    this.batchBytes = 65000,
    this.socketLimit = 1000000,
    Random? random,
  }) : reconnectFirst =
           reconnectFirst ?? 500 + (random ?? Random()).nextInt(1001);

  /// Milliseconds an event waits in the queue before the queue is looked at (POST, rule 1).
  final int postEvery;

  /// The longest wait, in milliseconds, after requests that failed (POST, rule 3).
  final int postEveryMax;

  /// A request that has no answer after this many milliseconds has failed (POST, rule 3).
  final int postTimeout;

  /// The first wait, in milliseconds, before the WebSocket is opened again: between 500 and
  /// 1,500, chosen at random (WebSocket, rule 4).
  final int reconnectFirst;

  /// The wait doubles this many times at most: up to 64 times the first (WebSocket, rule 4).
  final int reconnectDoublings;

  /// The most one request carries, unless a single event is larger (POST, rule 2).
  final int batchBytes;

  /// An event with more characters than this never goes over the WebSocket (WebSocket,
  /// rule 6).
  final int socketLimit;
}

/// One event on its way to the backend, already written as JSON.
class Outgoing {
  Outgoing(this.json, {this.isRecordingMeta = false, this.isMeta = false})
    : bytes = utf8Length(json);

  final String json;

  /// A `recording-meta` event. It is never dropped (Queue limit, rule 3).
  final bool isRecordingMeta;

  /// A meta event. A checkout starts with one, so sending can carry on from it after a gap
  /// (Queue limit, rule 4).
  final bool isMeta;

  /// The length of [json] in UTF-8.
  final int bytes;

  /// The number of bytes [text] takes in UTF-8, without encoding it.
  static int utf8Length(String text) {
    int count = 0;
    for (int i = 0; i < text.length; i++) {
      final int unit = text.codeUnitAt(i);
      if (unit < 0x80) {
        count += 1;
      } else if (unit < 0x800) {
        count += 2;
      } else if (unit >= 0xD800 &&
          unit <= 0xDBFF &&
          i + 1 < text.length &&
          (text.codeUnitAt(i + 1) & 0xFC00) == 0xDC00) {
        count += 4;
        i++;
      } else {
        count += 3;
      }
    }
    return count;
  }
}

/// Writes a line to the platform's log. [error] may be null.
typedef UploaderLog = void Function(String message, Object? error);

/// Sends one recording's events: over a WebSocket while it is open and usable, otherwise by
/// POST from a queue in memory. The rules are in specs/api/uploader.md, Sending.
///
/// Everything runs on the root isolate. Nothing here waits for the network or throws.
class Transport {
  Transport({
    required this._network,
    required this.redirects,
    required this.addresses,
    required this.publicApiKey,
    required this.maxQueueBytes,
    required this.timing,
    required this.log,
    required this.onLoss,
    required this.onRoom,
  }) : _postWait = timing.postEvery;

  final Network _network;
  final AllowedRedirects redirects;
  final Addresses addresses;
  final String publicApiKey;
  final int maxQueueBytes;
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
    if (item.json.length > timing.socketLimit) {
      _postAlone(item);
      return;
    }
    if (_socket == null && !_background) _connect();
    if (_usable() && _drainToSocket() && _socket!.send(item.json)) return;
    if (_queue.isNotEmpty &&
        !item.isRecordingMeta &&
        _queuedBytes + item.bytes > maxQueueBytes) {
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

  void _add(Outgoing item) {
    _queue.addLast(item);
    _queuedBytes += item.bytes;
  }

  /// Sends the queue over the socket. True when the queue is empty afterwards.
  bool _drainToSocket() {
    final SocketHandle? socket = _socket;
    if (socket == null) return false;
    while (_queue.isNotEmpty) {
      final Outgoing item = _queue.first;
      if (!socket.send(item.json)) return false;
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
        redirects: redirects,
        listener: _listener,
      );
    } catch (error) {
      _socket = null;
      log('Could not open the WebSocket', error);
    }
  }

  void _lookIn(int wait) {
    _look = Timer(Duration(milliseconds: wait), _lookNow);
  }

  void _lookNow() {
    _look = null;
    if (_closed || _posting || _queue.isEmpty) return;
    if (_usable() && _drainToSocket()) return;
    _postNext();
  }

  /// Sends the front of the queue in one request, up to [Timing.batchBytes], and the rest in
  /// the requests after it (POST, rule 2).
  void _postNext() {
    final List<Outgoing> batch = <Outgoing>[];
    int size = 0;
    while (_queue.isNotEmpty) {
      final Outgoing item = _queue.first;
      final int separator = batch.isEmpty ? 0 : 1;
      if (batch.isNotEmpty &&
          size + separator + item.bytes > timing.batchBytes) {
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
    _postWait = timing.postEvery;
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
    for (final Outgoing item in batch.reversed) {
      _queue.addFirst(item);
      _queuedBytes += item.bytes;
    }
    _postWait = min(_postWait * 2, timing.postEveryMax);
    if (_look == null) _lookIn(_postWait);
  }

  /// An event too large for the socket: one request, one attempt (WebSocket, rule 6).
  void _postAlone(Outgoing item) {
    _post(item.json).then((String? failure) {
      if (failure != null) log('Could not POST an oversized event', failure);
    });
  }

  /// Sends [body] and completes with null when it was accepted, or with what went wrong. A
  /// request with no answer within [Timing.postTimeout] is given up (POST, rule 3).
  Future<String?> _post(String body) {
    final Completer<String?> done = Completer<String?>();
    final PendingPost pending;
    try {
      pending = _network.post(
        addresses.post,
        body: body,
        publicApiKey: publicApiKey,
        redirects: redirects,
      );
    } catch (error) {
      return Future<String?>.value('$error');
    }
    final Timer timeout = Timer(Duration(milliseconds: timing.postTimeout), () {
      if (done.isCompleted) return;
      pending.cancel();
      done.complete('No answer within ${timing.postTimeout} ms');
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
