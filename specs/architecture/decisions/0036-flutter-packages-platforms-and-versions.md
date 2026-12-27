---
title: "0036: The Flutter SDK's packages, platforms and versions"
description: The Flutter SDK is two pub packages, rrmobile_recorder and rrmobile_uploader, for Android, iOS, macOS, Windows, Linux and the web, from Flutter 3.44; its marker for an identifier is a string Key, a Semantics identifier or RRIdentifier.
status: draft
date: 2026-12-23
---

# 0036: The Flutter SDK's packages, platforms and versions

The names in point 1 are replaced by [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert): the packages are `rrmobile_record` and `rrmobile_upload`.

For the Flutter SDK, this record answers the two [open questions](/open-questions) on its minimum version and its package names, and replaces point 2 of [decision 0020](/architecture/decisions/0020-name-and-public-site) for Flutter.

## Context

The other three SDKs each have a recorder and an uploader, released apart ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)). A Flutter app can run on six platforms from one code base, and a Flutter package says which of them it supports.

The newest stable Flutter in December 2026 is 3.50, which the example app uses. From Flutter 3.47, Material and Cupertino are packages of their own, and an app on an older Flutter has only the copies inside `package:flutter`. The SDK uses neither copy ([decision 0033](/architecture/decisions/0033-flutter-reads-a-screen-by-painting-it)), so one SDK can serve apps on both sides of that change.

On 2026-12-23 the project owner answered an interview on the SDK.

## Decision

1. The SDK is two packages on pub.dev: `rrmobile_recorder` and `rrmobile_uploader`. The uploader depends on the recorder. Both are in `sdks/flutter`, each in a folder of its name.
2. Both support Android, iOS, macOS, Windows, Linux and the web. Flutter's own UI is read the same way on all six. On Android and iOS the native SDK owns the recording, sends it and records native content; on the other four the packages do everything in Dart, and native content is a placeholder ([decision 0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app)).
3. The minimum is Flutter 3.44. On iOS the minimum is iOS 17 and on Android API 24, the minimums of the native SDKs.
4. A release is tagged `flutter-v<version>`. The two packages share one version.
5. The example app, `apps/flutter`, uses FVM, which pins the Flutter version in `.fvmrc`. The SDK's own checks run with that version.
6. Windows and Linux are checked by CI, which builds the example app for both, and on virtual machines of the project owner's.
7. A wireframe's `identifier` comes from, in this order: the SDK's `RRIdentifier` widget, the `identifier` of a `Semantics` widget, and a `Key` that holds a string, such as `Key('pay')` or `ValueKey<String>('pay')`.
8. The meta event's `toolkit` is `material` or `cupertino` when the SDK finds the app's root widget by its name, `MaterialApp` or `CupertinoApp`, and `flutter` when it finds neither. It never asks the app.
9. Inside an ignore marker, Material's `RangeSlider` is found by its name, and by its shape where the name is another. It tells accessibility nothing about itself, so what it is cannot be read in the way of the other controls. The project owner chose this on 2026-12-27.

## Consequences

- An app adds one package for recording, and a second to send recordings to a server.
- A build with `--obfuscate` changes the names of classes, so its `toolkit` is `flutter`, and a `RangeSlider` is known by its shape. Nothing else in a recording depends on a name.
- The SDK cannot be checked on a Flutter version older than the one the example app pins without a second installed version. The minimum is checked before the first release.
- [Open questions](/open-questions) loses its question on package names, and its question on minimum versions keeps only Compose.
