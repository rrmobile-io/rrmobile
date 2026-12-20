---
title: Web views on iOS
sidebarTitle: Web views
description: Record the web pages an iOS app shows in a WKWebView, in a new web view in SwiftUI or in UIKit, or in one the app already has, for the origins the app lists.
status: accepted
order: 4
---

# Web views on iOS

A `WKWebView` is recorded as an empty box labelled `web`, unless the app records it. Then the page inside is recorded too, as long as its origin is on the app's list. rrweb's recorder runs in the page, and the page's events come back to the SDK, which puts them in the recording. The replay shows the page in the web view's place. [Web pages in web views](/features/004-web-views) explains how it works.

## Before you start

- **The page needs JavaScript.** A `WKWebView` runs it unless the app turns it off with `allowsContentJavaScript`.
- **The page loads rrweb's recorder,** from rrweb's CDN unless the app gives another address. The page's content security policy must allow it, and the device needs the network the first time: see [Where rrweb comes from](#where-rrweb-comes-from).
- **A page is recorded while a recording runs,** with the uploader or with `RRMobile.record`. A web view can be set up before or after the recording starts.
- **SwiftUI's own `WebView` of iOS 26 is not recorded.** It is not a `WKWebView` the app holds, so it stays a box labelled `web`. Use `RecordedWebView` instead.

## Choose the origins

Each way of recording a web view takes a `WebViewOptions` with the origins whose pages are recorded. The examples below use these two:

```swift
let webOptions = WebViewOptions(
    allowedOrigins: [
        "https://shop.example.com",
        "https://*.help.example.com",
    ]
)
let helpUrl = URL(string: "https://shop.example.com/help")!
```

- An origin is a scheme, a host and an optional port, such as `https://shop.example.com:8443`. It has no path.
- A host that starts with `*.` matches its subdomains.
- The list must not be empty, and must not be `*` alone.
- A page of another origin stays a box labelled `web`. The SDK's script does nothing in it, and the SDK drops any message from it.
- A frame inside a recorded page is recorded when its origin is listed too, and replays as an empty frame when it is not.

## A new web view

### In SwiftUI

`RecordedWebView` shows a `WKWebView` and records it:

```swift
RecordedWebView(
    options: webOptions,
    onCreated: { webView in webView.load(URLRequest(url: helpUrl)) }
)
```

- `factory` creates the `WKWebView`, for example with a configuration of the app's own. By default it is a plain `WKWebView`.
- `onCreated` is called once the web view is recorded. Load the first page there.
- `update` is called when SwiftUI updates the view.
- When SwiftUI lets go of it, the recording of its pages stops and `onRelease` is called.

### In UIKit

`RRWebView` is a `WKWebView` that records its own pages:

```swift
let webView = RRWebView(options: webOptions)
webView.load(URLRequest(url: helpUrl))
view.addSubview(webView)
```

- Create it in code. Its initializer takes the options, so an `RRWebView` from a storyboard has none and records nothing.
- It stops recording when it is let go of.
- It is `open`, so an app can extend it.

## A web view the app already has

`RRMobile.recordWebView` records any `WKWebView`, such as one from a storyboard or one a library creates:

```swift
let handle = RRMobile.recordWebView(webView, options: webOptions)
webView.load(URLRequest(url: helpUrl))

// When the app no longer wants its pages recorded:
handle.stop()
```

- Call it on the main thread, before the web view loads the page to record. A page that is already loaded is recorded from the next page on.
- It keeps the app's navigation delegate and UI delegate.
- A second call for the same web view replaces the first, with the new options.
- `stop()` ends the recording of its pages, and the replay shows the box labelled `web` again. So does letting go of the web view: the SDK holds it weakly.

### Web views that share a configuration

The SDK adds a script and two message handlers, `rrmobileBridge` and `rrmobileEvents`, to the web view's `WKUserContentController`. Web views that share a `WKWebViewConfiguration` share that controller, and each still records only the origins it lists.

An app that calls `removeAllUserScripts()` or `removeAllScriptMessageHandlers()` on that controller takes the SDK's off too. Call `recordWebView` again after it.

## Pages the app ships

A page loaded from a file, or from a string with no base URL, has no origin that can be listed. Give it a base URL of a listed origin:

```swift
let options = WebViewOptions(allowedOrigins: ["https://shop.example.com"])
RRMobile.recordWebView(webView, options: options)

let base = URL(string: "https://shop.example.com/help/")
webView.loadHTMLString(helpPage, baseURL: base)
```

The base URL gives the page its origin. Nothing is loaded from it but the files the page itself asks for.

## Privacy in the page

The recording's privacy options apply in the page too, and masking happens in the page, before an event leaves it.

- What people type is masked in every input, and a password input always is.
- The words and patterns of `maskTextKeywords` and `maskTextPatterns` mask text as they do in the app. Each pattern runs as a JavaScript regular expression: if JavaScript cannot read one, every text and input of the page is masked.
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
- A recorded web view inside `rrBlock()` is not recorded: the block covers it.
- The SDK records the touches on the web view, as on any other view. rrweb's own mouse and touch events are off.

## Where rrweb comes from

By default the page loads rrweb's recorder, release 2.4.0, from rrweb's CDN, with its integrity hash. A file that does not match the hash never runs. rrweb's CDN learns the device's address when the file is not in the web view's cache yet.

To serve the file from the app's own origin, give its address and hash together:

```swift
WebViewOptions(
    allowedOrigins: ["https://shop.example.com"],
    scriptUrl: "https://shop.example.com/js/rrweb-record.min.cjs",
    scriptIntegrity: WebViewOptions.defaultScriptIntegrity
)
```

The file must be the same rrweb build: the default hash fits only that file. The page's content security policy must allow scripts from the address, in `script-src`.

## When a page is not recorded

What goes wrong is reported to `errorHandler` as `RRMobileError.webView`, and the web view replays as a box labelled `web`.

| Cause                                                                     | What to do                                                                 |
| ------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| The page's origin is not in `allowedOrigins`                              | Add it                                                                     |
| JavaScript is off                                                         | Leave `allowsContentJavaScript` on                                         |
| `recordWebView` was called after the page loaded                          | Call it before `load`. The next page is recorded                           |
| The app took all scripts or message handlers off the content controller   | Call `recordWebView` again                                                 |
| The content security policy, the network or the hash stopped rrweb's file | Allow its address in `script-src`, or serve the file from the app's origin |
| The page is a file, or a string with no base URL                          | Load it with a base URL of a listed origin                                 |
| The web view is SwiftUI's own `WebView`                                   | Use `RecordedWebView`                                                      |
| The page loads scripts with an AMD loader, such as RequireJS              | Not supported: such a page is not recorded                                 |

The [iOS API](/guide/ios/api#web-views) lists every web view type and option.
