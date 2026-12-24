# rrmobile_record

The recorder of the [rrmobile](https://www.rrmobile.io) Flutter SDK. It records a Flutter app's UI as structure, never as pixels, and hands every event to the app, which sends them where it likes. [`rrmobile_upload`](https://pub.dev/packages/rrmobile_upload) does the sending for an app that wants it done.

It reads the screen in Dart, depends in Dart on Flutter and on nothing else, and works on Android, iOS, macOS, Windows, Linux and the web. On Android and iOS it also has a small native side, which hands what it read to the native SDK when that SDK owns the recording.

## Set up the app

```sh
flutter pub add rrmobile_record
```

**Android:** the app compiles against Android 37.1. A release build with an older one stops with "requires libraries and applications that depend on it to compile against version 37.1 or later". In `android/app/build.gradle.kts`, replace `compileSdk = flutter.compileSdkVersion` with:

```kotlin
compileSdk {
    version = release(37) {
        minorApiLevel = 1
    }
}
```

**iOS:** the app targets iOS 17 or later. Set the deployment target of the Runner project to 17.0 in Xcode. The package is a Swift package, with no podspec, so the app uses Flutter's Swift Package Manager support.

The other platforms need no setup.

## Use

```dart
import 'package:rrmobile_record/rrmobile_record.dart';

final stop = RRMobile.record(
  emit: (event, isCheckout) => queue.add(event),
  options: RecordOptions(
    maskTextSelector: ['account_number', RegExp('^payment_')],
    errorHandler: (error) => debugPrint('replay: $error'),
  ),
);

RRMobile.setScreenName('Checkout');
RRMobile.addCustomEvent('checkout-started', {'cartSize': 3});

stop();
```

`record` needs nothing from the app but `emit`. `RRMobile.recordAsStream(options)` gives the same events as a `Stream`.

Text in inputs is masked unless the app says otherwise, and so is text that looks like an email address, a phone number or a card number. The marker widgets change that for one widget:

```dart
RRBlock(child: AccountMap())
RRMask(child: Text(cardNumber))
RRUnmask(child: TextField(controller: city))
RRIgnore(child: TextField(controller: query))
```

## Source

The package is developed in the [rrmobile repository](https://github.com/rrmobile-io/rrmobile/tree/main/sdks/flutter), under the MIT license. Report a problem in its [issues](https://github.com/rrmobile-io/rrmobile/issues).
