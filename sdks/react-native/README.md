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

## Lint and format

[ESLint](https://eslint.org) finds what is likely wrong in the TypeScript code, with its recommended rules and those of [typescript-eslint](https://typescript-eslint.io), and [Prettier](https://prettier.io) lays it out, with its defaults. CI runs both. From the repo root:

```sh
pnpm --filter "./sdks/react-native/*" format
pnpm --filter "./sdks/react-native/*" lint
```

`format` lays the code out, and `lint` checks it and changes nothing. The rules of both packages are in `eslint.config.js`. One is not a default: a file of the source has at most 400 lines. Where the code breaks one on purpose, a comment beside it turns the rule off and says why.

The native code has the tools of its platform. CI runs them in the workflows `native-kotlin` and `native-swift`:

- Kotlin: ktlint and detekt, as in the [Android SDK](../android/README.md#lint-and-format), with the same rules. The packages build only inside an app, so the two run from a small Gradle build in `.agents/skills/repo-check/kotlin`, which also checks the Flutter SDK. The `build.gradle` files are Groovy, which neither tool reads.
- Swift: swift-format, as in the [iOS SDK](../ios/README.md#lint-and-format), with its defaults.
- Objective-C++: [clang-format](https://clang.llvm.org/docs/ClangFormat.html), which comes with Xcode too, with React Native's own style, in `.clang-format`.

From the repo root, these lay the code out:

```sh
sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintFormat
xcrun swift-format format --in-place --recursive --parallel sdks/react-native
xcrun clang-format -i sdks/react-native/*/ios/*.{h,mm}
```

And these check it:

```sh
sdks/android/gradlew -p .agents/skills/repo-check/kotlin ktlintCheck detekt
xcrun swift-format lint --strict --recursive --parallel sdks/react-native
xcrun clang-format --dry-run --Werror sdks/react-native/*/ios/*.{h,mm}
```

What detekt found when it was added is listed in `detekt-baseline.xml` in that folder, and does not fail. Do not add to the list: fix what a change brings, or suppress it in the code with `@Suppress("RuleName")` and a reason. After fixing something that is listed, take it out with the task `detektBaseline`, and check that the list only got shorter. A function on the list may not grow either, as in the [Android SDK](../android/README.md#lint-and-format).

## Release

A release is a tag `react-native-v<version>` on `main`, for both packages at once. npm takes each version once and never takes it back, so a mistake is fixed by the next version.

1. Release the native SDKs the packages pin, if they are not out: `rrmobileAndroidVersion` in each `android/build.gradle` and `rrmobile_ios_version` in each podspec.
2. Change the version with `pnpm release:version react-native <version>`, from the repo root. It also closes the [changelog](CHANGELOG.md). It changes both `package.json` files, and pins the native SDKs' versions in this repo. Merge the change to `main`.
3. The project owner pushes the tag. A tag is never moved or deleted. The pods take their sources from it.
4. The [`react-native-release`](../../.github/workflows/react-native-release.yml) workflow checks that the tag names both versions and points at a commit on `main`, and that the pinned native SDKs are released: the three Android artifacts on Maven Central, and the iOS SDK's tag in this repo. It runs the type check and the tests, packs both packages and stages them on npm. Staged, they cannot be installed yet.
5. The project owner approves each staged version on npmjs.com, under the package's Staged Packages, or with `npm stage list <package>` and `npm stage approve <stage-id>`, the recorder first. npm asks for their 2FA. Only then is the version published.

The workflow holds no npm token. npm trusts it through GitHub's OIDC token, by the repo `rrmobile-io/rrmobile` and the file `react-native-release.yml`, and lets it stage and nothing else. Only its second job can ask for that token, and that job installs nothing: it stages the tarballs the first job tested and packed.

### The first version

npm sets trusted publishing on a package that already exists, so the first version of each package, 0.2.0, is published by hand, from the release commit, in the npm organization `rrmobile`: `pnpm pack` in each package's folder, which writes the recorder's version where the uploader says `workspace`, then `npm publish` of the tarball, the recorder first. The workflow's run for that version's tag tests the commit, finds the versions on npm and stages nothing.

Before the first release the workflow stages, for each of the two packages:

1. In the package's settings, under Publishing access, choose Require two-factor authentication and disallow tokens.
2. Right before that release's tag is pushed, add the trusted publisher. npm drops a trusted publisher that has not published within 2 days of being added:

   ```sh
   npm trust github @rrmobile/react-native-record --repo rrmobile-io/rrmobile --file react-native-release.yml --allow-stage-publish
   npm trust github @rrmobile/react-native-upload --repo rrmobile-io/rrmobile --file react-native-release.yml --allow-stage-publish
   ```

## The iOS pods

On iOS, React Native builds each pod with a Swift package in one shared folder, where two such pods clash, so the uploader's pod adds its Swift product to the recorder's pod, through React Native's `spm_dependency`. The recorder's pod also writes a module map where pods that depend on it look for one. Both follow how React Native 0.88 and 0.89 move pods.
