---
title: "0040: The Android SDK's Compose reader is an artifact of its own"
description: The Android SDK reads Jetpack Compose from a third artifact, io.rrmobile.android:record-compose, which depends on Compose UI 1.10; the recorder itself no longer knows Compose, and an app with Compose screens adds the new artifact.
status: draft
date: 2026-12-24
---

# 0040: The Android SDK's Compose reader is an artifact of its own

This record adds a third artifact to the two of [decision 0025](/architecture/decisions/0025-android-names-and-maven-central), as [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert) names them. It changes how the recorder and Compose meet, which [feature spec 007](/feature-specs/007-android-views) set in its rule 40, and it answers [open question 4](/open-questions) for Jetpack Compose.

## Context

The Android recorder was one artifact that read both toolkits. It was compiled against Compose and did not depend on it, so an app built with Views alone got no Compose from it ([feature spec 007](/feature-specs/007-android-views), rule 40). When recording started it looked for Compose in the app and, where it found it, made its Compose reader.

That left three things open:

- **The Compose an app has was not checked by anything.** The reader reads some of Compose through members that are not public, and it does not compile against Compose 1.9 or older. With no dependency, an app on an older Compose built, and the reader failed or read less when the app ran. The lowest Compose was an open question.
- **Every app carried the Compose reader.** A React Native or Flutter app, or an app built with Views alone, got the reader, the Compose markers, the `RecordedWebView` composable and the keep rules for Compose's classes, and used none of them.
- **The Kotlin Multiplatform SDK already has the split.** Its Compose reader is `io.rrmobile.kmp:record-compose`, beside `io.rrmobile.kmp:record`, which has no Compose in it ([decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk)).

On 2026-12-23 and 2026-12-24 the project owner chose what follows.

## Decision

1. The Android SDK has a third artifact, `io.rrmobile.android:record-compose`, in `sdks/android/record-compose`. Its Kotlin package is `io.rrmobile.android.compose`: the package follows the artifact, as in the Kotlin Multiplatform SDK.
2. It holds everything that names a Compose type:
   - the reader of a Compose tree;
   - the privacy markers for Compose, the modifiers `rrBlock`, `rrIgnore`, `rrMask`, `rrUnmask` and `rrImageUrl`;
   - the composable `RecordedWebView`;
   - the keep rules for what the reader reads of Compose by name.
3. The recorder, `io.rrmobile.android:record`, keeps everything else: the recording, Android Views and their markers on `View`, web views (`recordWebView`, `RRWebView`, `WebViewOptions`), and the package `io.rrmobile.android`. Nothing in it reads Compose, and its artifact carries no keep rule for Compose but the name of the view that hosts a Compose tree. Its classes still carry one annotation of Compose's runtime, which the Compose compiler writes because the module's tests build Compose screens; nothing loads it.
4. `record-compose` depends on `record` and on Compose UI 1.10.0. Both are real dependencies. So the lowest Compose the SDK reads is 1.10, and the build holds an app to it: Gradle moves an app on an older Compose up to 1.10, and an app on a newer Compose keeps its own.
5. An app with Compose screens adds `record-compose`. An app built with Views alone adds `record`, and gets no Compose.
6. The recorder does not depend on `record-compose`. It finds the reader by its class name, once, when a recording starts.
7. In an app that has Compose and no reader, a view that hosts a Compose tree is recorded as a [placeholder](/format/wireframes#placeholder) labelled `compose`, and the recorder writes one warning to the log that names the artifact to add. `compose` joins the labels the format lists.
8. The three artifacts have one version and are released together. The recorder uses a reader of its own version only: with another version it records the placeholder of point 7 and says in the log which two versions it found. The recorder's artifact also carries a version constraint on `record-compose`, which brings nothing into an app and moves an older `record-compose` up to the recorder's version.
9. What the reader needs of the recorder, and the way the recorder finds the reader, is public in bytecode and is not API. It is in the package `io.rrmobile.android.internal` and marked with an annotation that a Kotlin caller must opt in to, `@RRMobileInternalApi`, as in the Kotlin Multiplatform SDK.
10. The other SDKs that record through the Android SDK:
    - **Kotlin Multiplatform.** Compose is its UI, so on Android `io.rrmobile.kmp:record-compose` brings `io.rrmobile.android:record-compose`, and `io.rrmobile.kmp:record` still brings `io.rrmobile.android:record` alone.
    - **React Native and Flutter.** Their packages depend on `io.rrmobile.android:record` and do not bring Compose. An app with Compose screens, its own or a library's, sets the Gradle property `rrmobile.compose=true` in its `android/gradle.properties`, and the package then adds `record-compose` in the version of the Android SDK it was released with. The Expo config plugin has an option, `compose`, that sets the property.
11. The first release with three artifacts is 0.2.0, the first under the names of [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert).

## Turned down

- **An artifact for each Compose release**, such as `record-compose-1-10` and `record-compose-1-13`. One reader reads Compose 1.10 to 1.13 today, and reads a member that a release renamed as missing, not as an error.
- **An artifact for Views**, `record-views`. The recorder walks Android views to find every window and every Compose tree, so the walk of views is the recorder.
- **The React Native and Flutter packages bring `record-compose`.** Every app of theirs would carry Compose UI, used or not.
- **The same package for both artifacts**, `io.rrmobile.android`. An app would only add a dependency, and its imports would stay. The owner chose the package that follows the artifact.

## Consequences

- An app that records Compose with 0.1.0 changes two things for 0.2.0: it adds `io.rrmobile.android:record-compose`, and it imports the Compose markers and `RecordedWebView` from `io.rrmobile.android.compose`. The markers on `View` and every other type keep their package.
- An app on Compose 1.9 or older gets Compose UI 1.10 when it adds `record-compose`.
- A React Native app that uses a library which draws with Compose, such as `react-native-pager-view`, sets the property, or those screens are placeholders.
- The instrumented tests of both toolkits stay in the recorder's module, `:record`: they share one base class and read the recorder's internal classes. That module takes `record-compose` and Compose for its tests alone. A module that is not released, `compose-no-reader`, checks point 7 in an app that has Compose and no reader, beside `views-only`, which checks the recorder in an app with no Compose.
- The reader still reads members of Compose that are not public. A Compose release that renames one is found by the tests, as before.
