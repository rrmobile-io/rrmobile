import 'dart:collection' show ListQueue;

import '../../event.dart';
import '../../options.dart';

class _Outgoing {
  _Outgoing(this.event, this.isCheckout);

  final RREvent event;
  final bool isCheckout;
}

/// The events of a recording on their way to `emit`, in order.
class Outbox {
  Outbox(this._plugins, this._emit, this._report);

  final List<RecordPlugin> _plugins;
  final void Function(RREvent event, bool isCheckout) _emit;
  final void Function(Object error) _report;

  final ListQueue<_Outgoing> _queue = ListQueue<_Outgoing>();

  bool _delivering = false;
  bool _closed = false;

  void add(RREvent event, bool isCheckout) {
    _queue.add(_Outgoing(event, isCheckout));
  }

  /// Delivers what [add] queued, one event at a time. Every event passes each plugin's event
  /// processor, in order, and then goes to emit (specs/api/plugins.md, Event processor, rule 1).
  /// A processor or an emit that throws is reported and the pipeline carries on
  /// (specs/api/plugins.md, Errors; specs/api/recorder.md, Emit, rule 8).
  void deliver() {
    if (_delivering) {
      return;
    }
    _delivering = true;
    try {
      while (_queue.isNotEmpty && !_closed) {
        final _Outgoing next = _queue.removeFirst();
        RREvent event = next.event;
        for (final RecordPlugin plugin in _plugins) {
          final RREvent Function(RREvent)? processor = plugin.eventProcessor;
          if (processor == null) {
            continue;
          }
          try {
            event = processor(event);
          } catch (error) {
            // A failed event processor is skipped for this event.
            _safeReport(error);
          }
        }
        try {
          _emit(event, next.isCheckout);
        } catch (error) {
          _safeReport(error);
        }
      }
    } finally {
      _delivering = false;
    }
  }

  /// Nothing is delivered after this, also not what is still waiting.
  void close() {
    _closed = true;
    _queue.clear();
  }

  void _safeReport(Object error) {
    try {
      _report(error);
    } catch (_) {
      // The recorder never throws into the app.
    }
  }
}
