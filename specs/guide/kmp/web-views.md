---
title: Web views on Kotlin Multiplatform
sidebarTitle: Web views
description: Record the web pages a Kotlin Multiplatform app shows in a web view on Android and iOS, from shared code or in the code of each platform, for the origins the app lists.
status: accepted
order: 5
---

# Web views on Kotlin Multiplatform

A web view is recorded as an empty box labelled `web`, unless the app hands it to the SDK. Then the page inside is recorded too, as long as its origin is on the app's list. rrweb's recorder runs in the page, and the page's events come back to the SDK, which puts them in the recording. The replay shows the page in the web view's place. [Web pages in web views](/features/004-web-views) explains how it works.

## Before you start

- **Pages are recorded on Android and iOS.** On the desktop a web view is an empty box. On the web it is a frame, which rrweb records by its own rules.
- **The page needs JavaScript.** Android's `WebView` has it off: turn it on with `settings.javaScriptEnabled = true`, or in the settings of the web view's library. A `WKWebView` has it on.
- **The page loads rrweb's recorder,** from rrweb's CDN unless the app gives another address. The page's content security policy must allow it, and the device needs the network the first time: see [Where rrweb comes from](#where-rrweb-comes-from).

## Choose the origins

Both ways of recording a web view take a `WebViewOptions` with the origins whose pages are recorded:

```kotlin
val webOptions = WebViewOptions(
    allowedOrigins = setOf(
        "https://shop.example.com",
        "https://*.help.example.com",
    ),
)
```

- An origin is a scheme, a host and an optional port, such as `https://shop.example.com:8443`. It has no path.
- A host that starts with `*.` matches its subdomains.
- The set must not be empty, and must not be `*` alone.
- A page of another origin stays a box labelled `web`.
- A frame inside a recorded page is recorded when its origin is listed too, and replays as an empty frame when it is not.

## From shared code

Put `RRWebView` around the composable that shows the web view, and load the first page in `onReady`. It works with a web view composable of any library. Here `HelpWebView` and its `state` stand for yours:

```kotlin
RRWebView(
    webOptions,
    onReady = { state.load("https://shop.example.com/help") },
) {
    HelpWebView(state)
}
```

- The SDK finds the web view inside it by itself, on Android and iOS.
- **Load the first page in `onReady`.** It is called once the SDK has the web view, so that page is recorded from its start. For a page that was loaded earlier, the next page the web view loads is the first one recorded.
- `onReady` is always called, with or without a recording. On the desktop and the web it is called at once. When no web view shows up within two seconds, it is called then, and `errorHandler` is told.
- When `RRWebView` leaves the composition, the recording of its pages stops. With `enabled = false` it records none.
- It takes a `modifier`.
- On Android it finds the web view by its place on the screen. Where two web views lie over each other, hand each one over in Android code instead. From the next release on, that is needed only where both come up at the same time.

## In the code of each platform

`RRMobile.recordWebView` records a web view the app holds itself. On Android, in `androidMain`:

```kotlin
AndroidView(
    factory = { context ->
        WebView(context).apply {
            settings.javaScriptEnabled = true
            RRMobile.recordWebView(this, webOptions)
            loadUrl("https://shop.example.com/help")
        }
    },
)
```

On iOS, in `iosMain`:

```kotlin
@OptIn(ExperimentalForeignApi::class)
@Composable
fun HelpPage() {
    UIKitView(
        factory = {
            WKWebView(
                frame = CGRectZero.readValue(),
                configuration = WKWebViewConfiguration(),
            ).apply {
                RRMobile.recordWebView(this, webOptions)
                loadRequest(NSURLRequest(uRL = NSURL(string = "https://shop.example.com/help")))
            }
        },
    )
}
```

- Call it on the main thread, before the web view loads the page to record. A page that is already loaded is recorded from the next page on.
- It returns a `WebViewHandle`. Its `stop()` ends the recording of that web view's pages, and the replay shows the box labelled `web` again.
- A web view may be set up before or after the recording starts.
- A web view on a native screen, outside Compose, is recorded the same way, or with the calls of the [Android](/guide/android/web-views) and [iOS](/guide/ios/web-views) SDKs.

## Pages the app ships

A page loaded from a file has no origin that can be listed. The native SDKs' pages show how to give it one: with a `WebViewAssetLoader` on [Android](/guide/android/web-views#pages-the-app-ships), and with a base URL on [iOS](/guide/ios/web-views#pages-the-app-ships).

## Privacy in the page

The recording's privacy options apply in the page too, and masking happens in the page, before an event leaves it.

- What people type is masked in every input, and a password input always is.
- The words and patterns of `maskTextKeywords` and `maskTextPatterns` mask text as they do in the app.
- Selectors and keywords match an element's `data-testid`, or its `id` when it has none.
- The page can mark its own elements with classes: `rr-block`, `rr-mask` and `rr-ignore`, as in rrweb, and `rrm-unmask`.

```html
<div class="rr-block">Account map</div>
<p class="rr-mask">Order 4521 for Jane Doe</p>
<input data-testid="search_field" />
```

- `Modifier.rrBlock()` around the web view covers it: its pages are not recorded.
- `maskInputFn` and `maskTextFn` do not run in the page. It masks with the default masks: one `*` for each character.
- `data:` URLs are removed from the page's events unless `keepDataUrls` is on, and `blob:` URLs always are.

## Where rrweb comes from

By default the page loads rrweb's recorder, release 2.4.0, from rrweb's CDN, with its integrity hash. A file that does not match the hash never runs. rrweb's CDN learns the device's address when the file is not in the web view's cache yet.

To serve the file from the app's own origin, give its address and hash together:

```kotlin
WebViewOptions(
    allowedOrigins = setOf("https://shop.example.com"),
    scriptUrl = "https://shop.example.com/js/rrweb-record.min.cjs",
    scriptIntegrity = "sha384-...",
)
```

The file must be the same rrweb build. The page's content security policy must allow scripts from the address, in `script-src`. This makes the hash of a file:

```sh
echo "sha384-$(openssl dgst -sha384 -binary rrweb-record.min.cjs | openssl base64 -A)"
```

## When a page is not recorded

What goes wrong is reported to `errorHandler`, and the web view replays as a box labelled `web`.

| Cause                                                                     | What to do                                                                   |
| ------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| The page's origin is not in `allowedOrigins`                              | Add it                                                                       |
| JavaScript is off                                                         | Turn it on in the web view's settings                                        |
| The page was loaded before `onReady`, or before `recordWebView`           | Load it after. The next page is recorded                                     |
| No web view was found inside `RRWebView` within two seconds               | Put it in the composition together with the web view, or use `recordWebView` |
| The content security policy, the network or the hash stopped rrweb's file | Allow its address in `script-src`, or serve the file from the app's origin   |
| The page is a file, or a string with no base URL                          | Give it an origin that is listed                                             |
| The device's WebView is too old, on Android                               | Nothing in the app: Android System WebView updates from the Play Store       |
| The page loads scripts with an AMD loader, such as RequireJS              | Not supported: such a page is not recorded                                   |

The [Kotlin Multiplatform API](/guide/kmp/api#web-views) lists every web view type and option.
