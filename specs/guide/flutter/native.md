---
title: Flutter on Android and iOS
sidebarTitle: Android and iOS
description: Record native views and native screens in a Flutter app, join a recording that Kotlin or Swift started, and mark native content for privacy.
status: accepted
order: 3
---

# Flutter on Android and iOS

On Android and iOS a Flutter app also shows things Flutter does not draw: a map inside a Flutter screen, a native screen that a plugin opens, or a native app around a few Flutter screens. All of it is in one recording. The Android or iOS SDK makes the recording and sends it, and the Flutter SDK reads the Flutter screens for it.

## Start recording

There are two ways. Use one.

### From Dart

This is the way for a Flutter app. `RRMobileUpload.start` starts the native SDK, and the Flutter screens are in its recording ([Start recording](/guide/flutter/record#start-recording)). There is nothing to write in Kotlin or Swift.

### From Kotlin or Swift

This is the way for a native app that shows Flutter screens, and for an app that wants the recording to begin before Dart runs. The native code starts the SDK, as in any native app.

On Android, in the `Application`:

```kotlin
class App : Application() {
    override fun onCreate() {
        super.onCreate()
        RRMobileUpload.start(
            this,
            UploadOptions(
                serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
                publicApiKey = "public_key_...",
            ),
        )
    }
}
```

On iOS, in the app delegate:

```swift
override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
) -> Bool {
    RRMobileUpload.start(
        UploadOptions(
            serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
            publicApiKey: "public_key_..."
        )
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
}
```

Dart then joins that recording. Call `attach` once, early:

```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  RRMobile.attach();
  runApp(const ShopApp());
}
```

- `attach` also works before the native recording has started, and joins each new one.
- It returns a handle. Calling it leaves the recording, and the native recording goes on.
- A Flutter screen that has not joined replays as a box labelled `flutter`.
- The recording's options are the ones given in Kotlin or Swift, and they hold for the Flutter screens too. `attach` takes only what has to be Dart code:

```dart
RRMobile.attach(
  options: AttachOptions(
    maskTextFn: (text, view) => '*' * text.length,
    errorHandler: (error) => debugPrint('replay: $error'),
  ),
);
```

`RRMobile.setScreenName` and the other calls in Dart reach the native recording, whoever started it. The guides for [Android](/guide/android/record) and [iOS](/guide/ios/record) have the native side in full.

To name the native SDK's types in the app's own Kotlin code, the app's module depends on the Android SDK itself: add the artifacts of [Install on Android](/guide/android/install#add-the-sdk), in the version that belongs to the Flutter SDK ([Versions](/guide/#versions)). On iOS, add the Swift package the same way ([Install on iOS](/guide/ios/install#add-the-package)).

## What a replay shows

- The Flutter screens, as on every platform.
- A native view inside a Flutter screen, in its place, with its texts, boxes, pictures and controls. It needs nothing from the app.
- What Flutter draws over a native view, over it.
- A native screen in front of Flutter, such as an activity or a view controller that a plugin opens.
- The page of a web view, when the app wraps it: [Web views on Flutter](/guide/flutter/web-views).
- Touches on all of them.

## Privacy

The four marker widgets also work around a native view:

| Widget               | Around a native view                                     |
| -------------------- | -------------------------------------------------------- |
| `RRBlock`            | A placeholder of the same size takes its place           |
| `RRMask`, `RRUnmask` | The texts and inputs inside it are masked, or unmasked   |
| `RRIgnore`           | The inputs inside it are recorded, and not their changes |

- Inside native code, the markers of the [Android](/guide/android/record#privacy) and [iOS](/guide/ios/record#privacy) SDKs work as in a native app.
- `maskTextFn`, `maskInputFn` and `transformImageUrlFn` given in Dart are called for what Flutter draws. They are not called for native content, which follows the other options.
- **Put a marker for Flutter content in Dart.** A native mask or ignore marker around a Flutter view does not reach the texts Flutter draws. The SDK records such a Flutter view as an empty placeholder. A native block marker around it works as on any view.

## Your own handling of events

`UploadOptions.emit` in Dart is not called on Android and iOS, because the events are made in native code. To handle the events yourself, with native content in them, start the recorder in Kotlin or Swift with a function of your own, and call `RRMobile.attach()` in Dart. See Record without the uploader on [Android](/guide/android/record#record-without-the-uploader) and [iOS](/guide/ios/record#record-without-the-uploader).

## Limits

- `eventProcessor` of a plugin written in Dart is not called in a recording of the native SDK's. Its `observer` works.
- A recording that Swift starts while the app launches begins with the box labelled `flutter`. The Flutter screen is in the next snapshot, once Dart has attached.
- A map, a camera preview and a video are boxes labelled by what they are.
- A view of the system's, such as a permission dialog or the share sheet, is not part of the app and is not recorded.

Next: [Flutter on the web](/guide/flutter/web).
