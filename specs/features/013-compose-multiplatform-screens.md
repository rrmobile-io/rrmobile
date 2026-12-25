---
title: Compose Multiplatform screens
description: A screen built with Compose Multiplatform is replayed on iOS, the desktop and the web as it is on Android, with its text, its controls, its shapes and its drawings.
status: draft
platforms: [kmp]
---

# Compose Multiplatform screens

An app built with Compose Multiplatform shows the same screens on Android, iOS, the desktop and the web. A replay shows them on every one of the four: the texts, the inputs, the controls, the backgrounds and shapes, the icons and what the app draws in code. Its rules are in its spec, `specs/feature-specs/013-compose-multiplatform-screens.md`.

**This feature is released on iOS, the desktop and the web, from version 0.2.0 of the Kotlin Multiplatform SDK.** It was not tried on a real device yet.

## How it works

On Android, Compose Multiplatform is Jetpack Compose, and the Android SDK records it as it records any Compose screen.

On iOS, the desktop and the web, Compose draws the whole screen itself, and nothing outside it can tell a button from a text. There the Kotlin Multiplatform SDK reads the screen from inside the app, the same way on all three:

1. After Compose has drawn a frame, the SDK walks what Compose laid out, in the order it is drawn.
2. It finds texts, inputs, controls and scrolling views by what Compose says about them for accessibility.
3. It records each box with its background, border, shape and shadow, and what the app draws in code as shapes and lines.
4. It masks what must be masked, compares the screen with the one before, and records only what changed.

No picture of the screen is ever taken.

## Set it up

Add the SDK's `record-compose` artifact to the app and start a recording in the code of each target. On Android the call takes the `Application`:

```kotlin
// Android
RRMobileUpload.start(application, UploadOptions(serverUrl = url, publicApiKey = key))

// iOS
RRMobileUpload.start(UploadOptions(serverUrl = url, publicApiKey = key))

// The desktop: the app also says where the visitor ID is kept
RRMobileUpload.start(UploadOptions(serverUrl = url, publicApiKey = key), VisitorStore.preferences("my-app"))

// The web: rrweb records the page, and the app sends what it emits
RRMobile.record(options) { event, _ -> send(event) }
```

Shared code names the screens and marks what is private:

```kotlin
RRMobile.setScreenName("Checkout")

Text(cardNumber, Modifier.rrMask())
Box(Modifier.rrBlock()) { AccountMap() }
AsyncImage(photo.url, contentDescription = null, Modifier.rrImageUrl(photo.url))
```

## Screen names

**From the screen itself.** An app can call `RRMobile.setScreenName` each time it navigates. A screen can also name itself, with any navigation library:

```kotlin
@Composable
fun CheckoutScreen() {
    RRScreenName("Checkout")
    // the screen's content
}
```

The name is set when the screen appears and when the name changes. Closing a screen sets nothing: the screen the user returns to names itself when it is shown again, as a destination of Navigation Compose is. A screen that stayed in place under a dialog or a sheet keeps the last name set, so call `RRMobile.setScreenName` there when it matters.

**From Navigation Compose.** An app that uses Navigation Compose adds a second, optional library, `io.rrmobile.kmp:record-navigation`, and one line beside its `NavHost`:

```kotlin
RRScreenNames(navController)
```

Each screen is then named by its route as the app wrote it, such as `product/{id}`. The values of a route's arguments are never part of the name. An app gives a function to choose other names, or to leave a dialog unnamed:

```kotlin
RRScreenNames(navController) { entry -> if (entry.destination.route == "filters") null else entry.destination.route }
```

Outside a composable, `navController.recordScreenNames()` does the same and returns a handle that stops it. An app on Navigation 3, which has no controller, uses `RRScreenName` in each screen.

## Image addresses from Coil

A picture that an image library loads needs `rrImageUrl` with its address. An app that uses Coil 3 can add a third, optional library, `io.rrmobile.kmp:record-coil`, and call it once, from shared code:

```kotlin
RRMobileCoil.install()
```

The address of each `AsyncImage`, `SubcomposeAsyncImage` and painter from `rememberAsyncImagePainter` is then recorded by itself on iOS, the desktop and the web, when it is an `http` or `https` address. It was tested with Coil 3.6.0 and 3.7.0. `rrImageUrl` stays, for other libraries, for Android, and to give another address than the one Coil loads: where a picture has both, the marker's is used. `transformImageUrlFn` still sees every address before it is recorded.

## What a replay shows

- The screen as the app drew it: texts with their fonts, sizes and colors, buttons and cards with their shapes, icons, and charts the app draws itself.
- Dialogs, menus, sheets and tooltips, over the screen they opened on.
- Taps and scrolls. On the desktop and the web, the mouse too: its clicks and the path of the cursor.
- The same replay for the same screen, whichever target it was recorded on.

## Privacy

What a user types is masked unless the app unmasks it. `rrMask()`, `rrUnmask()`, `rrBlock()` and `rrIgnore()` work on every target, and so do the selectors and keywords of the options, matched against a view's test tag. A blocked view is an empty box in the replay, and the SDK does not look inside it.

## Limits

- On the desktop, content that Compose does not draw is an empty box: a Swing component inside a Compose screen.
- On the desktop the app's first window is recorded, with the dialogs it opens. A second window, the menu bar, the tray icon and a file dialog are not.
- A picture from a file, such as a PNG, is replayed as an empty box unless the app gives its address with `rrImageUrl`.
- A font the app brings itself is replayed in the device's default font.
- A few details are not read: where a one-line text with an ellipsis was cut, which is replayed cut off at the edge of its box, and what an app's drawing code draws as text or as a bitmap.
- On the web the recording is rrweb's, and the Compose canvas is added to it: see Compose Multiplatform on the web.
