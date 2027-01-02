# Changelog

What changes for an app that uses the Android SDK: `record`, `record-compose`, `upload` and `bom`, which share one version.

## Unreleased

### Added

- The keyboard event, `rrmobile/keyboard@1`, says which language the user's keyboard types in: `language`, such as `ar` or `fr-FR`. A replay made with the next release of `@rrmobile/convert` puts that language's letters on its keyboard. It is left out when the phone does not say. There is nothing to change, and what the user types is not part of it.
- An input says what the return key of its keyboard does, such as `next` or `search`, in Views and in Compose, and an `EditText` for a date or a time says that its keyboard has digits. A replay made with the next release of `@rrmobile/convert` draws those keys. A password says neither. There is nothing to change.
- `compressRequests` in the uploader's options compresses the requests sent by POST with gzip. It is off by default, so there is nothing to change. Turn it on when your server reads a body with `Content-Encoding: gzip`: it helps where a network or a server allows no WebSocket. A server that answers 400 or 415 gets the same events again uncompressed, and `errorHandler` is told once.

### Fixed

- In a React Native app whose release build shrinks its code with R8 (`enableProguardInReleaseBuilds`, or `enableMinifyInReleaseBuilds` in an Expo app), images have their web address again, those of expo-image included, and the replay shows them. Each was an empty box. A `boxShadow` keeps its blur, an underline or a strike-through keeps its style and its color, and a part of a text with an `onPress` is no longer a link. There is nothing to change: the SDK brings the keep rules.
- In a release build shrunk with R8, a Material `RangeSlider` that you ignore, with a marker or `ignoreSelector`, keeps the look it was first recorded with. Its thumbs still followed the user's. If your app ignores one and is shrunk, update the SDK.
- A screen that Android pushes up for the keyboard, as `android:windowSoftInputMode="adjustPan"` does, is recorded where the user saw it. It stayed in place in the replay, touches on it were too low, and before Android 11 the keyboard could be missing. There is nothing to change.

## 0.3.0

### Breaking

- `RecordOptions`, `Sampling`, `UploadOptions` and `WebViewOptions` are written in a block, and their constructors no longer take every option. An option can now be added without breaking code that is already compiled. Change each place the compiler points at:

  | Before                                 | Now                                            |
  | -------------------------------------- | ---------------------------------------------- |
  | `RecordOptions(includePii = true)`     | `RecordOptions { includePii = true }`          |
  | `UploadOptions(url, key, meta = meta)` | `UploadOptions(url, key) { this.meta = meta }` |
  | `options.copy(inlineIconSize = 0)`     | `options.copy { inlineIconSize = 0 }`          |

  `RecordOptions()`, `UploadOptions(serverUrl = url, publicApiKey = key)` and `WebViewOptions(allowedOrigins = origins)` are written as before. An option cannot be read in a block: for a property of the same name, write `includePii = this@Settings.includePii`. Java uses the class's `Builder`: `new RecordOptions.Builder()`, its setters and `build()`.

- The Kotlin Multiplatform SDK 0.2.0 does not work with this version: it stops with `NoSuchMethodError` when a recording starts. The versions of the Flutter and React Native SDKs that use the Android SDK 0.2.1 do not compile with it. In an app that uses one of these SDKs, update that SDK, and do not raise the version of the Android SDK by itself.

### Added

- `RecordOptions.from` and `UploadOptions.from` read options from JSON text or a map, such as remote settings, so that you can change them without a release of your app. What the settings do not hold stays as it is in your own options. A setting that cannot be used is reported to `errorHandler` and left out. Settings can turn masking off, so set what must always hold on the result. Do not share patterns between platforms: each reads them with an engine of its own.
- Options for how the uploader sends: `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes` and `maxSocketMessageBytes`. The defaults are the numbers the uploader had, so there is nothing to change. If your server or a proxy before it takes only short WebSocket messages, set `maxSocketMessageBytes` to its limit.
- `maxDrawingLength` and `maxInlineIconLength` in the record options: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.
- A BOM, `io.rrmobile.android:bom`: an app names one version there and leaves it out of the SDK's other artifacts.

### Fixed

- An event too large for the WebSocket, such as the first picture of a screen with a lot on it, is sent again when its request fails. It was sent once, and a recording that lost it could not be replayed from there. Its size is now counted in bytes, and not in characters.
- A `sessionTimeout` or `maxQueueBytes` that is not allowed no longer stops the recording. It is reported to `errorHandler`, and the default is used.
- A request may take as long as `requestTimeout` says, 30 seconds by default. A server that needed more than 10 seconds to answer counted as failed, and got the same events again.
- What is typed into a Material 3 `TextField` or `OutlinedTextField` with a `prefix` or a `suffix` is masked everywhere in the recording. With Material 3 1.5, which comes with Compose 1.13, it was also recorded a second time, as it was typed, beside the masked value. There is nothing to change in the app.
- What a text field draws of its value by itself is masked when the value is, as in a code entry with a box for each digit. The boxes were recorded as they were typed, inside a masked field. A label that repeats what was typed is masked too. `Modifier.rrUnmask()` on a text inside the field shows it, except in a password field. Digits drawn beside a hidden field still need `Modifier.rrMask()`.
- What is typed into a Compose text field is replayed where the app shows it, inside the field's padding and beside its icons. It was at the edge of the field, on top of the outline. There is nothing to change in the app. If your backend reads the recordings itself: a Compose text field with a label, a background or icons is now a `view` that has the `identifier`, with the `input` inside it, as an `EditText` with a background is on Android. Text fields with nothing around their letters are an `input` as before.
- A page in a recorded web view that keeps failing no longer calls `errorHandler` without end. A recording reports at most 50 different errors of each web view, and an error's text is cut at 500 characters, as on iOS.
- `rrIgnore()` and `ignoreSelector` hold for a Compose `RangeSlider`. They had no effect on it.

## 0.2.1

### Fixed

- A release build that shrinks its code with R8 no longer stops with `Missing class com.google.android.material.shape.CornerSize` and `ShapeAppearanceModel` in an app without Material Components. An app that added `-dontwarn` rules for these two classes can take them out.

## 0.2.0

### Breaking

- The artifacts have new names: `io.rrmobile.android:recorder` is `io.rrmobile.android:record`, and `io.rrmobile.android:uploader` is `io.rrmobile.android:upload`.
- The uploader's types are in the package `io.rrmobile.android.upload`. `RRMobileUploader` is `RRMobileUpload`, and `UploaderOptions` is `UploadOptions`.
- An app with Compose screens adds a third artifact, `io.rrmobile.android:record-compose`, in the same version. Without it, a Compose screen is an empty box in the replay. The Compose modifiers, such as `Modifier.rrMask()`, and `RecordedWebView` are imported from `io.rrmobile.android.compose`.
- `record-compose` needs Compose 1.10 or later. Gradle moves an app on an older Compose up to it.

### Added

- Android Views are recorded, from XML or code, alone or on one screen with Compose. In 0.1.0 a View inside a Compose screen was a box of its size. Before you update, check which Views show something to mask or block: their content is now recorded.
- Markers for Views: `rrMask()`, `rrUnmask()`, `rrBlock()`, `rrIgnore()`, `rrIdentifier()` and `rrImageUrl()` in code, or words such as `rr-mask` in a view's `android:tag`.
- The option `inlineIconSize`: how large a one-color vector drawable in a View can be to be recorded with its pixels, as most icons are. The default is 36 dp, and `0` turns it off.

### Changed

- An app built with Views alone gets no Compose from the SDK.

## 0.1.0

First version. Records Jetpack Compose screens and the pages of web views, and sends the recordings to a backend.
