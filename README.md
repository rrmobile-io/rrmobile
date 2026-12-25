# rrmobile

Session replay for mobile apps that records UI structure, not pixels.

**Status: early development.** Released are the Android SDK (`io.rrmobile.android` on Maven Central), which records Jetpack Compose and Android Views, the iOS SDK (a Swift package from this repo), which records SwiftUI and UIKit, the React Native SDK (`@rrmobile/react-native-record` and `@rrmobile/react-native-upload` on npm), the Flutter SDK (`rrmobile_record` and `rrmobile_upload` on pub.dev), the Kotlin Multiplatform SDK (`io.rrmobile.kmp` on Maven Central), which records Compose Multiplatform, and the converter (`@rrmobile/convert` on npm), which turns their recordings into rrweb events. Each SDK's `CHANGELOG.md` says what its versions change. Below 1.0 the API and the wireframe format can still change.

- **Specs** live in [`specs/`](specs/index.md) and are the source of truth. Start with [`specs/index.md`](specs/index.md).
- **SDK code** lives in `sdks/`, one folder per platform. The rrweb converter lives beside them in [`sdks/convert`](sdks/convert/README.md).
- **Example apps** for testing the SDKs live in [`apps/`](apps/README.md), together with the collector service that receives and replays recordings, and the website at www.rrmobile.io.

## Run it

This repo uses pnpm for everything written in JavaScript or TypeScript. Install once, from the repo root:

```shell
pnpm install
```

Every command below runs from the repo root unless it says otherwise.

### Collector service

Receives recordings, converts them and replays them in an admin UI at `http://localhost:4100`. More in [`apps/collector-service`](apps/collector-service/README.md).

```shell
pnpm --filter collector-service dev
```

With the service running, send it a made-up recording from a second terminal:

```shell
pnpm --filter collector-service sample
```

### Website

The public site, with the spec site under `/docs` and a live demo of the Android example app. More in [`apps/website`](apps/website/README.md).

```shell
pnpm --filter website dev
```

### Converter

The service uses the converter from source, so a change shows in the running service at once. More in [`sdks/convert`](sdks/convert/README.md).

```shell
pnpm --filter @rrmobile/convert test
pnpm --filter @rrmobile/convert typecheck
```

### Spec site

Preview the specs, drafts included:

```shell
pnpm docs:dev
```

Build the publishable site without draft pages:

```shell
pnpm docs:build
```

### Android

The Android projects use Gradle and need a JDK. On a Mac with Android Studio:

```shell
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
```

Install the example app on a running emulator or a connected phone, from [`apps/android`](apps/android/README.md):

```shell
./gradlew installDebug
```

Build and test the SDK, from [`sdks/android`](sdks/android/README.md):

```shell
./gradlew :record:assembleDebug
./gradlew :record:testDebugUnitTest
```

## Contributing

A change starts from the spec: read [`specs/principles.md`](specs/principles.md) and the spec page for what you are changing, and update the spec in the same change. Coding agents follow [`AGENTS.md`](AGENTS.md).

Before you commit:

```shell
pnpm check
pnpm format
```

`pnpm check` checks the repo's structure and links, and `pnpm format` formats the Markdown files. The git hooks run both for you, and check that the commit's title reads `type(scope): what changed` ([`AGENTS.md`](AGENTS.md#commits-and-pull-requests)).

## License

MIT, the license rrweb uses. See [LICENSE](LICENSE).
