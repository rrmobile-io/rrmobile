import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rrmobile_record/guest.dart';
import 'package:rrmobile_record/rrmobile_record.dart'
    show InputKind, InputSampling, Sampling, TouchInteraction;

import 'recorder_types.dart';
import 'upload_options.dart';

/// The uploader where the native SDK owns the recording, on Android and iOS (feature spec 012,
/// rule 6):
/// `start` starts the native uploader, which starts the native recorder, and the Flutter
/// recorder joins it as its guest. Nothing is sent from Dart.
///
/// Every call returns at once, and the calls reach the native side in the order they were
/// made.
class HostUploader with WidgetsBindingObserver {
  HostUploader(this._log) {
    // The recording may be one that native code started, or starts later (rule 7).
    RRMobileGuest.onRecording = () => _call('getRecordingId');
    _call('getRecordingId');
  }

  static const MethodChannel _channel = MethodChannel(
    'io.rrmobile.uploader/control',
  );

  final void Function(String message, Object? error) _log;

  /// The recording's ID as the native side last told it, and the empty string before (rule 7).
  String _recordingId = '';
  RecordErrorHandler? _errorHandler;
  bool _listening = false;
  bool _warnedEmit = false;
  bool _asking = false;

  void _report(Object error) {
    final RecordErrorHandler? handler = _errorHandler;
    if (handler == null) {
      _log('uploader', error);
      return;
    }
    try {
      handler(error);
    } catch (_) {
      // An error handler that throws must not reach the app.
    }
  }

  void start(UploadOptions options) {
    _errorHandler = options.record.errorHandler;
    if (options.emit != null && !_warnedEmit) {
      // The events are made and sent by the native SDK, and none comes back to Dart (rule 47).
      _warnedEmit = true;
      _report(
        const RRMobileError(
          'UploadOptions.emit is not called on Android and iOS: the native SDK makes and sends the events',
        ),
      );
    }
    if (!_listening) {
      _listening = true;
      _channel.setMethodCallHandler(_called);
      try {
        WidgetsBinding.instance.addObserver(this);
      } catch (_) {
        // Called before runApp: the ID is asked for again after each call all the same.
      }
    }
    // The guest joins first, so the recording's first full snapshot waits for the Flutter
    // screen and holds it.
    if (!RRMobileGuest.join(options.record)) {
      return;
    }
    _call('start', _encode(options), true);
  }

  void stop({required bool resetRecordingId}) {
    _call('stop', resetRecordingId);
    RRMobileGuest.leave();
  }

  /// While Dart has not been told an ID, as when native code started the recording and Dart
  /// only attached, this also asks the native side for it, so a later call has it.
  String getRecordingId() {
    if (_recordingId.isEmpty && !_asking) {
      _asking = true;
      _call('getRecordingId');
    }
    return _recordingId;
  }

  void addCustomEvent(String tag, Object? payload) =>
      _call('addCustomEvent', <Object?>[tag, payload]);

  void addAnnotation(RRAnnotation annotation) => _call(
    'addAnnotation',
    <String, Object?>{'type': annotation.type, 'text': annotation.text},
  );

  void addMeta(Map<String, Object> payload) => _call('addMeta', payload);

  void addPageviewMeta(Map<String, Object> payload) =>
      _call('addPageviewMeta', payload);

  /// The native uploader begins a new recording when the app comes back after the session
  /// timeout: its ID is asked for again then.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Timer(const Duration(seconds: 1), () => _call('getRecordingId'));
    }
  }

  Future<Object?> _called(MethodCall call) async {
    if (call.method == 'error') {
      // An error of the native SDK's, after it happened (rule 27).
      _report(RRMobileError('${call.arguments}'));
    }
    return null;
  }

  /// Every answer is the recording's ID.
  void _call(String method, [Object? arguments, bool missing = false]) {
    try {
      unawaited(
        _channel
            .invokeMethod<Object?>(method, arguments)
            .then<void>(
              (Object? answer) {
                _asking = false;
                if (answer is String) {
                  _recordingId = answer;
                }
              },
              onError: (Object error) {
                _asking = false;
                if (missing) {
                  // The app's build left the native SDK out (feature spec 012, Errors).
                  RRMobileGuest.leave();
                  _report(
                    RRMobileError('the native uploader did not start', error),
                  );
                }
              },
            ),
      );
    } catch (error) {
      _report(error);
    }
  }

  /// The options that are data (rule 29). The ones that are Dart functions stay in Dart.
  static Map<String, Object?> _encode(UploadOptions options) {
    final RecordOptions record = options.record;
    Object? matcher(Object value) =>
        value is RegExp ? _expression(value) : '$value';
    final Sampling sampling = record.sampling;
    return <String, Object?>{
      'serverUrl': options.serverUrl,
      'publicApiKey': options.publicApiKey,
      'meta': options.meta,
      'sessionTimeout': options.sessionTimeout,
      'maxQueueBytes': options.maxQueueBytes,
      'sendInterval': options.sendInterval,
      'maxRetryInterval': options.maxRetryInterval,
      'requestTimeout': options.requestTimeout,
      'maxRequestBytes': options.maxRequestBytes,
      'maxSocketMessageBytes': options.maxSocketMessageBytes,
      'compressRequests': options.compressRequests,
      'allowedRedirects': options.allowedRedirects.name,
      'record': <String, Object?>{
        'checkoutEveryNth': record.checkoutEveryNth,
        'checkoutEveryNms': record.checkoutEveryNms,
        'maskAllInputs': record.maskAllInputs,
        'maskInputOptions': <String, bool>{
          for (final MapEntry<InputKind, bool> entry
              in record.maskInputOptions.entries)
            entry.key.key: entry.value,
        },
        'maskTextKeywords': record.maskTextKeywords,
        'maskTextPatterns': record.maskTextPatterns?.map(_expression).toList(),
        'blockSelector': record.blockSelector.map(matcher).toList(),
        'ignoreSelector': record.ignoreSelector.map(matcher).toList(),
        'maskTextSelector': record.maskTextSelector.map(matcher).toList(),
        'includePii': record.includePii,
        'sampling': <String, Object?>{
          'touchMove': sampling.touchMove,
          'touchMoveCallback': sampling.touchMoveCallback,
          'touchInteraction': sampling.touchInteraction,
          'touchInteractions': <int, bool>{
            for (final MapEntry<TouchInteraction, bool> entry
                in sampling.touchInteractions.entries)
              entry.key.number: entry.value,
          },
          'scroll': sampling.scroll,
          'input': sampling.input == InputSampling.last ? 'last' : 'all',
          'mutation': sampling.mutation,
        },
        'inlineIconSize': record.inlineIconSize,
        'maxInlineIconLength': record.maxInlineIconLength,
        'maxDrawingLength': record.maxDrawingLength,
        'appVersion': record.appVersion,
        'appBuild': record.appBuild,
      },
    };
  }

  static Map<String, Object?> _expression(RegExp expression) =>
      <String, Object?>{
        'pattern': expression.pattern,
        'caseSensitive': expression.isCaseSensitive,
        'multiLine': expression.isMultiLine,
        'dotAll': expression.isDotAll,
      };
}
