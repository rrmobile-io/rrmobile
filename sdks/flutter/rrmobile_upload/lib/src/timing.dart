import 'dart:math';

/// The waits of specs/api/uploader.md, Sending, that are not options. They are rrweb's; tests
/// use shorter times.
class Timing {
  Timing({
    this.leastWait = 1000,
    int? reconnectFirst,
    this.reconnectDoublings = 6,
    Random? random,
  }) : reconnectFirst =
           reconnectFirst ?? 500 + (random ?? Random()).nextInt(1001);

  /// The least a wait or a time limit among the options may be, in milliseconds.
  final int leastWait;

  /// The first wait, in milliseconds, before the WebSocket is opened again: between 500 and
  /// 1,500, chosen at random (WebSocket, rule 4).
  final int reconnectFirst;

  /// The wait doubles this many times at most: up to 64 times the first (WebSocket, rule 4).
  final int reconnectDoublings;
}
