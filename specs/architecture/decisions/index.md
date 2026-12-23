---
title: Decisions
description: The record of what was decided for rrmobile, and why.
status: accepted
---

# Decisions

Each record states one decision, the reason for it and what follows from it. Records are numbered in the order they were made and are not edited after they are accepted. To change a decision, add a new record that replaces the old one and mark the old one `deprecated`.

| No.                                                                            | Decision                                                                                                                                                    |
| ------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [0001](/architecture/decisions/0001-specs-in-the-repo)                         | Specs live in the repo and are published from it (a consequence replaced by 0029)                                                                           |
| [0002](/architecture/decisions/0002-no-shared-code)                            | No shared code between SDKs                                                                                                                                 |
| [0003](/architecture/decisions/0003-wireframe-format-and-converter)            | Own wireframe format, converted to rrweb for replay                                                                                                         |
| [0004](/architecture/decisions/0004-react-native-wraps-native)                 | React Native wraps the native SDKs (point 3 replaced by 0034)                                                                                               |
| [0005](/architecture/decisions/0005-callback-and-uploader-plugins)             | Delivery through a callback and uploader plugins                                                                                                            |
| [0006](/architecture/decisions/0006-structure-only-no-pixels)                  | Structure only: no pixels, network images by URL (deprecated, replaced by 0016)                                                                             |
| [0007](/architecture/decisions/0007-default-masking)                           | Default masking: typed input and keyword matches                                                                                                            |
| [0008](/architecture/decisions/0008-v1-scope-and-order)                        | v1 scope and build order (point 2 replaced by 0021)                                                                                                         |
| [0009](/architecture/decisions/0009-repo-tooling-and-releases)                 | Repo tooling and release tags                                                                                                                               |
| [0010](/architecture/decisions/0010-api-follows-rrweb-record)                  | The SDK API follows rrweb's record API (draft)                                                                                                              |
| [0011](/architecture/decisions/0011-rrweb-event-envelope)                      | Events use rrweb's envelope and numbers (draft)                                                                                                             |
| [0012](/architecture/decisions/0012-uploader-wraps-recorder)                   | Uploaders wrap the recorder and speak the rrweb Cloud protocol                                                                                              |
| [0013](/architecture/decisions/0013-converter-typescript-library)              | The converter is a TypeScript library for the unmodified rrweb player (draft)                                                                               |
| [0014](/architecture/decisions/0014-versions-license-and-working-name)         | Versions, license and working name (draft; points 7 and 8 replaced by 0020)                                                                                 |
| [0015](/architecture/decisions/0015-uploader-transport-and-queue)              | The uploader sends by WebSocket, then POST, from a queue in memory                                                                                          |
| [0016](/architecture/decisions/0016-vector-drawings-by-their-paths)            | Structure only: no pixels, network images by URL, vector drawings by their paths; replaces 0006 (narrowed by 0023, 0031 and 0035)                           |
| [0017](/architecture/decisions/0017-drawings-made-in-code)                     | Drawings made in code are recorded as paths, and controls as they look                                                                                      |
| [0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)      | Moving progress indicators hold a still frame, and round ones turn in the replay                                                                            |
| [0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb)             | Web pages in a web view are recorded with rrweb, and replayed in the app's screen                                                                           |
| [0020](/architecture/decisions/0020-name-and-public-site)                      | The name rrmobile, and a public site at rrmobile.io (draft; point 2 replaced by 0025 for Android, 0026 for iOS, 0032 for React Native and 0036 for Flutter) |
| [0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)             | Android Views and UIKit are recorded in v1, and the Android SDK stays one SDK                                                                               |
| [0022](/architecture/decisions/0022-decisions-internal-docs-open-with-a-guide) | Decisions are internal, and the docs open with a guide (a consequence replaced by 0029)                                                                     |
| [0023](/architecture/decisions/0023-small-one-color-pictures-on-ios)           | On iOS, a small one-color picture is recorded with its pixels                                                                                               |
| [0024](/architecture/decisions/0024-one-color-pictures-up-to-36-points)        | On iOS, a one-color picture is recorded with its pixels up to 36 points; changes the limit of 0023                                                          |
| [0025](/architecture/decisions/0025-android-names-and-maven-central)           | The Android SDK is published to Maven Central as `io.rrmobile.android` (draft)                                                                              |
| [0026](/architecture/decisions/0026-ios-names-and-releases)                    | The iOS SDK is published with Swift Package Manager as `RRMobileRecorder` and `RRMobileUploader`, with XCFrameworks (draft)                                 |
| [0027](/architecture/decisions/0027-a-page-can-be-internal)                    | A page can be internal with `internal: true`; how to read the specs and the principles are internal (draft)                                                 |
| [0028](/architecture/decisions/0028-converter-on-npm)                          | The converter is published to npm as `@rrmobile/converter`; the owner approves each staged release (draft)                                                  |
| [0029](/architecture/decisions/0029-unpublished-links-as-text)                 | A published page names no decision, and shows a link to an unpublished page as its text (draft)                                                             |
| [0030](/architecture/decisions/0030-feature-pages-for-developers)              | Feature pages are for developers, and each feature's spec is internal (draft)                                                                               |
| [0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views) | In Android Views, a small one-color vector drawable is recorded with its pixels (draft)                                                                     |
| [0032](/architecture/decisions/0032-react-native-packages-and-bridges)         | The React Native SDK is two npm packages, Turbo Modules over the native SDKs, with a config plugin for Expo (draft)                                         |
| [0033](/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it)     | The Flutter SDK reads a screen by having Flutter paint it into a recorder (draft)                                                                           |
| [0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app)      | On Android and iOS the native SDK records a Flutter app, with the Flutter SDK as its guest; replaces point 3 of 0004 (draft)                                |
| [0035](/architecture/decisions/0035-icon-fonts-in-flutter)                     | In Flutter, an icon of an icon font is recorded by its outlines, and by its pixels when they cannot be read (draft)                                         |
| [0036](/architecture/decisions/0036-flutter-packages-platforms-and-versions)   | The Flutter SDK is two pub packages, for six platforms, from Flutter 3.44 (draft)                                                                           |
| [0037](/architecture/decisions/0037-rrweb-records-a-flutter-app-on-the-web)    | On the web rrweb records a Flutter app, with the Flutter SDK as its guest and the converter in the browser; replaces point 13 of 0034 for the web (draft)   |
