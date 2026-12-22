# Flutter SDK

Reads Flutter's own UI, in Dart, the same way on Android, iOS, macOS, Windows, Linux and the web. Flutter draws its UI itself and uses no native views for it, so this SDK reads the screen itself: it asks Flutter to paint the screen into a recorder of its own, which writes down what is painted and draws nothing ([decision 0033](../../specs/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it.md)). It captures no screenshots.

Specs: [`specs/platforms/flutter.md`](../../specs/platforms/flutter.md) for the Dart API and the platform's rules, [feature spec 011](../../specs/feature-specs/011-flutter-screens.md) for how a screen is read, and [feature spec 012](../../specs/feature-specs/012-flutter-on-android-and-ios.md) for Android and iOS, where the native SDK owns the recording and this SDK is its guest. All three are drafts.

## Packages

| Package                                            | What it is                                                                                          |
| -------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| [`rrmobile_recorder`](rrmobile_recorder)           | The recorder: `RRMobile.record`, the options, the marker widgets and `RRScreenObserver`             |
| [`rrmobile_uploader`](rrmobile_uploader/README.md) | The uploader: starts the recorder and sends the recording to a backend. Brings the recorder with it |

Both are Dart only and depend on Flutter and on nothing else. Flutter 3.44 and later; they are built and tested here with the Flutter version in `.fvmrc`, through [FVM](https://fvm.app).

## Use

```dart
import 'package:rrmobile_recorder/rrmobile_recorder.dart';

final stop = RRMobile.record(
  emit: (event, isCheckout) => queue.add(event),
  options: RecordOptions(errorHandler: (error) => debugPrint('replay: $error')),
);

RRMobile.setScreenName('Checkout');
stop();
```

The markers are widgets: `RRBlock`, `RRMask`, `RRUnmask` and `RRIgnore`, each around one child. `RRIdentifier` names a widget for the selectors, as a string `Key` and a `Semantics` identifier do.

## Build and test

In each package's folder:

```sh
fvm flutter pub get
fvm flutter analyze
fvm flutter test
```

The uploader's tests also run in a browser: `fvm flutter test --platform chrome`.

Each package commits its `pubspec.lock`, which holds only the versions of what its tests need: neither package depends on anything but Flutter. CI gets them with `flutter pub get --enforce-lockfile`, so a version changes only when the lock file does.

The example app, [`apps/flutter`](../../apps/flutter/README.md), uses both packages by local path and sends its recordings to the [collector service](../../apps/collector-service/README.md).

## How the recorder is laid out

| File in `rrmobile_recorder/lib/src`                                                   | What it holds                                                                                   |
| ------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| `rrmobile.dart`, `options.dart`, `event.dart`, `markers.dart`, `screen_observer.dart` | The public API                                                                                  |
| `internal/recorder.dart`                                                              | A recording: when the UI is read, touches, lifecycle, keyboard, screen names and the meta event |
| `internal/screen_reader.dart`                                                         | The `PaintingContext` and the `Canvas` that Flutter paints into, and the wireframes made of it  |
| `internal/widget_scan.dart`                                                           | Markers, identifiers and image addresses, found in the widgets before a reading                 |
| `internal/text_reader.dart`, `box_reader.dart`, `drawing.dart`, `affine.dart`         | Texts and inputs, decorations, drawings made in code, and the arithmetic of placing them        |
| `internal/icons.dart`, `internal/fonts/`                                              | The outline of an icon, read from its font file                                                 |
| `internal/privacy.dart`                                                               | Block, ignore, mask and unmask: selectors, keywords, patterns and the functions                 |
| `internal/differ.dart`, `internal/pipeline.dart`                                      | What changed between two readings, and the events made of it, with sampling and checkouts       |
| `internal/ids.dart`, `internal/wireframe.dart`                                        | IDs that last as long as their render object, and the wireframe as it is kept                   |

## Not done yet

- The native SDK's recording on Android and iOS, feature spec 012, is not built. Today the packages record and send in Dart on every platform, Flutter's own UI only: a native view inside Flutter and a web view are placeholders, labelled `native`, `web` or `video`, and a native screen in front of Flutter is not recorded. The plugins have no native side yet, so the meta event also has no Android version.
- Nothing is published, and how a release is made is not written.
- Looked at with the example app on an Android emulator, an iOS simulator, macOS and the web: a handful of screens on each, compared with their replay. No row-by-row audit of the catalog is done yet, and Windows and Linux are not tried.
- Only Flutter 3.50 is tried. The oldest version the packages say they take, 3.44, is not.
- A list of slivers is recorded as it is painted, with no scroll events.
