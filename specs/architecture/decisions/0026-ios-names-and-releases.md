---
title: "0026: The iOS SDK's names, and its releases"
description: The iOS SDK is published from this repo with Swift Package Manager as the products RRMobileRecorder and RRMobileUploader, with prebuilt XCFrameworks on each GitHub release; its first version, 0.1.0, was released on 2026-12-19, before the reading was checked on a device.
status: draft
date: 2026-12-18
---

# 0026: The iOS SDK's names, and its releases

The names in points 2 and 4 are replaced by [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert): the products and modules are `RRMobileRecord` and `RRMobileUpload`.

For the iOS SDK, this record replaces point 2 of [decision 0020](/architecture/decisions/0020-name-and-public-site). The package names of the Flutter SDK are still open; those of the React Native SDK are chosen in [decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges).

## Context

Decision 0020 left each SDK's package names to be chosen before its first release ([Open questions](/open-questions)). The iOS SDK is one Swift package at the repo's root, with the working names `RRMobile`, the recorder, and `RRMobileUploader`, the uploader ([decision 0009](/architecture/decisions/0009-repo-tooling-and-releases)). Nothing is published.

The module `RRMobile` holds a type named `RRMobile`. In Swift, the type then hides the module: an app with a type of its own named `Event` cannot write `RRMobile.Event` for the SDK's, because Swift looks for `Event` inside the type. This was checked with Swift 6.2 and 6.3. Only Swift 6.3 has a way around it, `RRMobile::Event`.

The trunk of CocoaPods, where pods are published, has been read-only since 2026-12-02: no new pod can be published there.

On 2026-12-18 the project owner chose the iOS SDK's names, where it is published, what its first release waits for, that its tests run on GitHub, and that the XCFrameworks are not signed.

## Decision

1. The iOS SDK is published from this repo with Swift Package Manager. An app adds the package `https://github.com/rrmobile-io/rrmobile`, whose identity is `rrmobile`. Nothing is published to CocoaPods.
2. The recorder's product and module is `RRMobileRecorder`, and the uploader's stays `RRMobileUploader`. The types keep their names, as on Android ([decision 0025](/architecture/decisions/0025-android-names-and-maven-central)): an app imports `RRMobileRecorder` and calls `RRMobile.record`, and `RRMobileRecorder.Event` names the SDK's `Event` whatever the app's own types are.
3. A release is a plain version tag on `main`, such as `0.1.0` ([decision 0009](/architecture/decisions/0009-repo-tooling-and-releases)). The recorder and the uploader have one version.
4. Each release also has a prebuilt XCFramework of each module, `RRMobileRecorder.xcframework` and `RRMobileUploader.xcframework`, attached to its GitHub release, for apps that do not use Swift Package Manager. They are built for iOS devices and the simulator, for distribution (with library evolution), and each carries its privacy manifest. They are not signed. The release notes give each file's SHA-256 checksum.
5. A GitHub workflow builds the XCFrameworks when a plain version tag is pushed. It stops unless the tag names the version the SDK declares and points at a commit on `main`. It runs the unit tests, builds the frameworks and creates the GitHub release. It holds no secret but GitHub's own token, with the permission to write releases, pins every action to the commit of a release, and restores no build state from an earlier run.
6. A second GitHub workflow runs the SDK's unit tests on a simulator and builds the XCFrameworks as a release does, for every pull request and every push to `main` that changes `sdks/ios`, `Package.swift` or the workflow. A change to nothing but Markdown files in `sdks/ios` is skipped, because it builds nothing. It can only read the repo and holds no secret.
7. The first version is `0.1.0`. It is below 1.0 because v1 is not complete: the rules for an app's own UIKit screens are part of v1 ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)) and are not written yet. The guide tells apps to depend on it with `.upToNextMinor(from: "0.1.0")`, because Swift Package Manager's `from:` takes any later 0.x version, and a 0.x version may change the API.
8. The first release waits for the device check ([open question 1](/open-questions)): the reading is shown on an iPhone, and the time a reading takes on the main thread is measured in a release build there. It does not wait for App Review. Whether App Review accepts the SDK is known once an app with it has been reviewed, and the guide says so until then. The project owner released 0.1.0 on 2026-12-19, before the device check, which is still to be done.

## Consequences

- The package is known by its address. Moving it to a repo of its own later would change the address, and with a new repo name the identity too, in every app that uses it. If it moves, it moves before 1.0. Its tags stay in this repo, because apps resolve their versions from them.
- Swift Package Manager downloads the whole repo, with its history, to build the package: about 2 MB on 2026-12-18. Large files are kept out of the repo.
- Swift Package Manager reads a tag as soon as it is pushed, and the workflow cannot take it back. The tests pass on `main` before a tag is pushed, a tag is never moved or deleted, and a mistake in a release is fixed by the next version.
- The SDK declares its version twice: `RRMobile.version` in the recorder and the uploader's own copy, which it sends in each recording's metadata. A release changes both first, then pushes the tag.
- Renaming the module changes `Package.swift`, the example app, the guide and the platform page in the same change.
- The uploader keeps a type of the module's name, so `RRMobileUploader.UploaderOptions` does not compile either. Its public types are few and specific (`UploaderOptions`, `MetaValue`, `AllowedRedirects` and `RRMobileUploaderError`), so an app is not expected to need their module's name.
- A module interface names each type by its module, and in the uploader's interface `RRMobileUploader.MetaValue` would find the type, not the module: the uploader's XCFramework did not build. The XCFrameworks are built with Swift's `-alias-module-names-in-module-interface`, which names each module in the interface by an alias. Apps built with Swift 6.2 and 6.3 were checked to use them.
- Built for distribution, an enum of the SDK's may gain cases in a later version. An app that uses the XCFrameworks needs an `@unknown default` case in a `switch` over one, such as `Annotation`. An app that builds the package from source does not.
- The XCFrameworks are built with the Xcode the workflows name, and the release notes say which. An app needs that Xcode or a later one to use them.
- Xcode shows an unsigned XCFramework as not signed, and builds with it. Nothing tells an app's developer who made the files but the GitHub release they come from and the checksums in its notes. Signing them later, with a self-signed certificate or an Apple Distribution certificate, is a new decision: Xcode then records the signer from that version on, and the release workflow holds the certificate as a secret.
- The React Native SDK, which wraps the published iOS SDK ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)), can get it through Swift Package Manager or the XCFrameworks. Which one is decided with that SDK.
