---
name: release-version
description: Gives an SDK or the converter a new version and prepares its release - changes every place the version is written, updates the native SDKs a package pins, writes the changelog and opens the pull request. Use when asked to bump, change or prepare a version or a release of android, ios, flutter, react-native, kmp or convert, or when the repo check says that two places disagree about a version.
---

# release-version

Each SDK and the converter has a version of its own ([decision 0014](../../../specs/architecture/decisions/0014-versions-license-and-working-name.md)). It is written in up to a dozen files, and one command changes them all.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Choose the version

`pnpm release:version` lists what each one carries, and what it uses of the others. If the project owner did not name the version, propose one from what changed since the last release, and ask. A version is three numbers and is never used twice.

## Step 2: Change it

```
pnpm release:version <sdk> <version>
```

`<sdk>` is `android`, `ios`, `flutter`, `react-native`, `kmp` or `convert`. For example, `pnpm release:version android 0.2.1`.

- React Native, Flutter and Kotlin Multiplatform pin native SDKs. The command pins the versions this repo has at that time. So when a native SDK gets a new version too, change that one first.
- A new version of a native SDK does not change the packages that pin it. They take it with their own next version.
- The converter that Flutter and Kotlin Multiplatform use is not changed: `pnpm release:version` shows it, and a person moves it after testing the new one. In Flutter the hash of its file stands beside the address, in `web_port.dart`. In Kotlin Multiplatform it is a range in `gradle/libs.versions.toml`, and below 1.0 a new minor version is outside the range.
- After React Native, run `pod install` in `apps/react-native/ios`. Its `Podfile.lock` holds checksums, which the command cannot write.

## Step 3: Say what changed

- **Flutter:** the command adds an entry to both `CHANGELOG.md` files. Replace its TODO with what changed for an app. pub.dev shows it.
- Read the pages the command lists. Change those that describe what the release holds. A page that says a version is not released yet stays true until it is, and is changed after the release.

## Step 4: Check it and open the pull request

Run `pnpm check` and the SDK's tests (`AGENTS.md`, Commands), do the security review, and open a pull request with nothing else in it.

## Step 5: The release

The project owner pushes the tag, after the pull request is merged. Never create or push a tag unless asked. What a package pins is released before it: the converter and the native SDKs first. Each SDK's README says under "Release" what its workflow does and what is done by hand. The workflow runs this skill's script with `--tag`, and stops when the tag and any place disagree.

## When a version is written in a new place

First see whether the code can read it from where it already is. If it cannot, add the place to the list in [`scripts/version.mjs`](scripts/version.mjs). The repo check then compares it with the others.
