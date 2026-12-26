# apps

Example apps for trying and testing the SDKs. Each app is a small, real app on one platform and toolkit that installs the SDK from this repo and records itself.

## Apps

| App                 | Platform and toolkit                                     | SDK under test      | Notes                                                                                                                                                                                                                                        |
| ------------------- | -------------------------------------------------------- | ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `android`           | Android, Jetpack Compose and Android Views (XML layouts) | `sdks/android`      | A catalog of every element plus a realistic shop flow, each built with Compose and with Views. Its release build is shrunk by R8.                                                                                                            |
| `ios`               | iOS, SwiftUI and UIKit                                   | `sdks/ios`          | The same shop and catalog as `android`, each built with SwiftUI and with UIKit.                                                                                                                                                              |
| `react-native`      | React Native, bare (Community CLI)                       | `sdks/react-native` | The shop and all 16 catalog sections, checked on Android and iOS, with the rows that need native code of the app's own.                                                                                                                      |
| `react-native-expo` | React Native, Expo (SDK 58, Expo Router)                 | `sdks/react-native` | The same app as `react-native`, made the Expo way: a development build, Expo Router and Expo's own libraries, with a local Expo module for the native rows.                                                                                  |
| `flutter`           | Flutter, Material and Cupertino                          | `sdks/flutter`      | One app for Android, iOS, the web, macOS, Windows and Linux. The shop and the catalog are each built with Material and with Cupertino. It records itself with the Flutter SDK.                                                               |
| `kmp`               | Kotlin Multiplatform, Compose Multiplatform and SwiftUI  | `sdks/kmp`          | The shop and the catalog of `android`'s Compose side, written once for Android, iOS, the desktop and the web. Its iOS app starts in SwiftUI and has SwiftUI screens on the shared code. It records itself with the Kotlin Multiplatform SDK. |

## Services

Not example apps, and not named after a platform. The rules below are for apps; a service follows its own README.

| Service             | What it is                                                                                                                                                                                                  |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `collector-service` | A backend for development. Receives recordings from an SDK, stores them, runs the converter from `sdks/convert` and replays them in an admin UI. Published as `local-replay`, to npm and as a Docker image. |
| `website`           | The public site at www.rrmobile.io, with the spec site under `/docs` and a live demo of the example apps. Deployed to GitHub Pages.                                                                         |

## Adding an app

1. Name the folder after its platform, such as `android`, or `<platform>-<variant>` when the platform needs another app, for example `flutter-web-view`. The variant says what makes this app different from the others.
2. Add a `README.md` that says what the app tests and how to run it.
3. Add the app to the table above.

## Rules

- An app uses the SDK from `sdks/` in this repo by local path, never a published version. A change to an SDK can then be tried in its app in the same commit.
- An app never contains SDK logic. If an app needs something from the SDK, the SDK gets it.
- Apps are not published and have no release tags.
- Apps use fake data only: no real accounts, keys or personal data.
- Keep each app small. To test a different toolkit, library or screen type, add a new app or a new screen instead of growing one app without limit.

## Screens every app should have

So that the same things can be compared across platforms, each app should grow toward the same set of screens:

- text, buttons and images;
- a form with text inputs, to check default masking;
- a view with masking turned on and one with masking turned off;
- a long scrolling list;
- navigation between screens;
- a button that sends a custom event;
- content that becomes a placeholder, such as a map or a video;
- a web view showing a page that is recorded, with an input and a frame.

These match the first [conformance scenarios](../specs/conformance/index.md).
