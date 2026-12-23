# rrmobile_uploader

The uploader of the rrmobile Flutter SDK. It starts the recorder of `rrmobile_recorder`, gives the recording an ID, numbers its events and sends them to a backend with the rrweb Cloud protocol: over a WebSocket, and by POST when the socket is not open, from a queue in memory.

On Android and iOS it starts the native SDK's uploader, which records and sends, and every call below is a call of that uploader's ([feature spec 012](../../../specs/feature-specs/012-flutter-on-android-and-ios.md)). `UploaderOptions.emit` is not called there, and `getRecordingId` returns the empty string until the native uploader has answered the first call. An app whose native code started the uploader itself calls `RRMobile.attach()` of the recorder in Dart, and not `start`.

On macOS, Windows, Linux and the web it is Dart only. Off the web it uses `dart:io`; on the web it uses the browser's `WebSocket` and `fetch`. In Dart it depends on Flutter and the recorder and on nothing else.

Specs: [`specs/api/uploader.md`](../../../specs/api/uploader.md) for what it does, and the section "Uploader" of [`specs/platforms/flutter.md`](../../../specs/platforms/flutter.md) for how it looks in Dart.

## Use

```dart
import 'package:rrmobile_uploader/rrmobile_uploader.dart';

RRMobileUploader.start(
  UploaderOptions(
    serverUrl: 'https://replay.example.com/recordings/{recordingId}/events/ws',
    publicApiKey: 'public_key_...',
    meta: {'environment': 'production'},
    record: RecordOptions(includePii: true),
  ),
);

RRMobileUploader.addMeta({'plan': 'pro'});
RRMobileUploader.addAnnotation(const RRAnnotation.timelineMarker('Checkout started'));
final id = RRMobileUploader.getRecordingId();

RRMobileUploader.stop(resetRecordingId: false);
```

An app that uses the uploader does not call `RRMobile.record` itself. `RRMobile.setScreenName` and `RRMobile.takeFullSnapshot` stay calls of the recorder.

Dart cannot ask for the app's ID on every platform without a plugin, so the app gives it in `UploaderOptions.domain`; on the web it is the page's host. Off the web the visitor of the metadata lasts as long as the process, unless the app gives one in `UploaderOptions.visitor`. On the web it is kept in `localStorage`, and the browser follows redirects itself, so `allowedRedirects` applies only off the web.

No call throws. What goes wrong is reported to the record option `errorHandler`, and a request that failed is written with `debugPrint`, with the prefix `rrmobile`.

## Files

| File                                  | What it holds                                                                             |
| ------------------------------------- | ----------------------------------------------------------------------------------------- |
| `lib/rrmobile_uploader.dart`          | The public library: the uploader, its options and the recorder types a caller names       |
| `lib/src/rrmobile_uploader.dart`      | `RRMobileUploader`, the static API                                                        |
| `lib/src/uploader_options.dart`       | `UploaderOptions` and the type of its `emit`                                              |
| `lib/src/allowed_redirects.dart`      | `AllowedRedirects`                                                                        |
| `lib/src/uploader.dart`               | The recording ID, the numbering, the kept calls, the metadata and the session timeout     |
| `lib/src/transport.dart`              | The queue, the WebSocket and its new attempts, POST and its batches, the queue limit      |
| `lib/src/addresses.dart`              | The WebSocket and POST addresses made from `serverUrl`                                    |
| `lib/src/redirects.dart`              | Which redirects are followed and where the key goes                                       |
| `lib/src/network.dart`                | What the transport needs of the network, and the choice of the platform's network         |
| `lib/src/transport_io.dart`           | The network with `dart:io`: requests and the opening of a WebSocket, with their redirects |
| `lib/src/transport_web.dart`          | The network in a browser, with `fetch` and `WebSocket`                                    |
| `lib/src/sha1.dart`                   | SHA-1, to check the answer to the opening of a WebSocket                                  |
| `lib/src/environment.dart`            | What the metadata reads from Flutter: language, view size, visitor; and the UUIDs         |
| `lib/src/device_io.dart`              | The time zone, and no domain or stored visitor, off the web                               |
| `lib/src/device_web.dart`             | The page's host, the time zone and the visitor in `localStorage`, on the web              |
| `lib/src/recorder_port.dart`          | The recorder as the uploader uses it, so that tests can put a made-up one behind it       |
| `lib/src/rrmobile_recorder_port.dart` | The real recorder behind that port: `RRMobile`                                            |
| `lib/src/recorder_types.dart`         | The recorder types the uploader uses                                                      |
| `test/support/fakes.dart`             | A made-up recorder, network and environment for the tests                                 |
| `test/uploader_test.dart`             | The uploader's rules on a made-up clock                                                   |
| `test/addresses_test.dart`            | The addresses                                                                             |
| `test/redirects_test.dart`            | The redirect rules and SHA-1                                                              |
| `test/environment_test.dart`          | The metadata read from Flutter                                                            |
| `test/io_network_test.dart`           | POST, WebSocket and redirects against a backend on this machine, off the web only         |

## Tests

From this folder, with [FVM](https://fvm.app), which reads the Flutter version from [`../.fvmrc`](../.fvmrc):

```sh
fvm flutter pub get
fvm flutter analyze
fvm flutter test
```

`fvm flutter test --platform chrome` runs the tests that do not need `dart:io` in Chrome, which checks that the web network compiles.
