---
title: Web views on Flutter
sidebarTitle: Web views
description: Record the web pages a Flutter app shows in a web view on Android and iOS, with a web view of any package, for the origins the app lists.
status: accepted
order: 5
---

# Web views on Flutter

A web view is recorded as an empty box labelled `web`, unless the app wraps it in `RRWebView`. Then the page inside is recorded too, as long as its origin is on the app's list. rrweb's recorder runs in the page, and the page's events come back to the SDK, which puts them in the recording. The replay shows the page in the web view's place. [Web pages in web views](/features/004-web-views) explains how it works.

## Before you start

- **Pages are recorded on Android and iOS,** in a recording that `RRMobileUpload.start` or native code started ([Flutter on Android and iOS](/guide/flutter/native)). In a recording made with `RRMobile.record` in Dart, and on the other platforms, a web view stays a box. On the web it is a frame, which rrweb records by its own rules.
- **The page needs JavaScript.** With `webview_flutter`, turn it on with `setJavaScriptMode(JavaScriptMode.unrestricted)`.
- **The page loads rrweb's recorder,** from rrweb's CDN unless the app gives another address. The page's content security policy must allow it, and the device needs the network the first time: see [Where rrweb comes from](#where-rrweb-comes-from).

## Choose the origins

`RRWebView` takes a `WebViewOptions` with the origins whose pages are recorded:

```dart
const webOptions = WebViewOptions(
  allowedOrigins: [
    'https://shop.example.com',
    'https://*.help.example.com',
  ],
);
```

- An origin is a scheme, a host and an optional port, such as `https://shop.example.com:8443`. It has no path.
- A host that starts with `*.` matches its subdomains.
- The list must not be empty, and must not be `*` alone.
- A page of another origin stays a box labelled `web`.
- A frame inside a recorded page is recorded when its origin is listed too, and replays as an empty frame when it is not.

## Wrap the web view

Put `RRWebView` around the widget that shows the web view, and load the first page in `onReady`. With `webview_flutter`:

```dart
class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted);

  @override
  Widget build(BuildContext context) {
    return RRWebView(
      options: webOptions,
      onReady: () => controller.loadRequest(Uri.parse('https://shop.example.com/help')),
      child: WebViewWidget(controller: controller),
    );
  }
}
```

- It works with a web view of any package: the SDK finds the first web view inside the widget.
- **Load the first page in `onReady`.** The native SDK learns of the web view a moment after the widget is on the screen, and `onReady` is called when it has it. A page that starts to load after that is recorded from its start. For a page that was loaded earlier, the next page the web view loads is the first one recorded.
- `onReady` is called once each time the widget is put in the tree, with or without a recording. Where there is nothing to wait for it is called without waiting, so the page always loads: on the other platforms, in an app that has not attached, and with `enabled: false`. When no web view shows up inside the widget, it is called after two seconds.
- When `RRWebView` leaves the tree, the recording of its pages stops. With `enabled: false` it records none.

## Pages the app ships

A page loaded from the app's files, such as with `loadFlutterAsset`, has no origin that can be listed, and is not recorded. On iOS, a page loaded from a string is recorded when its base URL has a listed origin.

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

- `RRBlock` around the web view covers it: its pages are not recorded.
- **`RRMask` and `RRUnmask` around the web view do not reach the page.** Use the page's own classes, or the options.
- `maskInputFn`, `maskTextFn` and `transformImageUrlFn` given in Dart are not called for the page. It masks with the default masks: one `*` for each character.
- `data:` URLs are removed from the page's events unless `keepDataUrls` is on, and `blob:` URLs always are.

## Where rrweb comes from

By default the page loads rrweb's recorder, release 2.4.0, from rrweb's CDN, with its integrity hash. A file that does not match the hash never runs. rrweb's CDN learns the device's address when the file is not in the web view's cache yet.

To serve the file from the app's own origin, give its address and hash together:

```dart
const WebViewOptions(
  allowedOrigins: ['https://shop.example.com'],
  scriptUrl: 'https://shop.example.com/js/rrweb-record.min.cjs',
  scriptIntegrity: 'sha384-...',
)
```

The file must be the same rrweb build. The page's content security policy must allow scripts from the address, in `script-src`. This makes the hash of a file:

```sh
echo "sha384-$(openssl dgst -sha384 -binary rrweb-record.min.cjs | openssl base64 -A)"
```

## When a page is not recorded

What goes wrong is reported to `errorHandler`, and the web view replays as a box labelled `web`.

| Cause                                                                     | What to do                                                                 |
| ------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| The page's origin is not in `allowedOrigins`                              | Add it                                                                     |
| JavaScript is off                                                         | Turn it on in the web view's controller                                    |
| The page was loaded before `onReady`                                      | Load it in `onReady`. The next page is recorded                            |
| The web view came more than two seconds after `RRWebView`                 | Put `RRWebView` in the tree together with the web view                     |
| The recording was started with `RRMobile.record` in Dart                  | Start it with `RRMobileUpload.start`, or in native code                    |
| The content security policy, the network or the hash stopped rrweb's file | Allow its address in `script-src`, or serve the file from the app's origin |
| The device's WebView is too old, on Android                               | Nothing in the app: Android System WebView updates from the Play Store     |
| The page loads scripts with an AMD loader, such as RequireJS              | Not supported: such a page is not recorded                                 |

The [Flutter API](/guide/flutter/api#web-views) lists every web view type and option.
