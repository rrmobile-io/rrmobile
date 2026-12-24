---
title: "0025: The Android SDK's names, and Maven Central"
description: The Android SDK is published to Maven Central as io.rrmobile.android:recorder and io.rrmobile.android:uploader, in the Kotlin packages io.rrmobile.android and io.rrmobile.android.uploader; its first version is 0.1.0.
status: draft
date: 2026-12-18
---

# 0025: The Android SDK's names, and Maven Central

The names in points 2 and 3 are replaced by [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert): the artifacts are `io.rrmobile.android:record` and `io.rrmobile.android:upload`, and the uploader's package is `io.rrmobile.android.upload`.

For the Android SDK, this record replaces point 2 of [decision 0020](/architecture/decisions/0020-name-and-public-site). The package names of the other SDKs are still open.

## Context

Decision 0020 made `rrmobile` the project's name and left each SDK's package names to be chosen before its first release ([Open questions](/open-questions)). Until then the Android SDK used the placeholder package `com.example.rrmobile`, and nothing was published.

On 2026-12-18 the project owner chose the Android SDK's names, where it is published and its first version. The project owns the domain `rrmobile.io`, which serves its website ([decision 0020](/architecture/decisions/0020-name-and-public-site)).

## Decision

1. The Android SDK is published to Maven Central, under the namespace `io.rrmobile`. The domain `rrmobile.io` proves the namespace is the project's.
2. Its Maven group is `io.rrmobile.android`. The recorder is the artifact `recorder` and the uploader the artifact `uploader`: an app depends on `io.rrmobile.android:recorder` and `io.rrmobile.android:uploader`. A later artifact of the Android SDK, such as the Coil module, joins the same group.
3. The recorder's Kotlin package is `io.rrmobile.android`, and the uploader's is `io.rrmobile.android.uploader`. Each artifact's Android namespace is its package. The class names stay as they are, such as `RRMobile` and `RRMobileUploader`.
4. The first version is `0.1.0`, released with the tag `android-v0.1.0` ([decision 0009](/architecture/decisions/0009-repo-tooling-and-releases)). It is below 1.0 because v1 is not complete: Android Views are part of v1 ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)) and are not recorded yet.
5. A GitHub workflow builds a release when an `android-v` tag is pushed. It stops unless the tag names the version the SDK's build declares and points at a commit on `main`. It runs the unit tests, signs the artifacts and uploads them to Maven Central, where the project owner publishes them by hand.
6. The token for Maven Central and the signing key are kept as secrets in GitHub, never in the repo. The workflow that holds them pins every action to the commit of a release, not to a tag that can move, and restores no build state from an earlier run.

## Consequences

- The Android code of the Flutter and React Native SDKs can have packages of its own under `io.rrmobile`, beside `io.rrmobile.android`.
- Each version is uploaded once. Maven Central does not take a version back or replace it, so a mistake in a release is fixed by the next version.
- The SDK's build declares the version in `sdks/android/gradle.properties`. A release changes it there first, then pushes the tag.
- The build uses the Gradle plugin `com.vanniktech.maven.publish` to describe, sign and upload the artifacts, with their sources and documentation.
- The published artifacts depend on the libraries the SDK is built with: the recorder on the Compose BOM `2026.12.00` and on Kotlin's standard library 2.4. Gradle gives an app the newest version that any dependency asks for, so as built, an app that adds the SDK moves to Compose 1.13. The minimum Compose version is still open ([Android](/platforms/android#to-be-decided)).
