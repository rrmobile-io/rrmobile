---
title: Web views on Android
sidebarTitle: Web views
description: Record the web pages an Android app shows in a WebView, in a new web view in Compose or in Views, or in one the app already has, for the origins the app lists.
status: accepted
order: 4
---

# Web views on Android

A WebView is recorded as an empty box labelled `web`, unless the app records it. Then the page inside is recorded too, as long as its origin is on the app's list. rrweb's recorder runs in the page, and the page's events come back to the SDK, which puts them in the recording. The replay shows the page in the web view's place. [Web pages in web views](/features/004-web-views) explains how it works.

## Before you start

- **The page needs JavaScript.** A WebView has it off until the app turns it on: `settings.javaScriptEnabled = true`.
- **The device's WebView needs two features of `androidx.webkit`:** document-start scripts and web message listeners. A WebView without them is not recorded, and `errorHandler` gets an `UnsupportedOperationException`. `WebViewFeature.isFeatureSupported` with `DOCUMENT_START_SCRIPT` and `WEB_MESSAGE_LISTENER` tells whether a device has them.
- **The page loads rrweb's recorder,** from rrweb's CDN unless the app gives another address. The page's content security policy must allow it, and the device needs the network the first time: see [Where rrweb comes from](#where-rrweb-comes-from).
- **A page is recorded while a recording runs,** with the uploader or with `RRMobile.record`. A web view can be set up before or after the recording starts.

## Choose the origins

Each way of recording a web view takes a `WebViewOptions` with the origins whose pages are recorded:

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
- The list must not be empty, and must not be `*` alone.
- A page of another origin stays a box labelled `web`. The SDK's script does not run in it, and the page cannot reach the SDK.
- A frame inside a recorded page is recorded when its origin is listed too, and replays as an empty frame when it is not.

## A new web view

### In Compose

`RecordedWebView` shows a WebView and records it. It comes with the artifact `record-compose`, and is imported from `io.rrmobile.android.compose`:

```kotlin
RecordedWebView(
    options = webOptions,
    factory = { context ->
        WebView(context).apply { settings.javaScriptEnabled = true }
    },
    onCreated = { it.loadUrl("https://shop.example.com/help") },
    modifier = Modifier.fillMaxSize(),
)
```

- `factory` creates and sets up the WebView: JavaScript, a `WebViewClient` of the app's own, and so on.
- `onCreated` is called once the WebView is recorded. Load the first page there.
- `update` is called after every recomposition.
- When `RecordedWebView` leaves the composition, the recording of its pages stops and `onRelease` is called, which destroys the WebView unless the app gives another.

### In Views

`RRWebView` is a `WebView` that records its own pages:

```kotlin
val webView = RRWebView(context, webOptions).apply {
    settings.javaScriptEnabled = true
    loadUrl("https://shop.example.com/help")
}
container.addView(webView)
```

- Create it in code. Its constructor takes the options, which a layout file cannot give.
- It stops recording when it is destroyed.
- It is `open`, so an app can extend it.

## A web view the app already has

`RRMobile.recordWebView` records any WebView, such as one in a layout file or one a library creates:

```kotlin
val webView = findViewById<WebView>(R.id.help_page)
webView.settings.javaScriptEnabled = true

val handle = RRMobile.recordWebView(webView, webOptions)
webView.loadUrl("https://shop.example.com/help")

// When the app no longer wants its pages recorded:
handle.stop()
```

- Call it on the main thread, before the WebView loads the page to record. A page that is already loaded is recorded from the next page on.
- It keeps the app's `WebViewClient` and `WebChromeClient`.
- A second call for the same WebView replaces the first, with the new options.
- `stop()` ends the recording of its pages, and the replay shows the box labelled `web` again. So does destroying the WebView.

## Pages the app ships

A page loaded from `file:///android_asset/` has no origin that can be listed. Serve it with `WebViewAssetLoader` from `androidx.webkit`, whose origin is `https://appassets.androidplatform.net`, and list that origin:

```kotlin
val handler = WebViewAssetLoader.AssetsPathHandler(context)
val assets = WebViewAssetLoader.Builder()
    .addPathHandler("/assets/", handler)
    .build()

webView.webViewClient = object : WebViewClient() {
    override fun shouldInterceptRequest(
        view: WebView,
        request: WebResourceRequest,
    ): WebResourceResponse? = assets.shouldInterceptRequest(request.url)
}

val origin = "https://appassets.androidplatform.net"
val options = WebViewOptions(allowedOrigins = setOf(origin))
RRMobile.recordWebView(webView, options)
webView.loadUrl("$origin/assets/help.html")
```

Nothing goes to the network for those addresses: `WebViewAssetLoader` answers them from the app's assets.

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

- The app's `maskInputFn` and `maskTextFn` do not run in the page. It masks with the default masks: one `*` for each character.
- `transformImageUrlFn` runs on every image address of the page's events.
- `data:` URLs are removed from the page's events unless `keepDataUrls` is on, and `blob:` URLs always are.
- The SDK records the touches on the web view, as on any other view. rrweb's own mouse and touch events are off.

## Where rrweb comes from

By default the page loads rrweb's recorder, release 2.4.0, from rrweb's CDN, with its integrity hash. A file that does not match the hash never runs. rrweb's CDN learns the device's address when the file is not in the WebView's cache yet.

To serve the file from the app's own origin, give its address and hash together:

```kotlin
WebViewOptions(
    allowedOrigins = setOf("https://shop.example.com"),
    scriptUrl = "https://shop.example.com/js/rrweb-record.min.cjs",
    scriptIntegrity = WebViewOptions.DEFAULT_SCRIPT_INTEGRITY,
)
```

The file must be the same rrweb build: the default hash fits only that file. The page's content security policy must allow scripts from the address, in `script-src`.

## When a page is not recorded

What goes wrong is reported to `errorHandler`, and the web view replays as a box labelled `web`.

| Cause                                                                     | What to do                                                                                               |
| ------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| The page's origin is not in `allowedOrigins`                              | Add it                                                                                                   |
| JavaScript is off                                                         | `settings.javaScriptEnabled = true`                                                                      |
| `recordWebView` was called after the page loaded                          | Call it before `loadUrl`. The next page is recorded                                                      |
| The WebView lacks document-start scripts or message listeners             | Nothing in the app: it depends on the device's Android System WebView, which updates from the Play Store |
| The content security policy, the network or the hash stopped rrweb's file | Allow its address in `script-src`, or serve the file from the app's origin                               |
| The page is a `file:` page                                                | Serve it with `WebViewAssetLoader`                                                                       |
| The page loads scripts with an AMD loader, such as RequireJS              | Not supported: such a page is not recorded                                                               |

The [Android API](/guide/android/api#web-views) lists every web view type and option.
