---
title: "0039: Packages named record, upload and convert"
description: Every package, folder and release tag says record, upload or convert in place of recorder, uploader or converter, as rrweb names its own; the uploader's types become RRMobileUpload and UploadOptions, and every part carries 0.2.0 at its first release under the new names.
status: draft
date: 2026-12-24
---

# 0039: Packages named record, upload and convert

This record replaces the names in [decision 0025](/architecture/decisions/0025-android-names-and-maven-central) (points 2 and 3), [decision 0026](/architecture/decisions/0026-ios-names-and-releases) (points 2 and 4), [decision 0028](/architecture/decisions/0028-converter-on-npm) (points 1 and 3), [decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges) (point 1), [decision 0036](/architecture/decisions/0036-flutter-packages-platforms-and-versions) (point 1) and [decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk) (point 13). Everything else in those records stands: where each part is published, how a release is made and what it holds.

## Context

The SDK's API follows rrweb's `record` ([decision 0010](/architecture/decisions/0010-api-follows-rrweb-record)). rrweb also names its packages by what they do: `@rrweb/record`, `@rrweb/replay`. rrmobile's packages were named by what they are: the recorder, the uploader, the converter. A developer who comes from rrweb looks for `record`.

Three releases were out under the old names when this was decided: the Android SDK 0.1.0, the iOS SDK 0.1.0 and the converter 0.1.0. The React Native, Flutter and Kotlin Multiplatform SDKs were not published.

On 2026-12-23 and 2026-12-24 the project owner chose the names below.

## Decision

1. Every package is named `record`, `upload` or `convert`:

   | Part                 | Before                                                               | Now                                                              |
   | -------------------- | -------------------------------------------------------------------- | ---------------------------------------------------------------- |
   | Android              | `io.rrmobile.android:recorder`, `io.rrmobile.android:uploader`       | `io.rrmobile.android:record`, `io.rrmobile.android:upload`       |
   | iOS                  | `RRMobileRecorder`, `RRMobileUploader`                               | `RRMobileRecord`, `RRMobileUpload`                               |
   | React Native         | `@rrmobile/react-native-recorder`, `@rrmobile/react-native-uploader` | `@rrmobile/react-native-record`, `@rrmobile/react-native-upload` |
   | Flutter              | `rrmobile_recorder`, `rrmobile_uploader`                             | `rrmobile_record`, `rrmobile_upload`                             |
   | Kotlin Multiplatform | `io.rrmobile.kmp:recorder`, `io.rrmobile.kmp:uploader`               | `io.rrmobile.kmp:record`, `io.rrmobile.kmp:upload`               |
   | Converter            | `@rrmobile/converter`                                                | `@rrmobile/convert`                                              |

2. The other three artifacts of the Kotlin Multiplatform SDK are named after the one they add to: `io.rrmobile.kmp:compose` becomes `io.rrmobile.kmp:record-compose`, `io.rrmobile.kmp:navigation` becomes `io.rrmobile.kmp:record-navigation` and `io.rrmobile.kmp:coil` becomes `io.rrmobile.kmp:record-coil`.
3. The folders follow: `sdks/android/record` and `sdks/android/upload`, `sdks/ios/Sources/RRMobileRecord` and `RRMobileUpload`, `sdks/react-native/record` and `upload`, `sdks/flutter/rrmobile_record` and `rrmobile_upload`, `sdks/kmp/record`, `record-compose`, `upload`, `record-navigation` and `record-coil`, and `sdks/convert`. The Flutter folders carry the whole package name, where React Native's are `record` and `upload`: Flutter builds a plugin whose folder is not named as its package from a copy, and on iOS the copy does not find the iOS SDK of this repo. It was tried on 2026-12-24 with Flutter 3.50.4.
4. The uploader's types follow, in every SDK: `RRMobileUploader` becomes `RRMobileUpload` and `UploaderOptions` becomes `UploadOptions`. A name built on one of them follows it, such as `RRMobileUploadError` on iOS. `RRMobile`, `RecordOptions` and `RecordPlugin` already fit and stay.
5. In the converter, the classes `Converter` and `GuestConverter` and the function `convertEvents` keep their names: a class that converts is a converter, as rrweb's `@rrweb/replay` holds a `Replayer`. `ConverterOptions`, `GuestConverterOptions` and `ConverterError` become `ConvertOptions`, `GuestConvertOptions` and `ConvertError`. The converter's build in one file follows the package: `rrmobile-converter.js` becomes `convert.js`. No version of the package was published with the file under the old name.
6. The Kotlin packages follow the artifacts: `io.rrmobile.android.uploader` becomes `io.rrmobile.android.upload`, `io.rrmobile.kmp.uploader` becomes `io.rrmobile.kmp.upload`, and the Android code of the Flutter and React Native SDKs moves from `.recorder` and `.uploader` to `.record` and `.upload`. A package that held no old name stays: `io.rrmobile.android`, `io.rrmobile.kmp` and its `compose`, `navigation` and `coil`.
7. The converter's release tag is `convert-v<version>`, and its workflow is `convert-release.yml`. The other tags stay: a plain version for iOS, `android-v`, `react-native-v`, `flutter-v` and `kmp-v`.
8. The words stay. The specs, the guide and the READMEs still say "the recorder", "the uploader" and "the converter" for the things, and the pages [Recorder](/api/recorder) and [Uploader](/api/uploader) keep their addresses. Only a name in code changes.
9. These keep the old word, because changing them would change what an app or a page already has, and none is the name of a package:
   - where the uploader keeps the visitor ID: the shared preferences `rrmobile-uploader` on Android, the user defaults key `rrmobile-uploader.visitor` on iOS, the storage key `rrmobile-uploader` on the web, and the desktop's `rrmobile-uploader/<name>`;
   - the global of the converter's build in one file, `rrmobileConverter`, which is named after the class;
   - names inside the SDKs that no app sees, such as the class `Recorder`, the thread `rrmobile-recorder` and the channels between Dart and native code.
10. Every part carries `0.2.0` at its first release under the new names: the Android SDK, the iOS SDK, the React Native SDK, the Flutter SDK, the Kotlin Multiplatform SDK and the converter. The tags `0.1.0`, `android-v0.1.0` and `converter-v0.1.0` exist and are not used again.

## Consequences

- The old releases stay where they are, under the old names: `io.rrmobile.android:recorder:0.1.0` and `io.rrmobile.android:uploader:0.1.0` on Maven Central, the tag `0.1.0` with the products `RRMobileRecorder` and `RRMobileUploader`, and `@rrmobile/converter@0.1.0` on npm. Nothing new is published under them.
- An app that moves from 0.1.0 to 0.2.0 changes its dependency lines, its imports of the uploader, and `RRMobileUploader` and `UploaderOptions` where it names them. The calls and the options are the same.
- An app that uses the converter changes the package name in its `package.json` and its imports, and `ConverterOptions` and `ConverterError` where it names them.
- npm sets trusted publishing on a package that exists, so the project owner publishes the first version of `@rrmobile/convert` by hand, as `@rrmobile/converter@0.1.0` was ([decision 0028](/architecture/decisions/0028-converter-on-npm), point 6). Whether `@rrmobile/converter` gets a note that points to the new name is the project owner's to say at that release.
- On iOS the module `RRMobileUpload` holds a type of the same name, as `RRMobileUploader` did. The recorder's module, `RRMobileRecord`, holds `RRMobile`, so `RRMobileRecord.Event` still names the SDK's `Event`.
- The earlier decision records keep the names they were written with. They are the record of what was decided then.
- The Compose reader of the Android SDK is still inside `io.rrmobile.android:record`. Moving it to an artifact of its own is [decision 0040](/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact).
