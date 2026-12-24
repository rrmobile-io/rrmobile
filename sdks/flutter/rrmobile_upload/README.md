# rrmobile_upload

The uploader of the [rrmobile](https://www.rrmobile.io) Flutter SDK. It starts the recorder of [`rrmobile_record`](https://pub.dev/packages/rrmobile_record), gives the recording an ID, numbers its events and sends them to a backend with the rrweb Cloud protocol: over a WebSocket, and by POST when the socket is not open, from a queue in memory.

On Android and iOS it starts the native SDK's uploader, which records and sends, and every call below is a call of that uploader's. `UploadOptions.emit` is not called there, and `getRecordingId` returns the empty string until the native uploader has answered the first call. An app whose native code started the uploader itself calls `RRMobile.attach()` of the recorder in Dart, and not `start`.

On macOS, Windows, Linux and the web it is Dart only. Off the web it uses `dart:io`; on the web it uses the browser's `WebSocket` and `fetch`. In Dart it depends on Flutter and the recorder and on nothing else.

What it sends, and when, is on the [Uploader](https://www.rrmobile.io/docs/api/uploader) page of the rrmobile docs.

## Set up the app

```sh
flutter pub add rrmobile_record rrmobile_upload
```

An Android app compiles against Android 37.1, and an iOS app targets iOS 17: the page of [`rrmobile_record`](https://pub.dev/packages/rrmobile_record) says how.

## Use

```dart
import 'package:rrmobile_upload/rrmobile_upload.dart';

RRMobileUpload.start(
  UploadOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
    meta: {'environment': 'production'},
    record: RecordOptions(includePii: true),
  ),
);

RRMobileUpload.addMeta({'plan': 'pro'});
RRMobileUpload.addAnnotation(const RRAnnotation.timelineMarker('Checkout started'));
final id = RRMobileUpload.getRecordingId();

RRMobileUpload.stop(resetRecordingId: false);
```

An app that uses the uploader does not call `RRMobile.record` itself. `RRMobile.setScreenName` and `RRMobile.takeFullSnapshot` stay calls of the recorder.

Dart cannot ask for the app's ID on every platform without a plugin, so the app gives it in `UploadOptions.domain`; on the web it is the page's host. Off the web the visitor of the metadata lasts as long as the process, unless the app gives one in `UploadOptions.visitor`. On the web it is kept in `localStorage`, and the browser follows redirects itself, so `allowedRedirects` applies only off the web.

No call throws. What goes wrong is reported to the record option `errorHandler`, and a request that failed is written with `debugPrint`, with the prefix `rrmobile`.

## Source

The package is developed in the [rrmobile repository](https://github.com/rrmobile-io/rrmobile/tree/main/sdks/flutter), under the MIT license. Report a problem in its [issues](https://github.com/rrmobile-io/rrmobile/issues).
