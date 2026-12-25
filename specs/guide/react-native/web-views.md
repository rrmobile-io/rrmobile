---
title: Web views on React Native
sidebarTitle: Web views
description: Record the web pages a React Native app shows with react-native-webview, for the origins the app lists.
status: accepted
order: 4
---

# Web views on React Native

A web view is recorded as an empty box labelled `web`, unless the app uses `RRWebView`. Then the page inside is recorded too, as long as its origin is on the app's list. rrweb's recorder runs in the page, and the page's events come back to the SDK, which puts them in the recording. The replay shows the page in the web view's place. [Web pages in web views](/features/004-web-views) explains how it works.

## Before you start

- **The app has react-native-webview 14 or later.** An app that does not import `RRWebView` does not need it.
- **The page needs JavaScript.** It is on unless the app sets `javaScriptEnabled={false}`.
- **The page loads rrweb's recorder,** from rrweb's CDN unless the app gives another address. The page's content security policy must allow it, and the device needs the network the first time: see [Where rrweb comes from](#where-rrweb-comes-from).
- **A page is recorded while a recording runs,** with the uploader or with `record`. The web view may be on the screen before or after the recording starts.

## Use RRWebView

`RRWebView` is the `WebView` of react-native-webview with one more prop, `recordOptions`. It has an import path of its own:

```tsx
import { RRWebView } from "@rrmobile/react-native-record/webview";

export function HelpScreen() {
  return (
    <RRWebView
      recordOptions={{
        allowedOrigins: [
          "https://shop.example.com",
          "https://*.help.example.com",
        ],
      }}
      source={{ uri: "https://shop.example.com/help" }}
    />
  );
}
```

- It takes every prop of `WebView`, and its ref is the `WebView`'s.
- **The first page is recorded from its start.** `RRWebView` gives the web view its `source` once the SDK has it, so the page starts to load a moment later than in a plain `WebView`. The page loads with and without a recording.
- The web view is laid out inside a view, which takes `containerStyle`.
- When `recordOptions` changes, the web view is recorded again with the new options.
- When `RRWebView` is unmounted, the recording of its pages stops.
- There is no call that records a plain `WebView`. It has started to load its page before JavaScript can reach it.

## Choose the origins

`allowedOrigins` lists the origins whose pages are recorded:

- An origin is a scheme, a host and an optional port, such as `https://shop.example.com:8443`. It has no path.
- A host that starts with `*.` matches its subdomains.
- The list must not be empty, and must not be `*` alone.
- A page of another origin stays a box labelled `web`.
- A frame inside a recorded page is recorded when its origin is listed too, and replays as an empty frame when it is not.

A page the app ships, given as `source={{ html }}`, has no origin. Give it one with `baseUrl`, and list that:

```tsx
<RRWebView
  recordOptions={{ allowedOrigins: ["https://shop.example.com"] }}
  source={{ html: helpPage, baseUrl: "https://shop.example.com/help/" }}
/>
```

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

- `<RRBlock>` around the web view covers it: its pages are not recorded.
- `imageUrlParamsToRemove` holds for every image address of the page's events.
- `data:` URLs are removed from the page's events unless `keepDataUrls` is on, and `blob:` URLs always are.

## Where rrweb comes from

By default the page loads rrweb's recorder, release 2.4.0, from rrweb's CDN, with its integrity hash. A file that does not match the hash never runs. rrweb's CDN learns the device's address when the file is not in the web view's cache yet.

To serve the file from the app's own origin, give its address and hash together:

```ts
const recordOptions = {
  allowedOrigins: ["https://shop.example.com"],
  scriptUrl: "https://shop.example.com/js/rrweb-record.min.cjs",
  scriptIntegrity: "sha384-...",
};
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
| The web view is a plain `WebView`                                         | Use `RRWebView`                                                            |
| JavaScript is off                                                         | Leave `javaScriptEnabled` on                                               |
| The page is `html` with no `baseUrl`                                      | Give it a `baseUrl` of a listed origin                                     |
| The content security policy, the network or the hash stopped rrweb's file | Allow its address in `script-src`, or serve the file from the app's origin |
| The device's WebView is too old, on Android                               | Nothing in the app: Android System WebView updates from the Play Store     |
| The page loads scripts with an AMD loader, such as RequireJS              | Not supported: such a page is not recorded                                 |

The [React Native API](/guide/react-native/api#web-views) lists every web view option.
