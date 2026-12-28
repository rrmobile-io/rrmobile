import 'dart:async';
import 'dart:math';

import 'addresses.dart';
import 'network.dart';
import 'outgoing.dart';
import 'recorder_types.dart';
import 'upload_options.dart';

/// Whether requests are compressed, from one `start` to the next (specs/api/uploader.md,
/// Compressed requests). [report] is called once, when the backend turns out not to read them.
class Compression {
  Compression({required bool wanted, required this.report}) : _on = wanted;

  final void Function(Object error) report;
  bool _on;

  /// A shorter body is sent as it is.
  static const int leastBytes = 1024;

  bool applies(int bytes) => _on && bytes >= leastBytes;

  /// The backend answered a compressed request with [status]. True when it is to be sent again
  /// uncompressed.
  bool refused(int status) {
    // Bad Request and Unsupported Media Type.
    if (status != 400 && status != 415) return false;
    if (_on) {
      _on = false;
      report(
        RRMobileError(
          'The backend answered a compressed request with $status. Requests are sent uncompressed.',
        ),
      );
    }
    return true;
  }
}

/// Sends the requests of one recording.
class Poster {
  Poster({
    required this._network,
    required this.addresses,
    required this.options,
    required this.compression,
  });

  final Network _network;
  final Addresses addresses;
  final UploadOptions options;
  final Compression compression;

  /// Sends [events] in one request and completes with null when they were accepted, or with what
  /// went wrong. A request with no answer within `requestTimeout` is given up (POST, rule 3).
  Future<String?> send(List<Outgoing> events) async {
    final String body = events.map((Outgoing item) => item.json).join('\n');
    final int bytes = events.fold(
      events.length - 1,
      (int sum, Outgoing item) => sum + item.bytes,
    );
    try {
      final bool compressed =
          _network.canCompress && compression.applies(bytes);
      int status = await _status(body, compressed: compressed);
      if (compressed && compression.refused(status)) {
        // A backend that does not read gzip gets the same events again at once.
        status = await _status(body, compressed: false);
      }
      return status >= 200 && status < 300
          ? null
          : 'Bad response from POST: $status';
    } catch (error) {
      return '$error';
    }
  }

  Future<int> _status(String body, {required bool compressed}) {
    final PendingPost pending = _network.post(
      addresses.post,
      body: body,
      compressed: compressed,
      publicApiKey: options.publicApiKey,
      redirects: options.allowedRedirects,
    );
    return pending.status.timeout(
      timerDuration(options.requestTimeout),
      onTimeout: () {
        pending.cancel();
        throw TimeoutException('No answer within ${options.requestTimeout} ms');
      },
    );
  }
}

/// A browser's timer takes no longer time than this, and ends at once when given one.
Duration timerDuration(int milliseconds) =>
    Duration(milliseconds: min(milliseconds, 0x7fffffff));
