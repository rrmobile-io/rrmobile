# React Native SDK

Records React Native screens through the [Android](../android/README.md) and [iOS](../ios/README.md) SDKs, which it wraps ([decision 0004](../../specs/architecture/decisions/0004-react-native-wraps-native.md)). It has no capture code of its own: React Native draws with Android Views and UIKit views, and the native SDKs read them, React Native's own views included ([feature spec 010](../../specs/feature-specs/010-react-native-views.md)). Specs: [`specs/platforms/react-native.md`](../../specs/platforms/react-native.md) and [decision 0032](../../specs/architecture/decisions/0032-react-native-packages-and-bridges.md).

## Packages

| Package                      | npm name                        | What it is                                                                                                     |
| ---------------------------- | ------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| [`record`](record/README.md) | `@rrmobile/react-native-record` | The recorder's TypeScript API, the four markers, the screen name helpers and the Expo config plugin            |
| [`upload`](upload/README.md) | `@rrmobile/react-native-upload` | The uploader: starts the native uploader, which sends the recording to a backend. Needs the recorder beside it |

Each is a Turbo Module made with React Native's codegen, with Kotlin on Android and a Swift class behind an Objective-C++ module on iOS. The recorder's markers are a Fabric component. React Native 0.87 and later, the New Architecture only, and Expo SDK 58 and later in a development build.

Each package's `README.md` is its page on npm: it is written for people who install the package, so its links are full addresses, to published pages only, and it names no decision and no feature spec. The repo check holds it to that. What is about this repo is on this page.

## Files

In `record/`:

| Path                                | What it is                                                                                              |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------- |
| `src/`                              | The TypeScript API. `src/native/` holds the codegen specs of the module and view                        |
| `android/`                          | The Turbo Module and the marker view in Kotlin                                                          |
| `ios/`                              | The Turbo Module and the marker view in Objective-C++, and the Swift class between them and the iOS SDK |
| `RRMobileReactNativeRecord.podspec` | The pod, which adds the iOS SDK's Swift package                                                         |
| `app.plugin.js`                     | The Expo config plugin                                                                                  |
| `test/`                             | Tests run with Node: `pnpm --filter @rrmobile/react-native-record test`                                 |

`upload/` has the same layout, with no marker view and no config plugin. Its tests run with `pnpm --filter @rrmobile/react-native-upload test`.

## Native SDKs

While the SDK is built in this repo, both packages use the native SDKs from their sources, so a change React Native needs in a native SDK lands in the same commit:

- **Android:** each package depends on `io.rrmobile.android:record` or `:upload`. The app's `settings.gradle` includes `sdks/android` as a build, which takes their place. For an app with screens drawn with Jetpack Compose, its own or a library's, the recorder package also adds `io.rrmobile.android:record-compose`, the Android SDK's reader of Compose: the app sets `rrmobile.compose=true` in `android/gradle.properties`, or gives the Expo config plugin `compose: true`.
- **iOS:** each pod adds the Swift package with React Native's `spm_dependency`. With `RRMOBILE_IOS_SDK_PATH` set to the repo's root in the app's `Podfile`, it is the local package; without it, `https://github.com/rrmobile-io/rrmobile` at the pinned version.

The two example apps, [`apps/react-native`](../../apps/react-native/README.md) and [`apps/react-native-expo`](../../apps/react-native-expo/README.md), do both: the bare app by hand, the Expo app with a config plugin of its own.

## Build and test

From the repo root:

```sh
pnpm install
pnpm --filter @rrmobile/react-native-record --filter @rrmobile/react-native-upload typecheck
pnpm --filter @rrmobile/react-native-record --filter @rrmobile/react-native-upload test
```

`typecheck` checks the TypeScript against React Native 0.87, the oldest version the SDK supports. `test` runs the tests of the parts that need no device, such as how the options are written for the native SDKs. The native code is built by an app: `./gradlew :app:assembleDebug` in an app's `android` folder, and `xcodebuild` on its workspace after `pod install`. The apps' READMEs say how.

## Not done yet

- Nothing is published. The first release waits for native 0.2.0, which records Android Views and UIKit, and pins it.
- React Native's Swift Package Manager mode, with no CocoaPods.
- A build of the packages for npm. Today `main` points at the TypeScript sources, which Metro reads.
- A release: both packages are tagged `react-native-v<version>`, which the podspecs' `source` names, but how a release is made is not written yet.
- The pods are built and run only in debug, on React Native 0.89 (the bare app) and 0.88 (the Expo app). Release builds, archives and `USE_FRAMEWORKS=dynamic` are not tried.
- On iOS, React Native builds each pod with a Swift package in one shared folder, where two such pods clash, so the uploader's pod adds its Swift product to the recorder's pod, through React Native's `spm_dependency`. The recorder's pod also writes a module map where pods that depend on it look for one. Both lean on how React Native 0.88 and 0.89 move pods.
- Calls to the recorder's module while the uploader records report their errors under no recording, and JavaScript drops them.
