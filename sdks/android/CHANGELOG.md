# Changelog

What changes for an app that uses the Android SDK: `record`, `record-compose`, `upload` and `bom`, which share one version.

## Unreleased

### Added

- A BOM, `io.rrmobile.android:bom`: an app names one version there and leaves it out of the SDK's other artifacts.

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
