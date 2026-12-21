---
title: Web pages in web views
description: Record the web pages an app shows in its web views. rrweb records each page inside the page, a bridge sends its events to the rrmobile SDK, and the replay shows the page inside the app's screen.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# Web pages in web views

Apps show checkout, help and account pages in web views. Without this feature, a replay shows a box labelled `web` in their place. With it, the replay shows the page itself, inside the app's screen, as the user saw it.

rrmobile records an app as structure, never as pixels, and a web page has structure too: [rrweb](https://www.rrweb.io/) records it. The SDK runs rrweb's recorder inside the pages the app allows, and a bridge brings the page's events into the app's recording.

<WebViewBridge />

## How it works

1. **The app chooses a web view and its origins.** It passes the web view to `recordWebView` with `allowedOrigins`, or uses the SDK's `RecordedWebView` or `RRWebView`, which do it for themselves. Any other web view stays a box labelled `web`.
2. **The SDK injects a small script** that runs at the start of each document, before the page's own scripts, in documents of the allowed origins only. On Android, WebView itself runs it only there. On iOS, the script checks the origin, and stops at once in any other.
3. **The SDK opens the bridge,** which only pages of the allowed origins can use. On Android it is a web message listener with the same origins. On iOS it is two script message handlers, and WebKit tells the SDK which origin each message comes from, so a page cannot pretend to be another.
4. **The page waits for a recording.** It loads nothing until one is active. When a recording starts, the SDK sends the page the recording's options over the bridge. When it ends, the SDK tells the page to stop.
5. **The page loads rrweb's recorder,** from rrweb's CDN by default, checked against its integrity hash: a file that does not match never runs.
6. **rrweb records the page, in the page,** with the recording's privacy rules, so what is masked never leaves the page. rrweb's mouse and touch events are off: the SDK records the touches on the web view, as on any other view.
7. **The page sends its events over the bridge,** one at a time and in order. A frame of another allowed origin hands its events to the page around it, which sends them on.
8. **The SDK adds them to the recording,** next to the app's own events, as `rrmobile/web@1` plugin events that carry the `id` of the web view's `web` wireframe. On the way it runs `transformImageUrlFn` on their image addresses, and removes `blob:` URLs, and `data:` URLs unless `keepDataUrls` is on.
9. **The replay shows the page in the web view's box.** The converter turns the recording into rrweb events, with the page nested inside the app's screen.

The stream goes one way. The page sends its events and its errors, and the SDK only answers, to say that a recording started or stopped. After the injected script, the SDK never runs JavaScript of its own in the page.

## Set it up

Give the SDK the web view and the origins whose pages it may record, before the web view loads the page:

::: code-group

```kotlin [Android]
val options = WebViewOptions(
    allowedOrigins = setOf("https://shop.example.com"),
)

// A new web view, in Compose
RecordedWebView(
    options = options,
    factory = { WebView(it).apply { settings.javaScriptEnabled = true } },
    onCreated = { it.loadUrl("https://shop.example.com/help") },
)

// A WebView the app already has
RRMobile.recordWebView(webView, options)
```

```swift [iOS]
let options = WebViewOptions(allowedOrigins: ["https://shop.example.com"])
let helpUrl = URL(string: "https://shop.example.com/help")!

// A new web view, in SwiftUI
RecordedWebView(
    options: options,
    onCreated: { webView in webView.load(URLRequest(url: helpUrl)) }
)

// A WKWebView the app already has
RRMobile.recordWebView(webView, options: options)
```

```tsx [React Native]
import { RRWebView } from "@rrmobile/react-native-recorder/webview";

// In place of react-native-webview's WebView
<RRWebView
  recordOptions={{ allowedOrigins: ["https://shop.example.com"] }}
  source={{ uri: "https://shop.example.com/help" }}
/>;
```

:::

- On Android, turn on JavaScript: a WebView has it off. On iOS it is on.
- In React Native, use `RRWebView` in place of `WebView`. React Native loads a web view's page as soon as it is on the screen, so `RRWebView` waits to load it until the SDK is ready, a moment later. A plain `WebView` is not recorded. With an HTML string as its `source`, give it a `baseUrl` of a listed origin.
- An origin is a scheme, a host and an optional port, such as `https://shop.example.com`. A host that starts with `*.` matches its subdomains.
- A page is recorded while a recording runs. The web view can be set up before or after the recording starts.
- Each platform's guide has every way to record a web view, pages the app ships, and what to do when a page is not recorded: [Android](/guide/android/web-views) and [iOS](/guide/ios/web-views).

## What a replay shows

- The page inside the web view's box, as it changed while the user looked at it.
- The user's touches on the web view.
- The frames of allowed origins inside the page. A frame of another origin is an empty frame.
- A box labelled `web` for a web view the app did not record, and for a page of an origin that is not allowed.

## Privacy

The recording's privacy options apply inside the page, and masking happens there, before an event leaves the page.

- What people type is masked as in the app, and a password input always is.
- Selectors and keywords, such as `blockSelector` and `maskTextKeywords`, match an element's `data-testid`, or its `id` when it has none.
- The page can mark its own elements with rrweb's classes `rr-block`, `rr-mask` and `rr-ignore`, and with `rrm-unmask`.
- The app's `maskInputFn` and `maskTextFn` do not run in the page. It masks with the default masks: one `*` for each character.
- `transformImageUrlFn` runs on the page's image addresses. `blob:` URLs are removed, and so are `data:` URLs unless `keepDataUrls` is on.

```html
<div class="rr-block">Account map</div>
<p class="rr-mask">Order 4521 for Jane Doe</p>
<input data-testid="search_field" />
```

## Limits

- **The page has to load rrweb's recorder.** A content security policy that does not allow its address, a device with no network the first time, or a file that does not match its hash stops the recording of that page. The SDK reports it to `errorHandler`, and the next page the web view loads tries again.
- **An error is reported to the active recording.** One from a moment when no recording runs is reported when the next recording starts.
- **An old Android WebView** without document-start scripts and web message listeners is not recorded. `recordWebView` reports it, and the replay shows a box labelled `web`.
- **A page needs an origin the app can list.** A page loaded from a `file:` URL is not recorded: serve it from an `https:` origin instead. The guides show how.
- **A page that loads its scripts with an AMD loader,** such as RequireJS, is not recorded, and the SDK reports it.
- **A page that records itself with rrweb** is recorded twice: once by its own recorder and once by the SDK's.
- **A pattern in the privacy options that JavaScript cannot read** is reported, and the page then masks every text and every input.
- When the web view goes from one recorded page to another, the replay shows the old page until the new one is ready.
- A page the user zoomed replays at the scale the page itself sets.
- The page's address, query string included, is in its first event.
- Not recorded: rrweb's mouse and touch events, focus and text selection in the page; canvas content, image pixels and font files; image addresses in style sheets and style attributes, which `transformImageUrlFn` does not see; the page's console logs and network requests.
- There is no limit on how much a page sends, beyond rrweb's own sampling and full snapshots.
