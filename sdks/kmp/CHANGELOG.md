# Changelog

What changes for an app that uses the Kotlin Multiplatform SDK: `record`, `record-compose`, `upload`, `record-navigation`, `record-coil` and `bom`, which share one version.

## Unreleased

### Breaking

- `ViewKind.Other` is gone. The SDK never used it: a view's `kind` is `Text`, `Input` or `Image`. If your code names `Other`, for example in a `when`, take it out.

### Added

- A BOM, `io.rrmobile.kmp:bom`: an app names one version there and leaves it out of the SDK's other artifacts. It also has the version of the Android SDK, for an app that adds one of its artifacts in Android code.

### Fixed

- What is typed into a Material 3 `TextField` or `OutlinedTextField` with a `prefix` or a `suffix` is masked everywhere in the recording. With Material 3 1.5, which comes with Compose 1.13, it was also recorded a second time, as it was typed, beside the masked value. There is nothing to change in the app.
- What a text field draws of its value by itself is masked when the value is, as in a code entry with a box for each digit. The boxes were recorded as they were typed, inside a masked field. A label that repeats what was typed is masked too. `Modifier.rrUnmask()` on a text inside the field shows it, except in a password field. Digits drawn beside a hidden field still need `Modifier.rrMask()`.

## 0.2.0

First version. Records Compose Multiplatform apps on Android, iOS, the desktop and the web, and sends the recordings to a backend.

- An iOS or web app needs Kotlin 2.4.21 or newer. Compose Multiplatform is 1.13 or newer: Gradle raises an older one.
- With a Compose release the SDK cannot read in full, the recording has the boxes of a screen and no text, and `errorHandler` is told once.
- What a reading costs on a real device is not measured yet.
- Uses the Android SDK 0.2.1. On iOS the app adds the iOS SDK's Swift package itself.
