import 'dart:collection';
import 'dart:convert';

import 'package:rrmobile_record/rrmobile_record.dart' show RRMobile;

import 'addresses.dart';
import 'allowed_redirects.dart';
import 'environment.dart';
import 'network.dart';
import 'recorder_port.dart';
import 'recorder_types.dart';
import 'transport.dart';
import 'upload_options.dart';

/// The uploader's version, sent as `recordVersion` (specs/api/uploader.md, Recording
/// metadata). The recorder and the uploader share one version (specs/platforms/flutter.md,
/// Name and package, rule 2).
const String uploaderVersion = RRMobile.version;

/// One `start`, until the `stop` that ends it.
class _Run {
  _Run(this.options);

  final UploadOptions options;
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

  static const int _fullSnapshot = 2;
  static const int _metaEvent = 4;
  static const int _customEvent = 5;
  static const int _pluginEvent = 6;
  static const int _annotationEvent = 8;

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
    final String? problem = _problem(options);
    if (problem != null) {
      _report(options, RRMobileError(problem));
      return;
    }
    // start, rule 2.
    _stop(resetRecordingId: false, keepWaiting: true);
    final _Run run = _Run(options);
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
                _custom(tag, const <String, Object>{}, _now()),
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
      _keep(_custom(tag, _copy(payload), _now()));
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
      _keep(RREvent(type: _annotationEvent, data: data, timestamp: _now()));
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
    final String? state = _lifecycle(event);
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
                  _custom('close-permanent', const <String, Object>{}, since),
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

    if (event.type == _fullSnapshot && !run.ready) {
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
    final int? sequenceId = _isRecordingMeta(event) ? null : _number();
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
      redirects: options.allowedRedirects,
      addresses: addresses,
      publicApiKey: options.publicApiKey,
      maxQueueBytes: options.maxQueueBytes,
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
    run.recordingMeta = _custom(
      'recording-meta',
      _metadata(options, addresses, id),
      timestamp,
    );
    return true;
  }

  /// The recording's metadata, in the order of specs/api/uploader.md, Recording metadata.
  Map<String, Object?> _metadata(
    UploadOptions options,
    Addresses addresses,
    String id,
  ) {
    final bool includePii = options.record.includePii;
    final Map<String, Object?> payload = <String, Object?>{};
    final String? domain =
        options.domain ?? _read(options, () => _environment.defaultDomain);
    if (domain != null) payload['domain'] = domain;
    payload['includePii'] = includePii;
    if (!addresses.idInAddress) payload['recordingId'] = id;
    if (includePii) {
      // Recording metadata, rule 2: without includePii the visitor is neither made nor read.
      final String? visitor =
          options.visitor ?? _read(options, _environment.visitor);
      if (visitor != null) payload['visitor'] = visitor;
      final String? timeZone = _read(options, _environment.timeZone);
      if (timeZone != null) payload['timezone'] = timeZone;
    }
    final String? language = _read(options, _environment.language);
    if (language != null) payload['language'] = language;
    if (includePii) {
      final ScreenSize? screen = _read(options, _environment.screen);
      if (screen != null) {
        payload['screenWidth'] = screen.width;
        payload['screenHeight'] = screen.height;
        payload['devicePixelRatio'] = screen.devicePixelRatio;
      }
    }
    // A later entry replaces an earlier one with the same name.
    payload.addAll(options.meta);
    payload.remove('recordVersion');
    payload['recordVersion'] = uploaderVersion;
    return payload;
  }

  T? _read<T>(UploadOptions options, T? Function() read) {
    try {
      return read();
    } catch (error) {
      _report(
        options,
        RRMobileError('Could not read the recording metadata', error),
      );
      return null;
    }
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
        isRecordingMeta: _isRecordingMeta(event),
        isMeta: event.type == _metaEvent,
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

  static RREvent _custom(String tag, Object? payload, int timestamp) => RREvent(
    type: _customEvent,
    data: <String, Object?>{'tag': tag, 'payload': payload},
    timestamp: timestamp,
  );

  static bool _isRecordingMeta(RREvent event) =>
      event.type == _customEvent && event.data['tag'] == 'recording-meta';

  /// `background` or `foreground` for one of the recorder's lifecycle events
  /// (specs/api/uploader.md, Recording ID, rule 5).
  static String? _lifecycle(RREvent event) {
    if (event.type != _pluginEvent ||
        event.data['plugin'] != 'rrmobile/lifecycle@1') {
      return null;
    }
    final Object? payload = event.data['payload'];
    if (payload is! Map) return null;
    final Object? state = payload['state'];
    return state is String ? state : null;
  }

  /// A payload as it is now, so a later change by the app does not reach an event that is
  /// still waiting (Before the recording starts, rule 2).
  static Object? _copy(Object? value) {
    if (value is Map) {
      return <String, Object?>{
        for (final MapEntry<Object?, Object?> entry in value.entries)
          '${entry.key}': _copy(entry.value),
      };
    }
    if (value is Iterable) {
      return <Object?>[for (final Object? item in value) _copy(item)];
    }
    return value;
  }

  /// What is wrong with [options], or null.
  static String? _problem(UploadOptions options) {
    if (options.sessionTimeout < 0) {
      return 'sessionTimeout must be 0 or more, but is ${options.sessionTimeout}';
    }
    if (options.maxQueueBytes <= 0) {
      return 'maxQueueBytes must be more than 0, but is ${options.maxQueueBytes}';
    }
    for (final Object value in options.meta.values) {
      if (value is! String && value is! num && value is! bool) {
        return 'meta values must be strings, numbers or booleans';
      }
    }
    return null;
  }
}
