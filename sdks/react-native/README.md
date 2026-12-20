# React Native SDK

Records React Native screens through the [Android](../android/README.md) and [iOS](../ios/README.md) SDKs, which it wraps ([decision 0004](../../specs/architecture/decisions/0004-react-native-wraps-native.md)). It has no capture code of its own: React Native draws with Android Views and UIKit views, and the native SDKs read them, React Native's own views included ([feature spec 010](../../specs/feature-specs/010-react-native-views.md)). Specs: [`specs/platforms/react-native.md`](../../specs/platforms/react-native.md) and [decision 0032](../../specs/architecture/decisions/0032-react-native-packages-and-bridges.md).

## Packages

| Package                          | npm name                          | What it is                                                                                                     |
| -------------------------------- | --------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| [`recorder`](recorder/README.md) | `@rrmobile/react-native-recorder` | The recorder's TypeScript API, the four markers, the screen name helpers and the Expo config plugin            |
| [`uploader`](uploader/README.md) | `@rrmobile/react-native-uploader` | The uploader: starts the native uploader, which sends the recording to a backend. Needs the recorder beside it |

Each is a Turbo Module made with React Native's codegen, with Kotlin on Android and a Swift class behind an Objective-C++ module on iOS. The recorder's markers are a Fabric component. React Native 0.87 and later, the New Architecture only, and Expo SDK 58 and later in a development build.

## Native SDKs

While the SDK is built in this repo, both packages use the native SDKs from their sources, so a change React Native needs in a native SDK lands in the same commit:

- **Android:** each package depends on `io.rrmobile.android:recorder` or `:uploader`. The app's `settings.gradle` includes `sdks/android` as a build, which takes their place.
- **iOS:** each pod adds the Swift package with React Native's `spm_dependency`. With `RRMOBILE_IOS_SDK_PATH` set to the repo's root in the app's `Podfile`, it is the local package; without it, `https://github.com/rrmobile-io/rrmobile` at the pinned version.

The two example apps, [`apps/react-native`](../../apps/react-native/README.md) and [`apps/react-native-expo`](../../apps/react-native-expo/README.md), do both: the bare app by hand, the Expo app with a config plugin of its own.

## Build and test

From the repo root:

```sh
pnpm install
pnpm --filter @rrmobile/react-native-recorder --filter @rrmobile/react-native-uploader typecheck
pnpm --filter @rrmobile/react-native-recorder --filter @rrmobile/react-native-uploader test
```

`typecheck` checks the TypeScript against React Native 0.87, the oldest version the SDK supports. `test` runs the tests of the parts that need no device, such as how the options are written for the native SDKs. The native code is built by an app: `./gradlew :app:assembleDebug` in an app's `android` folder, and `xcodebuild` on its workspace after `pod install`. The apps' READMEs say how.

## Not done yet

- Nothing is published. The first release waits for native 0.2.0, which records Android Views and UIKit, and pins it.
- Web views: no `recordWebView` yet ([React Native](../../specs/platforms/react-native.md#to-be-decided)).
- React Native's Swift Package Manager mode, with no CocoaPods.
- A build of the packages for npm. Today `main` points at the TypeScript sources, which Metro reads.
- A tag for a React Native release. The podspecs' `source` names `react-native-v<version>`, which no release uses yet.
- The pods are built and run only in debug, on React Native 0.89 (the bare app) and 0.88 (the Expo app). Release builds, archives and `USE_FRAMEWORKS=dynamic` are not tried.
- On iOS, React Native builds each pod with a Swift package in one shared folder, where two such pods clash, so the uploader's pod adds its Swift product to the recorder's pod, through React Native's `spm_dependency`. The recorder's pod also writes a module map where pods that depend on it look for one. Both lean on how React Native 0.88 and 0.89 move pods.
- On Android, the Android SDK's Compose test libraries, which it adds to its own debug build, come along when it is built from source. The packages leave them out for now; the Android SDK should keep them to its tests.
- Calls to the recorder's module while the uploader records report their errors under no recording, and JavaScript drops them.
