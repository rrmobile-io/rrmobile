# Flutter SDK

Reads Flutter's own UI, in Dart, the same way on Android, iOS, macOS, Windows, Linux and the web. Flutter draws its UI itself and uses no native views for it, so this SDK reads the screen itself: it asks Flutter to paint the screen into a recorder of its own, which writes down what is painted and draws nothing ([decision 0033](../../specs/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it.md)). It captures no screenshots.

Specs: [`specs/platforms/flutter.md`](../../specs/platforms/flutter.md) for the Dart API and the platform's rules, [feature spec 011](../../specs/feature-specs/011-flutter-screens.md) for how a screen is read, and [feature spec 012](../../specs/feature-specs/012-flutter-on-android-and-ios.md) for Android and iOS, where the native SDK owns the recording and this SDK is its guest.

## Packages

| Package                                        | What it is                                                                                          |
| ---------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| [`rrmobile_record`](rrmobile_record/README.md) | The recorder: `RRMobile.record`, the options, the marker widgets and `RRScreenObserver`             |
| [`rrmobile_upload`](rrmobile_upload/README.md) | The uploader: starts the recorder and sends the recording to a backend. Brings the recorder with it |

Each folder has its package's name, and must keep it. pub.dev has no scopes, so the packages cannot be `record` and `upload`. And Flutter builds a plugin whose folder is named otherwise from a copy in the app's build folder, on iOS, where the plugin's `Package.swift` no longer finds the iOS SDK of this repo.

Each package's `README.md` is its page on pub.dev: it is written for people who use the package, so its links are full addresses, to published pages only, and it names no decision and no feature spec. The repo check holds it to that. What is about this repo is on this page. The `example/main.dart` of each is the Example tab of that page: one file and not an app, since the example app is `apps/flutter`.

Both are Dart, and depend on Flutter and on nothing else in Dart. On Android each is also a Flutter plugin with a small Kotlin side, which depends on the Android SDK of this repo, `io.rrmobile.android:record` and `:upload`. For an app whose Android code has screens drawn with Jetpack Compose, the recorder also adds `io.rrmobile.android:record-compose`, the Android SDK's reader of Compose, when the app sets `rrmobile.compose=true` in `android/gradle.properties`. Flutter 3.44 and later; they are built and tested here with the Flutter version in `.fvmrc`, through [FVM](https://fvm.app).

## Use

```dart
import 'package:rrmobile_record/rrmobile_record.dart';

final stop = RRMobile.record(
  emit: (event, isCheckout) => queue.add(event),
  options: RecordOptions(errorHandler: (error) => debugPrint('replay: $error')),
);

RRMobile.setScreenName('Checkout');
stop();
```

On Android and iOS the native SDK owns the recording ([feature spec 012](../../specs/feature-specs/012-flutter-on-android-and-ios.md)): `RRMobileUpload.start` in Dart starts the native uploader and recorder, and the Flutter screen joins their recording. An app that started the native SDK itself, in Kotlin or Swift, joins from Dart:

```dart
final leave = RRMobile.attach(
  options: AttachOptions(maskTextFn: (text, view) => '*' * text.length),
);
```

`RRMobile.record` with a Dart `emit` stays a recording made wholly in Dart, of Flutter's own UI.

Starting in native code, as the example app does, begins the recording before any Dart code runs:

```kotlin
// Android, in Application.onCreate
RRMobileUpload.start(this, UploadOptions(serverUrl = url, publicApiKey = key))
```

```swift
// iOS, in application(_:didFinishLaunchingWithOptions:)
RRMobileUpload.start(UploadOptions(serverUrl: url, publicApiKey: key))
```

Such a recording's meta event says `platform: android` or `ios`, and one that Dart started says `flutter`. Until Dart has called `attach`, the Flutter screen is a placeholder labelled `flutter`.

The markers are widgets: `RRBlock`, `RRMask`, `RRUnmask` and `RRIgnore`, each around one child. `RRIdentifier` names a widget for the selectors, as a string `Key` and a `Semantics` identifier do.

## Build and test

In each package's folder:

```sh
fvm flutter pub get
fvm flutter analyze
fvm flutter test
```

The uploader's tests also run in a browser: `fvm flutter test --platform chrome`.

The recorder has a script for the web, `rrmobile_record/assets/rrmobile_flutter.js`: the rrweb record plugin through which a Flutter screen enters rrweb's recording. A page loads it with one tag, so it is one file, built from the parts in `rrmobile_record/script/`: plain JavaScript that `build.mjs` puts together as it is. Change a part, never the built file, and build it again before you commit; its tests fail when that was forgotten. They run in Node 24 or later, from the repo root, against the converter's source:

```sh
node sdks/flutter/rrmobile_record/script/build.mjs
node --test sdks/flutter/rrmobile_record/test/script/plugin.test.mjs
```

Each package commits its `pubspec.lock`, which holds only the versions of what its tests need: neither package depends on anything but Flutter. CI gets them with `flutter pub get --enforce-lockfile`, so a version changes only when the lock file does.

The example app, [`apps/flutter`](../../apps/flutter/README.md), uses both packages by local path and sends its recordings to the [collector service](../../apps/collector-service/README.md).

## Lint and format

`dart format` lays the Dart code out, with its defaults, and `flutter analyze` finds what is likely wrong in it, with the rules of [`flutter_lints`](https://pub.dev/packages/flutter_lints), the standard set for Flutter. CI runs both. In each package's folder, after `fvm flutter pub get`:

```sh
fvm dart format lib test example
fvm flutter analyze
```

`fvm dart format --output=none --set-exit-if-changed lib test example` only checks the layout, as CI does. What a package adds to the rules is in its `analysis_options.yaml`: stricter types. The recorder's script for the web is not checked yet.

The Kotlin and Swift code of the packages is checked with the tools of the [Android](../android/README.md#lint-and-format) and the [iOS SDK](../ios/README.md#lint-and-format), with the same rules: ktlint and detekt, and swift-format. The packages build only inside an app, so ktlint and detekt run from a small Gradle build in `.agents/skills/repo-check/kotlin`, which also checks the React Native SDK. From the repo root:

```sh
sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintFormat
sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintCheck detekt
xcrun swift-format format --in-place --recursive --parallel sdks/flutter
xcrun swift-format lint --strict --recursive --parallel sdks/flutter
```

Of each two commands the first lays the code out and the second checks it, as the workflows `native-kotlin` and `native-swift` do. What detekt found when it was added is listed in `detekt-baseline.xml` in that folder, and does not fail. Do not add to the list: fix what a change brings, or suppress it in the code with `@Suppress("RuleName")` and a reason. After fixing something that is listed, take it out with the task `detektBaseline`, and check that the list only got shorter. A function on the list may not grow either, as in the [Android SDK](../android/README.md#lint-and-format).

## Release

A release is a tag `flutter-v<version>` on `main`, for both packages at once. pub.dev takes each version once, has no staging and never takes a version back, so a mistake is fixed by the next version.

1. Release the native SDKs the packages pin, if they are not out: `rrmobileAndroidVersion` in each `android/build.gradle.kts` and `rrmobileIOSVersion` in each `Package.swift`.
2. Change the version with `pnpm release:version flutter <version>`, from the repo root. It changes every place the version is written, and pins the native SDKs' versions in this repo. In both `CHANGELOG.md` files it gives what is under `Unreleased` that version. Merge the change to `main`.
3. The project owner pushes the tag. A tag is never moved or deleted.
4. The [`flutter-release`](../../.github/workflows/flutter-release.yml) workflow checks that the tag names the version in every place and points at a commit on `main`, and that the pinned native SDKs are released: the three Android artifacts on Maven Central, and the iOS SDK's tag in this repo. It then runs the checks of [`flutter-sdk`](../../.github/workflows/flutter-sdk.yml).
5. Its last job waits in the GitHub environment `pub.dev` until the project owner approves it. It then publishes the recorder, waits until pub finds it on pub.dev, and publishes the uploader. When it fails, run it again: it looks on pub.dev first, and publishes only what is not there yet.

The workflow holds no pub.dev token. pub.dev trusts it through GitHub's OIDC token, for this repo, for tags of this pattern and for that environment.

In `rrmobile_upload/pubspec.yaml` the uploader names the recorder by its version, as pub.dev needs it. In this repo `pubspec_overrides.yaml`, which pub does not publish, takes the recorder from its folder, and an app that uses both packages by path, as `apps/flutter` does, overrides the recorder in its own `pubspec.yaml`.

### The first version

pub.dev sets automated publishing on a package that already exists, so the first version of each package, 0.2.0, is published by hand, from the release commit: `flutter pub publish` in `rrmobile_record`, then, with `pubspec_overrides.yaml` moved away, in `rrmobile_upload`. The workflow's run for that version's tag checks the commit, finds the versions on pub.dev and publishes nothing.

Before the first release the workflow publishes:

1. On each package's Admin page on pub.dev, under Automated publishing, enable publishing from GitHub Actions for the repository `rrmobile-io/rrmobile` with the tag pattern `flutter-v{{version}}`, and require the GitHub Actions environment `pub.dev`.
2. In this repository's settings, create the environment `pub.dev` with the project owner as a required reviewer, limited to tags that match `flutter-v*`.

## How the recorder is laid out

The Kotlin side of each package is in its `android/` folder: `rrmobile_record/android` joins the Android recorder as a guest, passes on what Dart hands over and tells the recorder which native view each platform view is, and `rrmobile_upload/android` starts and stops the Android uploader. An app in this repo builds the Android SDK from `sdks/android` with them, through `includeBuild` in its `android/settings.gradle.kts`.

The Swift side of each package is in its `ios/` folder, and does the same with the iOS SDK. It is a Swift package, with no podspec: an app needs Flutter's Swift Package Manager support, and iOS 17 or later, as the iOS SDK does. Each `Package.swift` takes the iOS SDK from this repo's root when the package is used from inside this repo, and from its published release otherwise.

| File in `rrmobile_record/lib/src`                                                                         | What it holds                                                                                                                                                                                                                                                                                                                             |
| --------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `rrmobile.dart`, `options.dart`, `event.dart`, `markers.dart`, `screen_observer.dart`, `web_options.dart` | The public API                                                                                                                                                                                                                                                                                                                            |
| `../guest.dart`                                                                                           | What the uploader calls where another recorder owns the recording                                                                                                                                                                                                                                                                         |
| `internal/recorder/`                                                                                      | A recording: `recorder.dart` takes the calls of the API, `session.dart` runs one recording, and beside it are when the UI is read, touches, the keyboard, the meta event, plugins, and the events made of what changed, with sampling and checkouts (`pipeline.dart`)                                                                     |
| `internal/settings/`                                                                                      | The record options that an app loaded as data, over its own                                                                                                                                                                                                                                                                               |
| `internal/screen/`                                                                                        | How a screen is read. `screen_reader.dart` starts a reading; `screen_context.dart` is the `PaintingContext` and `screen_canvas.dart` the `Canvas` that Flutter paints into; the files beside them make the wireframes of one kind each. `widget_scan.dart` finds markers, identifiers and image addresses in the widgets before a reading |
| `internal/text/`                                                                                          | Texts and inputs, and the letters that are icons                                                                                                                                                                                                                                                                                          |
| `internal/drawing/`                                                                                       | Decorations, drawings made in code, and the arithmetic of placing them                                                                                                                                                                                                                                                                    |
| `internal/fonts/`                                                                                         | The outline of an icon, read from its font file                                                                                                                                                                                                                                                                                           |
| `internal/privacy/`                                                                                       | Block, ignore, mask and unmask: selectors, keywords, patterns and the functions                                                                                                                                                                                                                                                           |
| `internal/tree/`                                                                                          | The wireframe as it is kept, IDs that last as long as their render object, what changed between two readings, and the layers of a screen with HTML in it                                                                                                                                                                                  |
| `internal/guest/`                                                                                         | The guest of a native recording: joining, the hand-over of what changed, and the calls that become the host's                                                                                                                                                                                                                             |
| `internal/web/`                                                                                           | The guest of rrweb's recording on the web, and the calls to the package's script                                                                                                                                                                                                                                                          |
| `internal/os/`                                                                                            | The operating system's version                                                                                                                                                                                                                                                                                                            |

## How the uploader is laid out

| File in `rrmobile_upload`            | What it holds                                                                                  |
| ------------------------------------ | ---------------------------------------------------------------------------------------------- |
| `lib/rrmobile_upload.dart`           | The public library: the uploader, its options and the recorder types a caller names            |
| `lib/src/rrmobile_upload.dart`       | `RRMobileUpload`, the static API                                                               |
| `lib/src/upload_options.dart`        | `UploadOptions` and the type of its `emit`                                                     |
| `lib/src/allowed_redirects.dart`     | `AllowedRedirects`                                                                             |
| `lib/src/uploader.dart`              | The recording ID, the numbering, the kept calls and the session timeout                        |
| `lib/src/host_uploader.dart`         | The uploader on Android and iOS, where the native uploader sends and Dart hands the calls over |
| `lib/src/checked_options.dart`       | The default in place of a number that is too low                                               |
| `lib/src/upload_settings.dart`       | The uploader's options that an app loaded as data, over its own                                |
| `lib/src/options_problem.dart`       | What is wrong with the options of a start                                                      |
| `lib/src/recording_metadata.dart`    | The recording's metadata                                                                       |
| `lib/src/events.dart`                | The events the uploader makes, and what it reads of the recorder's                             |
| `lib/src/transport.dart`             | The queue, the WebSocket and its new attempts, POST and its batches, the queue limit           |
| `lib/src/poster.dart`                | The POST requests of a recording, compressed while the backend reads that                      |
| `lib/src/outgoing.dart`              | An event as it is sent                                                                         |
| `lib/src/timing.dart`                | The times and sizes the transport keeps to                                                     |
| `lib/src/addresses.dart`             | The WebSocket and POST addresses made from `serverUrl`                                         |
| `lib/src/redirects.dart`             | Which redirects are followed and where the key goes                                            |
| `lib/src/network.dart`               | What the transport needs of the network, and the choice of the platform's network              |
| `lib/src/transport_io.dart`          | The network with `dart:io`: requests and the opening of a WebSocket, with their redirects      |
| `lib/src/transport_web.dart`         | The network in a browser, with `fetch` and `WebSocket`                                         |
| `lib/src/sha1.dart`                  | SHA-1, to check the answer to the opening of a WebSocket                                       |
| `lib/src/environment.dart`           | What the metadata reads from Flutter: language, view size, visitor; and the UUIDs              |
| `lib/src/device_io.dart`             | The time zone, and no domain or stored visitor, off the web                                    |
| `lib/src/device_web.dart`            | The page's host, the time zone and the visitor in `localStorage`, on the web                   |
| `lib/src/recorder_port.dart`         | The recorder as the uploader uses it, so that tests can put a made-up one behind it            |
| `lib/src/rrmobile_record_port.dart`  | The real recorder behind that port: `RRMobile`                                                 |
| `lib/src/recorder_types.dart`        | The recorder types the uploader uses                                                           |
| `test/support/fakes.dart`            | A made-up recorder, network and environment for the tests                                      |
| `test/uploader_test.dart`            | The uploader's rules on a made-up clock                                                        |
| `test/host_uploader_test.dart`       | What is handed to the native uploader                                                          |
| `test/compressed_requests_test.dart` | Compressed requests                                                                            |
| `test/options_from_data_test.dart`   | Options from data, with the cases in `test/support/settings_cases.dart`                        |
| `test/support/settings_cases.dart`   | Runs the cases of `specs/conformance/options-from-data.md`                                     |
| `test/addresses_test.dart`           | The addresses                                                                                  |
| `test/redirects_test.dart`           | The redirect rules and SHA-1                                                                   |
| `test/environment_test.dart`         | The metadata read from Flutter                                                                 |
| `test/io_network_test.dart`          | POST, WebSocket and redirects against a backend on this machine, off the web only              |

## Recording on the web

rrweb records the page, with its HTML and the mouse, and the SDK adds the Flutter screens ([feature spec 016](../../specs/feature-specs/016-flutter-on-the-web.md)): `RRMobileUpload.start` starts rrweb and sends its events, and `RRMobile.attach()` joins a recording that the page started with rrweb and the plugin of the package's script. A script the page lacks, and `webScripts` does not name by an address and its integrity hash, comes from a default address at an open CDN. rrweb's is its record build of 2.4.0 at `https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs`, loaded with its hash. The converter's is its build in one file of 0.2.0, as npm has it, at `https://unpkg.com/@rrmobile/convert@0.2.0/dist/convert.js`, loaded with its hash. A page may also provide either script itself, the converter as `rrmobileConverter`. Where a default script cannot be loaded, `RRMobileUpload.start` makes and sends the recording in Dart, and says so once in the browser's log. A script the app named that cannot be loaded is an error: the recording does not start, and `errorHandler` is told.

## Limits

- A page that a web view inside `RRWebView` loaded before `onReady` was called is not recorded: the next page it loads is.
- A video, and any other texture that is not a native view, is a placeholder labelled `video`.
- A mask or an ignore marker of the native SDK around a Flutter view does not reach Flutter's texts. Such a Flutter view is recorded as an empty placeholder. A block holds as it is.
- On Android and iOS the recording's ID reaches Dart a moment after `RRMobileUpload.start` returns. A new ID after that is seen when the Flutter screen joins the new recording, when the app comes back to the front, or at the next call.
- A recording that Swift starts while the app launches begins with one full snapshot that holds the placeholder for the Flutter screen. The screen is in the next one.
- A list of slivers is recorded as it is painted, with no scroll events.
- A screen's name adds nothing to a recording of rrweb's.
