import 'package:flutter/foundation.dart';

import 'allowed_redirects.dart';
import 'recorder_types.dart';
import 'upload_settings.dart';

/// Also receives every event of the recorder, after the uploader has numbered it.
/// [sequenceId] is the event's place in the recording, and null for a `recording-meta` event
/// (specs/platforms/flutter.md, Uploader, rule 2).
typedef UploaderEmit =
    void Function(RREvent event, bool isCheckout, int? sequenceId);

/// The options of `RRMobileUpload.start`, as specs/api/uploader.md, Options, defines them.
///
/// The record options are a [RecordOptions] in [record], so `includePii` and `errorHandler`
/// are set there (specs/platforms/flutter.md, Uploader, rule 1). `errorHandler` also receives
/// the uploader's own errors.
@immutable
class UploadOptions {
  const UploadOptions({
    required this.serverUrl,
    required this.publicApiKey,
    this.meta = const <String, Object>{},
    this.sessionTimeout = 1800000,
    this.maxQueueBytes = 10000000,
    this.sendInterval = 5000,
    this.maxRetryInterval = 60000,
    this.requestTimeout = 30000,
    this.maxRequestBytes = 65000,
    this.maxSocketMessageBytes = 1000000,
    this.compressRequests = false,
    this.allowedRedirects = AllowedRedirects.any,
    this.record = const RecordOptions(),
    this.emit,
    this.domain,
    this.visitor,
  });

  /// [base] with the options that [settings] hold, which an app can load from somewhere and so
  /// change without a release: the text of a JSON object, or a map, with the names and values of
  /// specs/api/uploader.md, and the record options under `record`. What the settings do not hold
  /// stays as it is in [base]. [serverUrl], [publicApiKey] and options that are code are set in
  /// [base] only. It never throws: a setting that cannot be used is left out and reported to the
  /// `errorHandler` of the record options.
  ///
  /// Do not share patterns between platforms, in `maskTextPatterns` or in a selector. Dart reads them for
  /// Flutter's own screens, and Android and iOS read them again for native content, each with an engine of
  /// its own, so one that works on one can fail on another, or match something else. Load settings with
  /// patterns for each platform, by `defaultTargetPlatform`, and test them there.
  static UploadOptions from(Object settings, UploadOptions base) =>
      uploadSettings(settings, base);

  /// Where events are sent, such as `https://host/recordings/{recordingId}/events/ws`.
  /// `{recordingId}` is replaced by the recording ID; without it the ID goes in the query
  /// parameter `recordingId` (specs/api/uploader.md, Addresses).
  final String serverUrl;

  /// The backend's public, write-only key. Sent with every request.
  final String publicApiKey;

  /// Added to the recording's metadata when a recording starts. Values are strings, numbers
  /// and booleans.
  final Map<String, Object> meta;

  /// Milliseconds in the background after which the app's return starts a new recording.
  final int sessionTimeout;

  /// The most the queue of unsent events may hold, in bytes of JSON.
  final int maxQueueBytes;

  /// Milliseconds an event waits when it is sent by POST. Several events go in one request.
  final int sendInterval;

  /// The longest wait, in milliseconds, between requests that fail. The wait starts at
  /// [sendInterval] and doubles. It is never shorter than [sendInterval].
  final int maxRetryInterval;

  /// A request with no answer after this many milliseconds has failed, and is sent again.
  final int requestTimeout;

  /// The most bytes of events in one request. A larger event has a request of its own.
  final int maxRequestBytes;

  /// An event with more bytes than this goes by POST, and never over the WebSocket.
  final int maxSocketMessageBytes;

  /// Compresses the requests sent by POST with gzip. Turn it on when your backend reads them. Not
  /// used on the web.
  final bool compressRequests;

  /// Which redirects are followed. On the web only [AllowedRedirects.any] applies.
  final AllowedRedirects allowedRedirects;

  /// The recorder's options, passed to it unchanged.
  final RecordOptions record;

  /// Also receives every event of the recorder, numbered. The uploader's own events do not
  /// reach it (specs/api/uploader.md, Events the uploader adds, rule 2).
  final UploaderEmit? emit;

  /// The app's ID for the recording's metadata, such as its application ID. Left out of the
  /// metadata when null, except on the web, where it is the page's host
  /// (specs/platforms/flutter.md, Uploader, rule 5).
  final String? domain;

  /// The visitor for the recording's metadata, sent with `includePii` only. When null the
  /// uploader makes one that lasts as long as the process, or on the web as long as the
  /// browser keeps `localStorage` (specs/platforms/flutter.md, Uploader, rule 6).
  final String? visitor;

  static const Object _unset = Object();

  /// These options with some properties changed. Pass null to clear [emit], [domain] or
  /// [visitor].
  UploadOptions copyWith({
    String? serverUrl,
    String? publicApiKey,
    Map<String, Object>? meta,
    int? sessionTimeout,
    int? maxQueueBytes,
    int? sendInterval,
    int? maxRetryInterval,
    int? requestTimeout,
    int? maxRequestBytes,
    int? maxSocketMessageBytes,
    bool? compressRequests,
    AllowedRedirects? allowedRedirects,
    RecordOptions? record,
    Object? emit = _unset,
    Object? domain = _unset,
    Object? visitor = _unset,
  }) {
    return UploadOptions(
      serverUrl: serverUrl ?? this.serverUrl,
      publicApiKey: publicApiKey ?? this.publicApiKey,
      meta: meta ?? this.meta,
      sessionTimeout: sessionTimeout ?? this.sessionTimeout,
      maxQueueBytes: maxQueueBytes ?? this.maxQueueBytes,
      sendInterval: sendInterval ?? this.sendInterval,
      maxRetryInterval: maxRetryInterval ?? this.maxRetryInterval,
      requestTimeout: requestTimeout ?? this.requestTimeout,
      maxRequestBytes: maxRequestBytes ?? this.maxRequestBytes,
      maxSocketMessageBytes:
          maxSocketMessageBytes ?? this.maxSocketMessageBytes,
      compressRequests: compressRequests ?? this.compressRequests,
      allowedRedirects: allowedRedirects ?? this.allowedRedirects,
      record: record ?? this.record,
      emit: identical(emit, _unset) ? this.emit : emit as UploaderEmit?,
      domain: identical(domain, _unset) ? this.domain : domain as String?,
      visitor: identical(visitor, _unset) ? this.visitor : visitor as String?,
    );
  }
}
