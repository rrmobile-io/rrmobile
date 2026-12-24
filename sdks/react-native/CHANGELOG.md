# Changelog

What changes for an app that uses `@rrmobile/react-native-record` and `@rrmobile/react-native-upload`, which share one version.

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
