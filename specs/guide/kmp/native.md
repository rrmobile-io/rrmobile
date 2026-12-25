---
title: Kotlin Multiplatform on Android and iOS
sidebarTitle: Android and iOS
description: Record Compose and native screens in one recording, join a recording that Swift started, use the SDK in an app that shares only logic, and mark native content for privacy.
status: accepted
order: 3
---

# Kotlin Multiplatform on Android and iOS

On a phone a Kotlin Multiplatform app is rarely only shared code. It shows a Compose screen, then a SwiftUI one, a map inside a Compose screen, or a native UI over shared logic. All of it is in one recording. The Android or iOS SDK makes the recording and sends it.

- **On Android,** Compose Multiplatform is Jetpack Compose, so the Android SDK reads every screen, Compose and Views alike. The Kotlin Multiplatform SDK passes each call on to it.
- **On iOS,** the iOS SDK reads SwiftUI and UIKit, and the Kotlin Multiplatform SDK reads the Compose screens for its recording.

## Start recording

There are two ways. Use one.

### From Kotlin

This is the way for an app with Compose screens: `RRMobileUpload.start` in the code of each target ([Start recording](/guide/kmp/record#start-recording)). It starts the native SDK, and the Compose screens are in its recording.

### From Swift or the Android SDK

This is the way for an app that already uses the native SDKs, and for one that wants native screens masked by functions of its own. The native code starts its SDK as in any native app: see [Android](/guide/android/record#start-recording) and [iOS](/guide/ios/record#start-recording).

- **On Android** there is nothing more to do. Compose screens are in the recording when the app has `io.rrmobile.kmp:record-compose`.
- **On iOS** the Compose screens join from Kotlin. Call `attach` once, early, in a function that Swift calls:

```kotlin
fun joinRecording() {
    RRMobile.attach()
}
```

`attach` also works before the recording in Swift has started, and joins it when it does. It returns a handle. Calling it leaves the recording, which goes on.

The recording's options are the ones given in Swift, and they hold for Compose screens too. `attach` takes only what has to be Kotlin code:

```kotlin
RRMobile.attach(
    AttachOptions(
        maskTextFn = { text, _ -> "*".repeat(text.length) },
        errorHandler = { error -> println("replay: $error") },
    ),
)
```

A Compose screen on iOS is in the recording when it has joined and has [`RRMobileRoot`](/guide/kmp/record#wrap-the-app-s-content) around it. Until then it is an empty box labelled `compose`.

## An app that shares only logic

Start the Android SDK in the Android app and the iOS SDK in the iOS app, as a native app does. Shared code cannot use those SDKs, so it adds `io.rrmobile.kmp:record`, which needs no Compose, and reaches the same recording:

```kotlin
RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
RRMobile.addAnnotation(Annotation.TimelineMarker("Checkout started"))
```

There is nothing to attach and nothing to wrap.

## What a replay shows

- Compose screens and native screens, in the order the user saw them.
- A native view inside a Compose screen, from `AndroidView` or `UIKitView`, in its place, with what Compose draws over it.
- The page of a web view, when the app hands the web view over: [Web views on Kotlin Multiplatform](/guide/kmp/web-views).
- Touches on all of them.

## Privacy

- The modifiers, such as `Modifier.rrMask()`, work on Compose screens on both platforms. Around a native view they hold for the whole view.
- Inside native screens, the markers of the [Android](/guide/android/views#privacy) and [iOS](/guide/ios/record#privacy) SDKs work as in a native app.
- **On Android,** the functions in the options, `maskTextFn`, `maskInputFn` and `transformImageUrlFn`, are called for everything.
- **On iOS,** functions given in Kotlin are called for Compose screens only, and functions given in Swift for native ones only. In a recording that Kotlin started, native content follows the other options. To give it a function, start the iOS SDK in Swift and join with `attach`.
- **On iOS,** a pattern in `maskTextPatterns` or in a selector is used by Kotlin's engine for Compose and by the system's for native screens. A pattern that one of them cannot use hides everything it could have matched there, and the SDK reports it.

## Limits

- A recording that Swift starts while the app launches begins with the box labelled `compose`, or a moment before Compose has drawn. The Compose screen follows.
- On iOS a plugin's `eventProcessor` written in Kotlin is called for a recording that Kotlin started, and not for one that Swift started. Its `observer` works in both.
- A view of the system's, such as a permission dialog or the share sheet, is not part of the app and is not recorded.
- None of this was tried on a real device yet.

Next: [Kotlin Multiplatform on the web](/guide/kmp/web).
