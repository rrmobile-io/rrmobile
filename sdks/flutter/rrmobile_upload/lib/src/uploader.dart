import 'dart:collection';
import 'dart:convert';

import 'addresses.dart';
import 'allowed_redirects.dart';
import 'checked_options.dart';
import 'environment.dart';
import 'events.dart';
import 'network.dart';
import 'options_problem.dart';
import 'outgoing.dart';
import 'poster.dart';
import 'recorder_port.dart';
import 'recorder_types.dart';
import 'recording_metadata.dart';
import 'timing.dart';
import 'transport.dart';
import 'upload_options.dart';

/// One `start`, until the `stop` that ends it.
class _Run {
  _Run(this.options, this.compression);

  final UploadOptions options;
  final Compression compression;
  late Transport transport;
  late RREvent recordingMeta;
  void Function()? stopRecorder;

  /// The recorder emitted an event to the current recording.
  bool emitted = false;

  /// The recorder emitted its first full snapshot.
  bool ready = false;
  int? backgroundedAt;
}

typedef _Numbered = ({RREvent event, bool isCheckout, int? sequenceId});

/// Wraps the recorder: owns the recording ID, numbers the events and hands them to a
/// [Transport]. The rules are in specs/api/uploader.md.
///
/// Everything runs on the root isolate, so nothing here needs a lock. No method throws.
class Uploader {
  Uploader({
    required this._recorder,
    required this._network,
    required this._environment,
    Timing? timing,
    int Function()? now,
    UploaderLog? log,
    String Function()? newRecordingId,
  }) : _timing = timing ?? Timing(),
       _now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
       _log = log ?? ((String message, Object? error) {}),
       _newRecordingId = newRecordingId ?? randomUuid;

  /// The most calls that are kept before the recording is ready. The oldest goes first
  /// (Before the recording starts, rule 4).
  static const int mostWaiting = 1000;

  final RecorderPort _recorder;
  final Network Function() _network;
  final UploaderEnvironment _environment;
  final Timing _timing;
  final int Function() _now;
  final UploaderLog _log;
  final String Function() _newRecordingId;

  Network? _madeNetwork;
  String? _recordingId;
  int _nextSequenceId = 0;
  _Run? _run;

  /// Custom events and annotations added before the recorder's first full snapshot.
  final ListQueue<RREvent> _waiting = ListQueue<RREvent>();

  /// True from the app's `stop` until the next `start`. A call made then is not kept
  /// (Before the recording starts, rule 5).
  bool _stopped = false;

  /// For tests: the transport of the current recording.
  Transport? get transport => _run?.transport;

  /// For tests: the number of calls that are kept.
  int get waitingCount => _waiting.length;

  void start(UploadOptions options) {
    final String? problem = problemWith(options);
    if (problem != null) {
      _report(options, RRMobileError(problem));
      return;
    }
    // start, rule 2.
    _stop(resetRecordingId: false, keepWaiting: true);
    final _Run run = _Run(
      checkedOptions(
        options,
        leastWait: _timing.leastWait,
        report: (Object error) => _report(options, error),
      ),
      Compression(
        wanted: options.compressRequests,
        report: (Object error) => _report(options, error),
      ),
    );
    if (!_open(run, _now())) {
      _report(
        options,
        RRMobileError(
          'serverUrl is not an http, https, ws or wss URL: ${options.serverUrl}',
        ),
      );
      return;
    }
    _run = run;
    _stopped = false;
    if (_environment.followsRedirectsItself &&
        options.allowedRedirects != AllowedRedirects.any) {
      _report(
        options,
        const RRMobileError(
          'allowedRedirects is not applied on the web: the browser follows redirects itself',
        ),
      );
    }
    final void Function() stopRecorder;
    try {
      stopRecorder = _recorder.record(
        options.record,
        (RREvent event, bool isCheckout) => _emitted(run, event, isCheckout),
      );
    } catch (error) {
      _report(options, RRMobileError('The recorder did not start', error));
      if (identical(_run, run)) {
        _run = null;
        run.transport.close(null);
      }
      return;
    }
    if (identical(_run, run)) {
      run.stopRecorder = stopRecorder;
    } else {
      // stop was called while the recorder was starting.
      _guarded(options, stopRecorder);
    }
  }

  void stop({required bool resetRecordingId}) {
    _stop(resetRecordingId: resetRecordingId, keepWaiting: false);
    _stopped = true;
  }

  void _stop({required bool resetRecordingId, required bool keepWaiting}) {
    // stop, rule 4.
    if (!keepWaiting) _waiting.clear();
    final _Run? run = _run;
    _run = null;
    if (run != null) {
      final void Function()? stopRecorder = run.stopRecorder;
      if (stopRecorder != null) _guarded(run.options, stopRecorder);
      final String tag = resetRecordingId
          ? 'close-permanent'
          : 'close-temporary';
      run.transport.close(
        run.emitted
            ? _outgoing(
                run,
                customEvent(tag, const <String, Object>{}, _now()),
                _number(),
              )
            : null,
      );
    }
    // stop, rule 5: stop(true) forgets the ID even when nothing was started.
    if (resetRecordingId) _forget();
  }

  String getRecordingId() => _currentRecordingId();

  void addCustomEvent(String tag, Object? payload) {
    final _Run? run = _run;
    if (run == null || !run.ready) {
      _keep(customEvent(tag, copyOf(payload), _now()));
      return;
    }
    _guarded(run.options, () => _recorder.addCustomEvent(tag, payload));
  }

  void addAnnotation(RRAnnotation annotation) {
    final _Run? run = _run;
    if (run == null || !run.ready) {
      final Map<String, Object?> data = <String, Object?>{
        'type': annotation.type,
      };
      final String? text = annotation.text;
      if (annotation.type == 'timelineMarker') {
        // A timeline marker with no text is ignored, as the recorder ignores it.
        if (text == null || text.isEmpty) return;
        data['text'] = text;
      } else if (text != null) {
        data['text'] = text;
      }
      _keep(RREvent(type: annotationEvent, data: data, timestamp: _now()));
      return;
    }
    _guarded(run.options, () => _recorder.addAnnotation(annotation));
  }

  /// Keeps a call made before the recording is ready (Before the recording starts, rules 2
  /// to 5).
  void _keep(RREvent event) {
    if (_stopped) return;
    while (_waiting.length >= mostWaiting) {
      _waiting.removeFirst();
    }
    _waiting.addLast(event);
  }

  /// The recorder's emit. Called for one event at a time, in order.
  void _emitted(_Run run, RREvent event, bool isCheckout) {
    if (!identical(_run, run)) return;
    final List<_Numbered> out = <_Numbered>[];
    final String? state = lifecycleOf(event);
    if (state == 'background') run.backgroundedAt = event.timestamp;
    if (state == 'foreground') {
      final int? since = run.backgroundedAt;
      run.backgroundedAt = null;
      if (since != null &&
          event.timestamp - since > run.options.sessionTimeout) {
        // Recording ID, rule 4: the old recording ended when the app left. A new one starts
        // with this event.
        run.transport.close(
          run.emitted
              ? _outgoing(
                  run,
                  customEvent(
                    'close-permanent',
                    const <String, Object>{},
                    since,
                  ),
                  _number(),
                )
              : null,
        );
        _forget();
        if (!_open(run, event.timestamp)) return;
      }
      run.transport.foreground();
    }

    out.add(_send(run, event, isCheckout));
    if (state == 'background') run.transport.background();

    if (event.type == fullSnapshotEvent && !run.ready) {
      // Before the recording starts, rule 3.
      run.ready = true;
      for (final RREvent kept in _waiting) {
        out.add(_send(run, kept, false));
      }
      _waiting.clear();
    }

    final UploaderEmit? emit = run.options.emit;
    if (emit == null) return;
    for (final _Numbered item in out) {
      _guarded(
        run.options,
        () => emit(item.event, item.isCheckout, item.sequenceId),
      );
    }
  }

  _Numbered _send(_Run run, RREvent event, bool isCheckout) {
    if (!run.emitted) {
      // Metadata is the first thing a backend sees of a recording, and nothing is sent before
      // the recorder emits.
      run.emitted = true;
      // Which events follow is known once the recorder emits: on the web they are rrweb's
      // where the page has what that takes (feature spec 016, rule 64).
      final Object? payload = run.recordingMeta.data['payload'];
      if (payload is Map<String, Object?>) {
        // Last, whatever the meta option holds.
        payload.remove('eventFormat');
        payload['eventFormat'] = _recorder.eventFormat;
      }
      final Outgoing? meta = _outgoing(run, run.recordingMeta, null);
      if (meta != null) run.transport.send(meta);
    }
    // Numbering, rules 1 to 3.
    final int? sequenceId = isRecordingMeta(event) ? null : _number();
    final Outgoing? item = _outgoing(run, event, sequenceId);
    if (item != null) run.transport.send(item);
    return (event: event, isCheckout: isCheckout, sequenceId: sequenceId);
  }

  /// Gives [run] a transport for the current recording ID and makes its metadata. False when
  /// `serverUrl` is not a URL.
  bool _open(_Run run, int timestamp) {
    final UploadOptions options = run.options;
    final String id = _currentRecordingId();
    final Addresses? addresses = Addresses.of(
      options.serverUrl,
      id,
      options.publicApiKey,
    );
    if (addresses == null) return false;
    run.transport = Transport(
      network: _madeNetwork ??= _network(),
      addresses: addresses,
      compression: run.compression,
      options: options,
      timing: _timing,
      log: _log,
      onLoss: () => _report(
        options,
        RRMobileError(
          'The upload queue holds ${options.maxQueueBytes} bytes. Events are dropped until it '
          'has been sent.',
        ),
      ),
      onRoom: () => _guarded(options, _recorder.takeFullSnapshot),
    );
    run.emitted = false;
    run.recordingMeta = customEvent(
      'recording-meta',
      recordingMetadata(
        options,
        addresses,
        id,
        _environment,
        (Object error) => _report(options, error),
      ),
      timestamp,
    );
    return true;
  }

  String _currentRecordingId() => _recordingId ??= _newRecordingId();

  void _forget() {
    _recordingId = null;
    _nextSequenceId = 0;
  }

  int _number() => _nextSequenceId++;

  /// [event] as JSON with its `sequenceId`, or null when it cannot be written as JSON.
  Outgoing? _outgoing(_Run run, RREvent event, int? sequenceId) {
    try {
      final Map<String, Object?> json = event.toJson();
      if (sequenceId != null) json['sequenceId'] = sequenceId;
      return Outgoing(
        jsonEncode(json),
        isRecordingMeta: isRecordingMeta(event),
        isMeta: event.type == metaEvent,
      );
    } catch (error) {
      _report(
        run.options,
        RRMobileError('An event could not be written as JSON', error),
      );
      return null;
    }
  }

  void _guarded(UploadOptions options, void Function() call) {
    try {
      call();
    } catch (error) {
      _report(options, error);
    }
  }

  void _report(UploadOptions options, Object error) {
    try {
      final RecordErrorHandler? handler = options.record.errorHandler;
      if (handler != null) {
        handler(error);
      } else {
        _log('uploader', error);
      }
    } catch (_) {
      // An error handler that throws must not reach the app.
    }
  }
}
