---
name: release-version
description: Gives an SDK, the converter or local-replay a new version and prepares its release - changes every place the version is written, updates the native SDKs a package pins, closes the changelog and opens the pull request. Use when asked to bump, change or prepare a version or a release of android, ios, flutter, react-native, kmp, convert or local-replay, or when the repo check says that two places disagree about a version.
---

# release-version

Each SDK, the converter and `local-replay`, the published collector, has a version of its own ([decision 0014](../../../specs/architecture/decisions/0014-versions-license-and-working-name.md)). It is written in up to a dozen files, and one command changes them all.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Choose the version

`pnpm release:version` lists what each one carries, and what it uses of the others. If the project owner did not name the version, propose one from what changed since the last release, and ask. A version is three numbers and is never used twice.

## Step 2: Finish the changelog

What changed for an app is in the SDK's `CHANGELOG.md`, under `## Unreleased`, where each pull request added its part (`AGENTS.md`, Rules). Flutter has one for each package, because pub.dev shows them apart.

- Compare it with the history since the last tag: `git log <last tag>..origin/main -- sdks/<sdk>`. Add what is missing, and take out what no app notices.
- A new version of a pinned native SDK is a change too. Say which one, and what it brings.
- A breaking change comes first, and says what an app has to change. A change that records more than before says so, because an app may have to mask it.

## Step 3: Change the version

```
pnpm release:version <sdk> <version>
```

The command gives `Unreleased` the version's number, and stops when nothing is written there.

`<sdk>` is `android`, `ios`, `flutter`, `react-native`, `kmp`, `convert` or `local-replay`. For example, `pnpm release:version android 0.2.1`.

- React Native, Flutter and Kotlin Multiplatform pin native SDKs. The command pins the versions this repo has at that time. So when a native SDK gets a new version too, change that one first.
- A new version of a native SDK does not change the packages that pin it. They take it with their own next version.
- The converter that Flutter and Kotlin Multiplatform use is not changed: `pnpm release:version` shows it, and a person moves it after testing the new one. In Flutter the hash of its file stands beside the address, in `web_port.dart`. In Kotlin Multiplatform it is a range in `gradle/libs.versions.toml`, and below 1.0 a new minor version is outside the range. After moving that range, delete `build/wasm` in `sdks/kmp` and in `apps/kmp`, and run `./gradlew kotlinWasmUpgradeYarnLock` in both.
- `local-replay` has the converter built in, from this repo. A new converter reaches the people who run it with its own next version.
- After React Native, run `pod install` in `apps/react-native/ios`. Its `Podfile.lock` holds checksums, which the command cannot write.

It also changes the version in the guide: the lines an app copies to install the SDK, and the API page.

## Step 4: Bring the docs up to date

The docs are part of the release, in the same pull request. The command lists the lines that name the old version, or that say something is not released.

- **The guide** (`specs/guide/<sdk>`, or `specs/guide/replay.md` for the converter) describes the new version as released. Take out "in the next release", write every example in the form that is new, and check that the API page has every public call, option and type that is new, and none that is gone. `pnpm check` fails while a page still says that something is not out.
- **Everything else on the list:** the SDK's README, the README at the root, `specs/guide/index.md` and the notes in `apps/website/src/lib/content.ts`. What says something about another SDK is changed when that one is released.
- **A page that is still a draft** is not on the site. When the release is the first to hold what it describes, ask the project owner whether to accept it.

The site is published when the pull request is merged, so the tag is pushed soon after.

## Step 5: Check it and open the pull request

Run `pnpm check` and the SDK's tests (`AGENTS.md`, Commands). Then check what the tests do not:

- **The packages.** Build each one as it is published, without publishing it:
  - Android and Kotlin Multiplatform: `./gradlew publishToMavenLocal -PsignAllPublications=false -Dmaven.repo.local=<folder>`. Every `.pom` names the new version, and the Android SDK's where it is pinned.
  - React Native and the converter: `pnpm pack`. The uploader names the recorder by its version, not by `workspace`.
  - Flutter: `fvm flutter pub publish --dry-run` in each package, after the commit, because it warns about changed files that are not committed. For the uploader it also names two things that are meant: the exact version of the recorder, and the override that takes it from its folder.
- **The guide's examples.** Compile each Kotlin, Swift, Dart or TypeScript example that changed, in a test file you delete afterwards.
- **The converter.** Pack it, and convert the same recordings with it and with the version on npm. A difference the changelog does not name is a mistake.
- **The tags.** `node .agents/skills/release-version/scripts/version.mjs --tag <tag>` passes for every tag to come.

Do the security review, and open a pull request with nothing else in it. One pull request can hold several SDKs that are released together.

## Step 6: The release

The project owner pushes the tags, after the pull request is merged. Never create or push a tag unless asked. A tag is never moved or deleted, and no registry takes a version back.

Before the first tag:

- Every workflow has passed on the merged commit, the iOS ones included.
- The GitHub environment `pub.dev` has the project owner as a required reviewer. Without one, a Flutter tag publishes at once.
- Automated publishing is on for both Flutter packages on pub.dev, and npm still trusts the release workflow of each package. Only the project owner can see these.

When several are released together, they go in this order. Start the second group when everything it needs from the first can be installed:

| Order | Tag                       | What the project owner does                       |
| ----- | ------------------------- | ------------------------------------------------- |
| 1     | `android-v<version>`      | Publishes the upload in the Central Portal        |
| 1     | `<version>`, for iOS      | Nothing: it is out as soon as the tag is pushed   |
| 1     | `convert-v<version>`      | Approves it on npm                                |
| 2     | `react-native-v<version>` | Approves both packages on npm, the recorder first |
| 2     | `flutter-v<version>`      | Approves the job in the environment `pub.dev`     |
| 2     | `kmp-v<version>`          | Publishes the upload in the Central Portal        |

`local-replay` has the converter built in and goes at any time. Each SDK's README says under "Release" what its workflow does and what is done by hand, and the converter's is in `sdks/convert/DEVELOPMENT.md`. The workflow runs this skill's script with `--tag`, and stops when the tag and any place disagree, or when something is still under `Unreleased`.

When a workflow fails before anything is published, run it again if the cause was outside the repo. Otherwise fix it and release the next version.

The workflow also makes the tag's GitHub release, with what the changelog says about the version. It is a draft for Android, Kotlin Multiplatform, React Native, the converter and `local-replay`, whose versions wait for the project owner: they publish the draft once the version is out, and leave "Set as the latest release" off. For iOS and Flutter it is public at once.

## Step 7: After the release

- Every package is on its registry at the new version, and the site shows it.
- A new app outside this repo installs each SDK from its registry, as the Install page says, and records.
- The draft GitHub releases are published.

## When a version is written in a new place

First see whether the code can read it from where it already is. If it cannot, add the place to the list in [`scripts/version.mjs`](scripts/version.mjs). The repo check then compares it with the others.
