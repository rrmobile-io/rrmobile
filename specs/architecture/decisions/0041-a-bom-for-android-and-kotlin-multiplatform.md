---
title: "0041: A BOM for Android and for Kotlin Multiplatform"
description: The Android SDK and the Kotlin Multiplatform SDK each publish a bill of materials to Maven Central, so an app writes one version, and the docs show which versions of the SDKs go together.
status: draft
date: 2026-12-25
---

# 0041: A BOM for Android and for Kotlin Multiplatform

This record adds one artifact to the three of [decision 0040](/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact) and one to the five of [decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk). The rule that each platform has its own version ([decision 0014](/architecture/decisions/0014-versions-license-and-working-name), point 2) stays.

## Context

An Android app adds up to three artifacts of the SDK, and a Kotlin Multiplatform app up to five. Each line names the same version, and an update has to change every line.

Gradle already mends most of a mix. `upload` and `record-compose` bring `record` in their own version or a newer one, and `record` moves an older `record-compose` up ([decision 0040](/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact), point 8). One mix is left: a newer `record` with an older `upload`.

Which versions of the different SDKs go together was written in each SDK's changelog, and on no one page. A Kotlin Multiplatform app for iOS needs to know it: it adds the iOS SDK's Swift package itself.

On 2026-12-25 the project owner asked for a BOM and a table of versions.

## Decision

1. The Android SDK publishes `io.rrmobile.android:bom`, from `sdks/android/bom`. It names `record`, `record-compose` and `upload` in its own version.
2. The Kotlin Multiplatform SDK publishes `io.rrmobile.kmp:bom`, from `sdks/kmp/bom`. It names the five artifacts in its own version, and the three of the Android SDK in the version the release pins, for an app that adds one of them in its Android code.
3. A BOM has the version of the artifacts it names and is released with them, by the same tag.
4. A BOM holds no code and brings nothing into an app. It is optional: an app can go on naming a version on each line.
5. A new artifact of either SDK is added to its BOM in the same change.
6. The first BOMs come with the next version of each SDK. Versions 0.2.1 of Android and 0.2.0 of Kotlin Multiplatform have none.
7. The guide's overview has a table of the newest version of each SDK, with the Android and iOS SDK that belong to it. The release command changes it.

## Turned down

- **One version number for every SDK.** A fix in one would release them all, with nothing new in the others, and an app could still mix two versions.
- **One BOM for everything.** It would need a version of its own that says nothing about the SDK in it, and npm, pub.dev and Swift Package Manager read no BOM.
- **A BOM in place of the constraint in `record`.** The constraint also helps an app that does not use the BOM.

## Consequences

- An app that uses the BOM changes one line to update.
- Nothing at build time holds the iOS SDK of a Kotlin Multiplatform app to the right version. The table says which one it is, and the SDK checks when the app runs.
