---
title: Kotlin Multiplatform on Android and iOS
description: A Kotlin Multiplatform app on Android or iOS is recorded as one recording, with its Compose screens, its native screens, the native views inside Compose and its web views.
status: draft
platforms: [android, ios, kmp]
---

# Kotlin Multiplatform on Android and iOS

A Kotlin Multiplatform app on a phone is rarely only shared code. It can show a Compose screen, then a SwiftUI one, a map inside a Compose screen, and a web view. A replay shows all of it as one recording, in order. Its rules are in its spec, `specs/feature-specs/014-kotlin-multiplatform-on-android-and-ios.md`.

**This feature is released on Android and iOS, from version 0.2.0 of the Kotlin Multiplatform SDK.** It was not tried on a real device yet.

## How it works

On Android and iOS the recording is made by the Android SDK or the iOS SDK, which the Kotlin Multiplatform SDK works with.

- **Android.** Compose Multiplatform is Jetpack Compose there, so the Android SDK reads every screen, Compose and Views alike. The Kotlin Multiplatform SDK passes each call on, and its markers are the Android SDK's.
- **iOS.** The iOS SDK makes the recording and sends it. It reads SwiftUI and UIKit, and it cannot read a Compose screen, so the Kotlin Multiplatform SDK reads that and hands over what changed. The iOS SDK puts it in its place in the recording.
- **Shared code.** Screen names, custom events and annotations set in shared code go to the same recording.

## Set it up

### An app with Compose screens

Start the recording in the code of each platform.

```kotlin
// Android, in the Application
RRMobileUpload.start(this, UploadOptions(serverUrl = url, publicApiKey = key))

// iOS, in a Kotlin function the Swift app calls when it starts
fun startRecording() {
    RRMobileUpload.start(UploadOptions(serverUrl = url, publicApiKey = key))
}
```

On iOS, add the rrmobile Swift package to the app in Xcode as well. The Kotlin library works with it and does not bring it. An app without the package still builds and runs: the SDK reports that it found no iOS SDK, and records nothing.

An iOS app that already starts the iOS SDK in Swift joins its Compose screens from Kotlin instead:

```kotlin
val detach = RRMobile.attach()
```

Nothing joins by itself. The options of such a recording are the ones given in Swift, for Compose screens too; `attach` takes only what has to be Kotlin code, such as a function that masks text.

On iOS every Compose view the app shows needs `RRMobileRoot` around its content: the whole app in one view controller, or each piece of Compose that a SwiftUI or UIKit screen holds.

### An app that shares only logic

Start the Android SDK in the Android app and the iOS SDK in the iOS app, as a native app does. Shared code cannot use those SDKs, so it adds the Kotlin Multiplatform SDK's `record` artifact, which needs no Compose, and uses the same recording:

```kotlin
RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
```

### A web view

Hand the web view over in the code of the platform that made it, before it loads its page:

```kotlin
RRMobile.recordWebView(webView, WebViewOptions(allowedOrigins = setOf("https://help.example.com")))
```

Or put `RRWebView` around the composable that shows the web view, from shared code. It works with a web view composable of any library: it finds the web view itself, on Android and on iOS, hands it over, and tells the app when the first page may load, so that page is recorded from its start.

```kotlin
RRWebView(WebViewOptions(allowedOrigins = setOf("https://help.example.com")), onReady = { state.load(helpUrl) }) {
    HelpWebView(state)
}
```

`recordWebView` stays for an app that has the web view at hand. Use it too when two web views lie over each other on Android, where the wrapper finds its web view by where it is on the screen.

## What a replay shows

- Compose screens and native screens in one recording, in the order the user saw them.
- A native view inside a Compose screen, such as a map or a UIKit label, in its place, with what Compose draws over it.
- A web view's page, when the app handed the web view over.
- Touches on all of them.

## Privacy

The markers of the Kotlin Multiplatform SDK work on Compose screens on both platforms. Around a native view they hold for the whole view: a blocked one is an empty box. Inside native screens the markers of the Android and iOS SDKs hold. Nothing a Compose screen shows leaves Kotlin unmasked on iOS.

A function given in Kotlin to mask text or to change an image address is used for Compose screens. On iOS, native screens use the functions given in Swift. In a recording started from Kotlin, native screens on iOS have no such function and follow the other options: to give them one, start the iOS SDK in Swift and call `attach` in Kotlin.

## Limits

- On iOS a Compose screen that has not joined the recording is an empty box labelled `compose`, with nothing inside it. A recording started in Swift before Kotlin attached begins with that box, and the screen follows.
- On iOS a recording that starts while the app is launching can begin a moment before Compose has drawn. The Compose screen then follows the first picture of the recording within a moment.
- On iOS a web view inside a Compose screen is recorded when the app hands it to `recordWebView`. Without that it is an empty box labelled `web`.
- On iOS a pattern is used by two engines, Kotlin's for Compose screens and the system's for native ones, and they differ a little. A pattern that one of them cannot use hides everything it could have matched there: a mask pattern masks every text, and a selector takes everything that has an identifier. The SDK reports it and writes a line to the log.
- On iOS a Kotlin function that changes events before they are delivered is called for a recording that Kotlin started. For one that Swift started it is not, and the SDK says so once.
- A view the system shows, such as a permission dialog, is not recorded.
- On the desktop there is no native SDK, and on the web rrweb records: see Compose Multiplatform screens and Compose Multiplatform on the web.
