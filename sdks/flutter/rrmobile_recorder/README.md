# rrmobile_recorder

The recorder of the rrmobile Flutter SDK. It records a Flutter app's UI as structure, never as pixels, and hands every event to the app, which sends them where it likes. [`rrmobile_uploader`](../rrmobile_uploader/README.md) does the sending for an app that wants it done.

It reads the screen in Dart, depends in Dart on Flutter and on nothing else, and works on Android, iOS, macOS, Windows, Linux and the web. On Android and iOS it also has a small native side, which hands what it read to the native SDK when that SDK owns the recording ([feature spec 012](../../../specs/feature-specs/012-flutter-on-android-and-ios.md)).

Specs: [`specs/platforms/flutter.md`](../../../specs/platforms/flutter.md) and [feature spec 011](../../../specs/feature-specs/011-flutter-screens.md). [The SDK's README](../README.md) says how it is built, tested and laid out.

## Use

```dart
import 'package:rrmobile_recorder/rrmobile_recorder.dart';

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
