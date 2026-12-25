import 'dart:math';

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
