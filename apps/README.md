# apps

Example apps for trying and testing the SDKs. Each app is a small, real app on one platform and toolkit that installs the SDK from this repo and records itself.

## Apps

| App               | Platform and toolkit         | SDK under test      | Notes                                                                                  |
| ----------------- | ---------------------------- | ------------------- | -------------------------------------------------------------------------------------- |
| `android-compose` | Android, Jetpack Compose     | `sdks/android`      | The first app to build. A catalog of every Compose element plus a realistic shop flow. |
| `android-xml`     | Android, Views (XML layouts) | `sdks/android`      | Android Views are outside v1, so nothing is recorded until the SDK supports them.      |
| `react-native`    | React Native                 | `sdks/react-native` | Depends on Android Views and UIKit support in the native SDKs.                         |
| `flutter`         | Flutter                      | `sdks/flutter`      |                                                                                        |

There is no iOS app yet. SwiftUI is a v1 toolkit, so `ios-swiftui` is the obvious next one.

## Services

Not example apps, and not named after a platform. The rules below are for apps; a service follows its own README.

| Service             | What it is                                                                                                                                                                                           |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `collector-service` | An internal backend for development. Receives recordings from an SDK, stores them, runs the converter from `sdks/converter` and replays them in an admin UI. Spec: `work/collector-service/spec.md`. |
| `website`           | The public site at www.rrmobile.io, with the spec site under `/docs` and a live demo of `android-compose`. Deployed to GitHub Pages. Spec: `work/website/spec.md`.                                   |

## Adding an app

1. Name the folder `<platform>-<variant>`, for example `ios-swiftui`, `android-compose-navigation` or `flutter-web-view`. The variant says what makes this app different from the others.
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
