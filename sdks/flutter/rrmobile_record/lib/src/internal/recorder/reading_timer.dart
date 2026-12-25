import 'dart:async';

import 'package:flutter/scheduler.dart';

/// Says when the screen is read: after a frame that Flutter drew, or when something asks for it,
/// and not more often than `sampling.mutation`. It never has a frame drawn.
class ReadingTimer {
  ReadingTimer({
    required this.interval,
    required this._now,
    required this._atOnce,
    required this._read,
  });

  /// The least time between two readings, in milliseconds.
  final int interval;
  final int Function() _now;

  /// True while a reading does not wait for [interval]: before the first events, and when a full
  /// snapshot is wanted.
  final bool Function() _atOnce;
  final void Function() _read;

  bool _ended = false;
  bool _armed = false;
  int _lastReadAt = 0;
  Timer? _later;

  /// The screen was read, at [now].
  void readAt(int now) => _lastReadAt = now;

  /// Reads in [milliseconds], and not before.
  void readIn(int milliseconds) {
    _later?.cancel();
    _later = Timer(Duration(milliseconds: milliseconds), _idle);
  }

  /// Reads again after [interval], unless a reading is on its way already.
  void readAgain() {
    _later ??= Timer(Duration(milliseconds: interval), _idle);
  }

  void end() {
    _ended = true;
    _later?.cancel();
  }

  /// Waits for the end of the next frame Flutter draws. Asking does not make Flutter draw one.
  void arm() {
    if (_armed || _ended) {
      return;
    }
    _armed = true;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      _armed = false;
      if (_ended) {
        return;
      }
      arm();
      _afterFrame();
    });
  }

  /// A frame was handed to the engine: read it now, or when `sampling.mutation` has passed
  /// (specs/platforms/flutter.md, How the UI is observed, rules 1 and 2).
  void _afterFrame() {
    final int wait = _lastReadAt + interval - _now();
    if (wait <= 0 || _atOnce()) {
      _later?.cancel();
      _later = null;
      _read();
    } else {
      _later ??= Timer(Duration(milliseconds: wait), _idle);
    }
  }

  /// Reads now, whatever [interval] says.
  void readNow() {
    if (_ended) {
      return;
    }
    _later?.cancel();
    _later = null;
    _read();
  }

  /// Asks for a reading although no frame was drawn: at the start, and when something the
  /// reading waits for is there.
  void request() {
    if (_ended) {
      return;
    }
    _later?.cancel();
    _later = Timer(Duration.zero, _idle);
  }

  /// Reads between two frames, when Flutter has nothing left to build, lay out or paint. With
  /// a frame on its way the reading waits for it.
  void _idle() {
    _later = null;
    if (_ended) {
      return;
    }
    final SchedulerBinding scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.idle ||
        scheduler.hasScheduledFrame) {
      return;
    }
    final int wait = _lastReadAt + interval - _now();
    if (wait > 0 && !_atOnce()) {
      // Not more often than `sampling.mutation`, whoever asks.
      _later = Timer(Duration(milliseconds: wait), _idle);
      return;
    }
    _read();
  }
}
