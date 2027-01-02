# Changelog

What changes for an app that uses `@rrmobile/react-native-record` and `@rrmobile/react-native-upload`, which share one version.

## Unreleased

### Added

- `compressRequests` in the uploader's options compresses the requests sent by POST with gzip. It is off by default, so there is nothing to change. Turn it on when your server reads a body with `Content-Encoding: gzip`: it helps where a network or a server allows no WebSocket. A server that answers 400 or 415 gets the same events again uncompressed, and `errorHandler` is told once.

### Fixed

- On Android, in an app whose release build shrinks its code with R8 (`enableProguardInReleaseBuilds`, or `enableMinifyInReleaseBuilds` in an Expo app), images have their web address again, those of expo-image included, and the replay shows them. Each was an empty box. A `boxShadow` keeps its blur, an underline or a strike-through keeps its style and its color, and a part of a text with an `onPress` is no longer a link. There is nothing to change: the SDK brings the keep rules.

## 0.3.0

### Added

- `RecordOptions.from` and `UploadOptions.from` read options from JSON text or an object, such as remote settings, so that you can change them without a release of your app. What the settings do not hold stays as it is in your own options. A setting that cannot be used is reported to `errorHandler` and left out. Settings can turn masking off, so set what must always hold on the result. Do not share patterns between platforms: each reads them with an engine of its own.
- Options for how the uploader sends: `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes` and `maxSocketMessageBytes`. The defaults are the numbers the uploader had, so there is nothing to change. If your server or a proxy before it takes only short WebSocket messages, set `maxSocketMessageBytes` to its limit.
- `maxDrawingLength` and `maxInlineIconLength` in the record options: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.

### Changed

- Uses the Android SDK 0.3.0 and the iOS SDK 0.3.0. What they bring is in their changelogs: [Android](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/android/CHANGELOG.md), [iOS](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/ios/CHANGELOG.md).
- A `RegExp` that JavaScript reads and Android or iOS does not, such as `/(?<card_number>\d{16})/`, matches everything on that platform. It was left out, so what it should hide was recorded. In `maskTextPatterns` it now masks every text, and in a selector it takes every view with an identifier. `errorHandler` is told which option it is in, and no longer gets the pattern: look there, and write one that the platform reads.

### Fixed

- On iOS, the caret, a text selection and how far a text field has scrolled are no longer recorded. They ended where the typed text ended, so they showed how wide a masked text is.
- An event too large for the WebSocket, such as the first picture of a screen with a lot on it, is sent again when its request fails. It was sent once, and a recording that lost it could not be replayed from there. Its size is now counted in bytes, and not in characters.
- A `sessionTimeout` or `maxQueueBytes` that is not allowed no longer stops the recording. It is reported to `errorHandler`, and the default is used.
- On Android, a request may take as long as `requestTimeout` says, 30 seconds by default. A server that needed more than 10 seconds to answer counted as failed, and got the same events again.
- The shapes and icons of `react-native-svg` are in the replay, on Android and iOS. Each was a box labelled `drawing`. The letters of a text inside such a drawing are left out, so that no text is recorded that you mask.
- The gradients of `react-native-linear-gradient` and `expo-linear-gradient` are in the replay, on Android and iOS. Each was a box labelled `drawing` over what lay under it.
- On iOS, an ignored slider, switch or text field keeps the look it was recorded with until the next full snapshot. Its thumb, its track and its placeholder still followed the value before.

## 0.2.1

### Fixed

- An Android release build that shrinks its code with R8 no longer stops with `Missing class com.google.android.material.shape.CornerSize` and `ShapeAppearanceModel` in an app without Material Components. An app that added `-dontwarn` rules for these two classes can take them out.

### Changed

- Uses the Android SDK 0.2.1, which has this fix. The iOS SDK is still 0.2.0.
- The README says how to set an app up: Android 37.1 to compile against, iOS 17, and what an Expo app adds.

## 0.2.0

First version. Records React Native screens on Android and iOS, and sends the recordings to a backend.

- Needs React Native 0.87 or later with the New Architecture, or Expo SDK 58 or later in a development build.
- Uses the Android SDK 0.2.0 and the iOS SDK 0.2.0.
