---
title: Install on React Native
sidebarTitle: Install
description: What the React Native SDK needs, how its packages are added from npm to a bare or an Expo app, what to set in the Android and iOS projects, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on React Native

The React Native SDK is two packages on npm. The [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/react-native/CHANGELOG.md) says what each version changes.

A coding assistant can add it for you, with [this prompt](/guide/assistant).

## Requirements

| Requires  | React Native 0.87 and later, with the New Architecture. Tested with 0.87, 0.88 and 0.89                   |
| --------- | --------------------------------------------------------------------------------------------------------- |
| Expo      | SDK 58 and later, in a [development build](#expo). Expo Go does not have the SDK's native code            |
| Android   | Android 7 (API 24) and later. The app compiles against [Android 37.1](#android)                           |
| iOS       | [iOS 17 and later](#ios), with CocoaPods                                                                  |
| Web pages | Pages inside a web view of react-native-webview 14 and later ([Web views](/guide/react-native/web-views)) |

React Native draws its screens with Android Views and UIKit views. The SDK records them with the Android and iOS SDKs, which it brings with it. React Native for the web is not supported.

## Add the packages

The SDK comes as two packages with one version, released together:

| Package                         | What it is                                                                               |
| ------------------------------- | ---------------------------------------------------------------------------------------- |
| `@rrmobile/react-native-record` | Records the UI and hands its events to the app. It holds the markers, such as `<RRMask>` |
| `@rrmobile/react-native-upload` | Starts the recorder and sends its events to a backend. It needs the recorder beside it   |

```sh
npm install @rrmobile/react-native-record @rrmobile/react-native-upload
```

- **Add both when the app uses the uploader.** React Native links the native code only of the packages the app lists itself.
- An app that sends its events itself leaves `@rrmobile/react-native-upload` out. See [Record without the uploader](/guide/react-native/record#record-without-the-uploader).
- Use one version for both.
- Build the app again after adding them. Until then every call does nothing, and the first one writes a warning to the console.

The steps below are for a bare app. An Expo app has [its own](#expo).

### Android

The app compiles against Android 37.1. React Native's template sets 37.0, and a release build then stops, and says that a library requires the app "to compile against version 37.1 or later". In `android/app/build.gradle`, replace `compileSdk rootProject.ext.compileSdkVersion` with:

```groovy
compileSdk {
    version = release(37) {
        minorApiLevel = 1
    }
}
```

An app that has screens drawn with Jetpack Compose, its own or a library's, sets [one more line](/guide/react-native/components#jetpack-compose).

### iOS

Set iOS 17 in `ios/Podfile`, in place of `platform :ios, min_ios_version_supported`, and the same deployment target in the Xcode project, which is `IPHONEOS_DEPLOYMENT_TARGET` in its `project.pbxproj`:

```ruby
platform :ios, '17.0'
```

Then install the pods:

```sh
cd ios && pod install
```

The pods add the iOS SDK's Swift package themselves. The app adds nothing in Xcode.

### Expo

Add the package's config plugin to `app.json`. It sets iOS 17. Android 37.1 needs a small plugin of the app's own, because Expo writes `build.gradle`:

```json
{
  "expo": {
    "plugins": ["@rrmobile/react-native-record", "./plugins/withAndroid37_1"]
  }
}
```

```js
// plugins/withAndroid37_1.js
const { withAppBuildGradle } = require("expo/config-plugins");

module.exports = (config) =>
  withAppBuildGradle(config, (gradle) => {
    gradle.modResults.contents = gradle.modResults.contents.replace(
      /^([ \t]*)compileSdk rootProject\.ext\.compileSdkVersion$/m,
      "$1compileSdk {\n$1    version = release(37) {\n$1        minorApiLevel = 1\n$1    }\n$1}",
    );
    return gradle;
  });
```

Then make a development build again. In Expo Go the app runs, and nothing is recorded.

The uploader needs no plugin. The recorder's has one option, `compose`, for an app with [screens drawn with Jetpack Compose](/guide/react-native/components#jetpack-compose).

## From a copy of the repo

The SDK can be used from the repo by path, as the example apps in `apps/react-native` and `apps/react-native-expo` do, for example to try a change before it is released. It takes four steps, with the path to a copy of the repo:

1. In `package.json`, name both packages by their folders, such as `"@rrmobile/react-native-record": "link:path/to/rrmobile/sdks/react-native/record"` with pnpm.
2. In `metro.config.js`, add `sdks/react-native` to `watchFolders`, and keep Metro from using the packages' own `node_modules`. The example app's [`metro.config.js`](https://github.com/rrmobile-io/rrmobile/blob/main/apps/react-native/metro.config.js) shows both.
3. In `android/settings.gradle`, build the Android SDK from the copy too: [Install on Android](/guide/android/install#from-a-copy-of-the-repo) shows the lines.
4. In `ios/Podfile`, above `prepare_react_native_project!`, say where the iOS SDK is:

   ```ruby
   ENV['RRMOBILE_IOS_SDK_PATH'] ||= File.expand_path('path/to/rrmobile', __dir__)
   ```

Next: [Record on React Native](/guide/react-native/record).
