---
title: Android
description: Scope and rules for the Android SDK. Built first; records Jetpack Compose in v1.
status: draft
order: 1
---

# Android

## Scope

|                         |                    |
| ----------------------- | ------------------ |
| Code                    | `sdks/android`     |
| Language                | Kotlin             |
| Minimum Android version | Android 7 (API 24) |
| v1 toolkit              | Jetpack Compose    |
| Later                   | Android Views      |
| Build order             | First              |

The Android SDK is built first. It proves the [wireframe format](/format/) and the converter before the other SDKs follow ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)).

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow Kotlin conventions: coroutines and Flow for async work.

## Kotlin API

This is how the [SDK API](/api/) looks in Kotlin. It is a draft, and every name is a working name until the package name is decided.

### Recording

```kotlin
val options = RecordOptions(
    checkoutEveryNms = 5 * 60_000,
    sampling = Sampling(scroll = 150, input = InputSampling.Last),
    maskTextSelector = listOf("account_number", Regex("^payment_")),
    errorHandler = { error -> Log.w("replay", error) },
)

val stop = RRMobile.record(application, options) { event, isCheckout ->
    queue.add(event)
}

RRMobile.setScreenName("Checkout")
RRMobile.addCustomEvent("checkout-started", mapOf("cartSize" to 3))
RRMobile.addAnnotation(Annotation.TimelineMarker("Checkout started"))
RRMobile.takeFullSnapshot()

stop()
```

1. `record` takes the `Application` as its first argument. rrweb needs nothing like it; the SDK needs it to follow activities and the app's lifecycle.
2. `emit` is the last argument of `record`, so it can be written as a trailing lambda. It is not a property of `RecordOptions`. Leaving it out does not compile.
3. `RecordOptions` is an immutable class with one property per [option](/api/options) other than `emit`. Every property has a default.
4. `record` returns a `StopHandle`. Calling it stops the recording.
5. `record` MUST be called on the main thread. Called on another thread, it reports an error to `errorHandler` and starts nothing.
6. `stop`, `setScreenName`, `addCustomEvent`, `addAnnotation` and `takeFullSnapshot` MAY be called from any thread. `stop` can therefore be called from inside `emit`.
7. An event is an `Event` object with `type`, `data` and `timestamp`. `data` is a map of strings, numbers, booleans, lists and maps. `toJson()` returns the event as one JSON object.

### Events as a Flow

The SDK also offers the events as a `Flow`, next to the callback.

```kotlin
RRMobile.recordAsFlow(application, options).collect { (event, isCheckout) ->
    queue.add(event)
}
```

1. `recordAsFlow` returns a cold `Flow`. Collecting it starts the recording, and cancelling the collector stops it.
2. The flow delivers the same events, in the same order, as `emit` would. It MUST NOT drop an event because the collector is slow.
3. The rule of one recording per process holds. Collecting the flow while a recording is active fails the flow with an error.
4. The SDK therefore depends on `kotlinx.coroutines`.

### Threads

1. The SDK reads the UI on the main thread and does everything else on one background thread of its own.
2. `emit` is called on the executor given in `RecordOptions.emitExecutor`. This option is Android's own. Its default is the SDK's background thread.
3. Whatever the executor, events reach `emit` one at a time and in order.
4. `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, plugin callbacks and `errorHandler` are called on the SDK's background thread.

### Screen names

1. By default the name of a screen is the simple class name of the activity in front, such as `CheckoutActivity`.
2. `RRMobile.setScreenName(name)` replaces it until the next call or until another activity comes to the front. An app with one activity and many Compose screens calls it on every navigation.

### Markers

The [privacy](/api/privacy) markers are Compose modifiers.

```kotlin
Box(Modifier.rrBlock()) { AccountMap() }
Text(cardNumber, Modifier.rrMask())
TextField(city, onCityChange, Modifier.rrUnmask())
TextField(query, onQueryChange, Modifier.rrIgnore())
```

| Modifier     | Control |
| ------------ | ------- |
| `rrBlock()`  | Block   |
| `rrIgnore()` | Ignore  |
| `rrMask()`   | Mask    |
| `rrUnmask()` | Unmask  |

The names follow rrweb's class names `rr-block`, `rr-ignore` and `rr-mask`.

### Identifiers

The identifier that [selectors](/api/privacy#selectors) and [keywords](/api/privacy#keywords-and-patterns) are matched against is the view's test tag, set with `Modifier.testTag`.

### Image URLs

The recorder learns a network image's URL in two ways ([Privacy](/api/privacy#where-the-url-comes-from)).

```kotlin
Image(painter, contentDescription = null, Modifier.rrImageUrl(product.imageUrl))
```

1. `Modifier.rrImageUrl(url)` is the image URL marker. It works with any image library.
2. An optional module reads the URL from Coil's `AsyncImage` by itself. It is a separate artifact, so the recorder does not depend on Coil.
3. Modules for other image libraries MAY follow. Until one exists, an image from such a library needs the marker.

### Sensitive data

A view that Compose marks with the `isSensitiveData` semantics property is masked as if it carried `rrMask()` ([Privacy](/api/privacy#how-a-control-is-applied)). `rrUnmask()` on the same view wins.

### Meta event

In the [meta event](/format/events#meta):

| Field         | Value on Android                                           |
| ------------- | ---------------------------------------------------------- |
| `appVersion`  | The app's `versionName`                                    |
| `appBuild`    | The app's `versionCode`, written as text                   |
| `osVersion`   | `Build.VERSION.RELEASE`, such as `17`                      |
| `apiLevel`    | Android's own field: `Build.VERSION.SDK_INT`, such as `37` |
| `deviceModel` | `Build.MODEL`. Only with `includePii`                      |
| `locale`      | The app's first locale. Only with `includePii`             |

### Plugin context

The `context` a [record plugin](/api/plugins#observer) receives is the `Application`.

## Name and package

`rrmobile` is a working name ([decision 0014](/architecture/decisions/0014-versions-license-and-working-name)).

1. Until the final name is chosen, the SDK's package is the placeholder `com.example.rrmobile`.
2. Nothing is published under the working name. The example app uses the SDK by local path.
3. The recorder and the uploader are separate artifacts with one version number, released together.

## To be decided

- Minimum Compose version. The prototype targets Compose 1.13 and then tests older releases; the project owner chooses the minimum from what it finds.
- How the SDK reads a Compose screen. A prototype has to show that it can supply everything the [wireframe format](/format/) records. Notes are in `work/android-sdk/compose-capture-notes.md`.
- How the Coil module reads the URL from `AsyncImage`.
- The final package name and where the SDK is published.
