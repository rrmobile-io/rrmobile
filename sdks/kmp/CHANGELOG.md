# Changelog

What changes for an app that uses the Kotlin Multiplatform SDK: `record`, `record-compose`, `upload`, `record-navigation`, `record-coil` and `bom`, which share one version.

## Unreleased

### Added

- `compressRequests` in the uploader's options compresses the requests sent by POST with gzip. It is off by default, so there is nothing to change. Turn it on when your server reads a body with `Content-Encoding: gzip`: it helps where a network or a server allows no WebSocket. A server that answers 400 or 415 gets the same events again uncompressed, and `errorHandler` is told once. It is not used on the web.
- On iOS a text field of Compose says what the return key of its keyboard does, such as `next` or `search`, and which keys the keyboard has when you set `keyboardType` in `PlatformImeOptions`. A replay made with the next release of `@rrmobile/convert` draws those keys. A password says neither. There is nothing to change.

## 0.3.0

### Breaking

- `RecordOptions`, `Sampling`, `UploadOptions`, `WebViewOptions`, `AttachOptions`, `DesktopOptions`, `WebOptions` and `WebSampling` are written in a block, and their constructors no longer take every option. An option can now be added without breaking code that is already compiled. Change each place the compiler points at:

  | Before                                 | Now                                            |
  | -------------------------------------- | ---------------------------------------------- |
  | `RecordOptions(includePii = true)`     | `RecordOptions { includePii = true }`          |
  | `UploadOptions(url, key, meta = meta)` | `UploadOptions(url, key) { this.meta = meta }` |
  | `options.copy(inlineIconSize = 0)`     | `options.copy { inlineIconSize = 0 }`          |

  `RecordOptions()`, `UploadOptions(serverUrl = url, publicApiKey = key)` and `WebViewOptions(allowedOrigins = origins)` are written as before. An option cannot be read in a block: for a property of the same name, write `includePii = this@Settings.includePii`.

- This version needs the Android SDK that is released with it, and brings it. An app that names a version of the Android SDK itself names that one, or takes it from the BOM.
- `ViewKind.Other` is gone. The SDK never used it: a view's `kind` is `Text`, `Input` or `Image`. If your code names `Other`, for example in a `when`, take it out.

### Added

- `RecordOptions.from` and `UploadOptions.from` read options from JSON text or a map, such as remote settings, so that you can change them without a release of your app. What the settings do not hold stays as it is in your own options. A setting that cannot be used is reported to `errorHandler` and left out. Settings can turn masking off, so set what must always hold on the result. `record` now brings `kotlinx-serialization-json` 1.11.0, or the newer one your app has. Do not share patterns between platforms: each reads them with an engine of its own.
- Options for how the uploader sends: `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes` and `maxSocketMessageBytes`. The defaults are the numbers the uploader had, so there is nothing to change. If your server or a proxy before it takes only short WebSocket messages, set `maxSocketMessageBytes` to its limit. On the web the options for sending have no effect: rrweb's client sends there.
- `maxDrawingLength` and `maxInlineIconLength` in the record options: how many characters of path data a recorded drawing may have, and how long the address of an icon recorded with its pixels may be. Both are 10,000 by default, as before. Raise them when a large drawing or icon is missing in the replay.
- A BOM, `io.rrmobile.kmp:bom`: an app names one version there and leaves it out of the SDK's other artifacts. It also has the version of the Android SDK, for an app that adds one of its artifacts in Android code.

### Changed

- Uses the Android SDK 0.3.0. An iOS app adds the iOS SDK's Swift package at 0.3.0: change its version in Xcode. What they bring is in their changelogs: [Android](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/android/CHANGELOG.md), [iOS](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/ios/CHANGELOG.md).
- On the web, uses the converter `@rrmobile/convert` 0.3.0. A page that starts rrweb itself with `composePlugin()` takes that version too.

### Fixed

- On iOS, the caret, a text selection and how far a text field has scrolled are no longer recorded in native views. They ended where the typed text ended, so they showed how wide a masked text is.
- An event too large for the WebSocket, such as the first picture of a screen with a lot on it, is sent again when its request fails. It was sent once, and a recording that lost it could not be replayed from there. Its size is now counted in bytes, and not in characters.
- A `sessionTimeout` or `maxQueueBytes` that is not allowed no longer stops the recording. It is reported to `errorHandler`, and the default is used.
- On Android and the desktop, a request may take as long as `requestTimeout` says, 30 seconds by default. A server that needed more than 10 seconds to answer counted as failed, and got the same events again.
- What is typed into a Material 3 `TextField` or `OutlinedTextField` with a `prefix` or a `suffix` is masked everywhere in the recording. With Material 3 1.5, which comes with Compose 1.13, it was also recorded a second time, as it was typed, beside the masked value. There is nothing to change in the app.
- What a text field draws of its value by itself is masked when the value is, as in a code entry with a box for each digit. The boxes were recorded as they were typed, inside a masked field. A label that repeats what was typed is masked too. `Modifier.rrUnmask()` on a text inside the field shows it, except in a password field. Digits drawn beside a hidden field still need `Modifier.rrMask()`.
- What is typed into a Compose text field is replayed where the app shows it, inside the field's padding and beside its icons. It was at the edge of the field, on top of the outline. There is nothing to change in the app. If your backend reads the recordings itself: a Compose text field with a label, a background or icons is now a `view` that has the `identifier`, with the `input` inside it, as an `EditText` with a background is on Android. Text fields with nothing around their letters are an `input` as before.
- On iOS, a `UIView` written in Kotlin that draws itself, shown with `UIKitView`, is a box labelled `drawing` in the replay, and the layers it adds are recorded. It was an empty box. The fix comes with the iOS SDK that is released with this version.
- On Android, `RRWebView` waits for its own web view when its screen opens over another one with a web view in the same place. It could take the other screen's, and its own was then an empty box in the replay.
- `rrIgnore()` and `ignoreSelector` hold for a slider, a range slider, a switch, a checkbox and a radio button, as they do for a text field. They had no effect on these in the Compose screens of iOS, the desktop and the web, and on Android on a range slider. If your app ignores one of these controls, its changes are no longer recorded.
- On iOS, the desktop and the web, what is in a lazy list, a lazy row, a lazy grid or a pager stays in the replay when it is scrolled, where the app shows it. It moved out of the replay with the first scroll. There is nothing to change in the app.
- On iOS, the desktop and the web, a card of one of Material's carousels is replayed as wide as the app shows it, with its round corners. Cards that were squeezed at the edge were replayed at their full width.
- On iOS, the desktop and the web, what `Modifier.graphicsLayer { }` sets in its block is recorded: the opacity, the move, the turn, the scale, the shadow and the clip. They were recorded only when they were given as values, as in `Modifier.graphicsLayer(alpha = 0.5f)`.

## 0.2.0

First version. Records Compose Multiplatform apps on Android, iOS, the desktop and the web, and sends the recordings to a backend.

- An iOS or web app needs Kotlin 2.4.21 or newer. Compose Multiplatform is 1.13 or newer: Gradle raises an older one.
- With a Compose release the SDK cannot read in full, the recording has the boxes of a screen and no text, and `errorHandler` is told once.
- What a reading costs on a real device is not measured yet.
- Uses the Android SDK 0.2.1. On iOS the app adds the iOS SDK's Swift package itself.
