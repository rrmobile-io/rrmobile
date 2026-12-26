---
title: Kotlin Multiplatform on the web
sidebarTitle: On the web
description: Record a Compose Multiplatform app on the web with rrweb, from Kotlin or in a page that already runs rrweb, set rrweb's own options, and keep private data out.
status: accepted
order: 4
---

# Kotlin Multiplatform on the web

On the web a Compose Multiplatform app draws on a canvas, and to rrweb a canvas is an empty box. With the Kotlin Multiplatform SDK, rrweb records the page, and the SDK adds what Compose draws. A replay shows the Compose screens, the page around them and the mouse in one recording.

It is tested in Chromium. A web app built with HTML needs only rrweb.

## Start recording

There are three ways. Use one. Each needs [`RRMobileRoot`](/guide/kmp/record#wrap-the-app-s-content) around the content of every canvas.

### Record and send, from Kotlin

This is the shortest way. The call starts `@rrweb/browser-client`, which records the page and sends it:

```kotlin
RRMobileUpload.start(
    UploadOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
    ),
)
```

To see each event as well, give `start` an `emit` of its own. The one in `UploadOptions` is not used on the web:

```kotlin
RRMobileUpload.start(uploadOptions, emit = { event, sequenceId -> println(event.type) })
```

### Record from Kotlin and send yourself

`emit` receives every event of the page, rrweb's own and the canvas's:

```kotlin
val stop = RRMobile.record(options) { event, _ -> send(event.toJson()) }
```

An event is an `RRWebEvent`: rrweb's own object, and not a copy. `toJson()` is the event as rrweb wrote it.

### In a page that already runs rrweb

Such a page keeps its own recording and its own way of sending. It gives rrweb the SDK's plugin, from the npm package `@rrmobile/convert`:

```js
import { record } from "@rrweb/record";
import { composePlugin } from "@rrmobile/convert";

record({ emit, plugins: [composePlugin()] });
```

And the Compose screens join from Kotlin:

```kotlin
RRMobile.attach(options)
```

- The page can start rrweb before the app's Kotlin code has loaded. The canvas is an empty box until Kotlin attaches.
- A page that gives rrweb its own `blockClass` gives the plugin the same one: `composePlugin({ blockClass: "private" })`.
- It works the same with rrweb's browser client started in JavaScript.

## The recording is rrweb's

A recording made on the web holds rrweb's own events, and plays in rrweb's player as it is. **Do not run the converter on it.**

A backend that also gets recordings from the other targets tells them apart by `eventFormat` in the recording's metadata: `rrweb` for a recording like this one, and `wireframe` for one the converter has to turn into rrweb events ([Replay](/guide/replay)). In a recording that the page started itself, the page adds that metadata.

## rrweb's options for the page

`RecordOptions` and the modifiers are for the canvas. The HTML around it follows rrweb's own options. When Kotlin starts rrweb, give them as `WebOptions`:

```kotlin
RRMobileUpload.start(
    uploadOptions,
    WebOptions(blockClass = "private", maskTextSelector = ".name"),
)
```

`RRMobile.record` takes them as its second argument. `WebOptions` has rrweb's options that are plain values. An option that is a function, and rrweb's own plugins, are given in JavaScript, in a page that starts rrweb itself. The [API](/guide/kmp/api#weboptions) lists them.

`eventProcessor` changes each event before it is delivered or sent, rrweb's own and the canvas's alike:

```kotlin
WebOptions(eventProcessor = { event -> scrub(event) })
```

It cannot drop an event. When it throws, the error goes to `errorHandler` and the event is recorded as it was, so a function that takes data out of events must not fail.

## What a replay shows

- The Compose screens, as on every target.
- The page around the canvas, when the app is a part of a page.
- HTML the app lays over the canvas, recorded by rrweb as the HTML it is.
- The mouse, the touches and scrolling, recorded by rrweb.

## Privacy

Texts and typed values of a Compose screen are masked in Kotlin. The options and the modifiers hold for everything Compose draws ([Privacy](/guide/kmp/record#privacy)). The page's HTML follows rrweb's own options, and selectors and keywords given in Kotlin do not reach it.

Compose keeps a hidden copy of the screen as HTML beside its canvas: every text, for screen readers, and a field that takes what the user types. rrweb would record it as it is. The SDK's plugin makes rrweb block it. When Kotlin starts rrweb there is nothing to do. A page that starts rrweb itself does two things:

- It always gives rrweb the plugin, as above, on a page with a Compose canvas.
- It leaves rrweb's `recordCanvas` off. With it on, rrweb records the pixels of every canvas, and nothing in them is masked.

## Limits

- Start rrweb once: from Kotlin, or in the page.
- These options of `UploadOptions` are not used on the web: `sessionTimeout`, `maxQueueBytes`, `allowedRedirects`, `domain` and `emit`. rrweb's client has rules of its own. The options for sending that come in the next release, such as `sendInterval`, are not used there either.
- `RRMobile.takeFullSnapshot()` works where `RRMobile.record` started rrweb. In the other two ways, ask for one with rrweb's own call.
- A plugin's `eventProcessor` is not called on the web. Its `observer` works. Use the one in `WebOptions`.
- After a recording stops and a new one starts, call `setScreenName` again.
- `RRWebView` only shows its content on the web.

Next: [Web views on Kotlin Multiplatform](/guide/kmp/web-views).
