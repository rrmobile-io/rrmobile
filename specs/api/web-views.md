---
title: Web views
description: The recordWebView call that records the page inside a web view, its options, and how the recording's options apply in the page.
status: draft
order: 5
---

# Web views

An SDK records the page inside a web view that the app passes to `recordWebView`, by running rrweb's recorder in the page ([decision 0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb)). [Feature 004](/features/004-web-views) has the rules. rrweb has no call like this: on the web, the recorder already runs in the page.

## Calls

| Call                                       | What it does                                      |
| ------------------------------------------ | ------------------------------------------------- |
| `recordWebView(webView, options) → handle` | Records the pages this web view shows from now on |
| `handle.stop()`                            | Stops recording this web view's pages             |

1. `recordWebView` works whether a recording is active or not. The web view's page is recorded whenever a recording is active.
2. A second call for the same web view stops the first handle and uses the new options.
3. `stop` ends the recording of the web view's pages. While a recording is active, the SDK emits a [web page event](/format/events#web-pages) with `left: true`, and the web view is a placeholder again. Calling `stop` a second time does nothing.
4. `recordWebView` MUST NOT throw into the app. An error, such as a web view that lacks what the SDK needs or an option with an invalid value, goes to the `errorHandler` of the active recording, or of the next recording when none is active. The handle it returns then does nothing.
5. Each [platform page](/platforms/android#web-views) says which thread to call it on, and what its platform offers in place of the call, such as a web view class that calls it for itself.

## Options

| Option            | Type            | Default                                                      | Meaning                                                                                                           |
| ----------------- | --------------- | ------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------- |
| `allowedOrigins`  | list of origins | required                                                     | The origins whose pages and frames are recorded                                                                   |
| `scriptUrl`       | URL             | `https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs` | Where the page loads rrweb's record build                                                                         |
| `scriptIntegrity` | string          | the hash of the default script                               | The script's integrity hash, as the `integrity` attribute of a `<script>` takes it                                |
| `keepDataUrls`    | boolean         | `false`                                                      | Keep `data:` URLs in the page's events. They can hold image data the page carries ([Privacy](#privacy-in-a-page)) |

1. An origin is a scheme, a host and an optional port, such as `https://shop.example.com`. A host that starts with `*.` matches its subdomains, such as `https://*.example.com`.
2. `allowedOrigins` MUST NOT be empty, and MUST NOT hold `*` alone. A call that breaks this records nothing.
3. `scriptUrl` and `scriptIntegrity` are set together. A call that sets only one records nothing.
4. The default script is the record build of rrweb 2.4.0 from rrweb's CDN. Its hash is `sha384-LaXBXuovyBHuI5m56WHFJ6WM7rWhW8QhUqevk3cH0UWhfQTefP2Ce0opO7KoHoE9`.
5. A script at another URL MUST be rrweb's record build of that release, or of a newer one up to the release in [rrweb parity](/api/rrweb-parity#tracked-release), in the form that sets the global `rrwebRecord`. The events of another release may not be readable by the converter.
6. The default sends no request to anyone but rrweb's CDN, which learns the device's address when a recorded page loads and the script is not in the web view's cache yet. An app that does not want that serves the same file from its own origin and gives its URL.

## rrweb options in the page

The SDK starts rrweb's `record` in the page with these options.

| rrweb option                                      | In the page                                                                                                             |
| ------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `emit`                                            | Sends each event to the SDK                                                                                             |
| `checkoutEveryNth`, `checkoutEveryNms`            | The recording's. The page counts its own events                                                                         |
| `maskAllInputs`, `maskInputOptions`               | The recording's, with `password` always on                                                                              |
| `maskInputFn`, `maskTextFn`, `maskTextSelector`   | The SDK's own, which apply the rules of [Privacy in a page](#privacy-in-a-page)                                         |
| `blockClass`, `ignoreClass`, `maskTextClass`      | rrweb's defaults: `rr-block`, `rr-ignore` and `rr-mask`                                                                 |
| `blockSelector`, `ignoreSelector`                 | Match the recording's selectors against each element's identifier                                                       |
| `sampling.scroll`, `sampling.input`               | The recording's                                                                                                         |
| `sampling.mousemove`, `sampling.mouseInteraction` | `false`. The SDK records the touches                                                                                    |
| `recordCrossOriginIframes`                        | `true`, so frames of listed origins send their events to the page                                                       |
| `recordCanvas`, `inlineImages`, `collectFonts`    | `false`. They copy pixels and font files ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths)) |
| `plugins`                                         | None. The recording's plugins run on each [web page event](/format/events#web-pages) like on any other event            |
| Every other option                                | rrweb's default                                                                                                         |

These options of the recording do not reach the page:

- `maskInputFn` and `maskTextFn`. They run in the app, and the page cannot call them. The page uses the default masks.
- `sampling.mutation`. rrweb sends a page's changes as they happen.
- `sampling.touchMove`, `sampling.touchMoveCallback` and `sampling.touchInteraction`. They limit the SDK's own touches, which cover the web view too.
- `includePii`. It concerns the device, which the page's events do not describe.

## Privacy in a page

The four controls of [Privacy](/api/privacy) apply in a page, element by element, in the order of [Which control wins](/api/privacy#which-control-wins).

1. An element's identifier is its `data-testid` attribute, or its `id` when it has no `data-testid`. Selectors and keywords are matched against it.
2. The markers are class names: `rr-block`, `rr-ignore` and `rr-mask`, as in rrweb, and `rrm-unmask` for unmask, which rrweb does not have.
3. A password input is an `<input type="password">`.
4. An input's [kind](/api/options#input-kinds) is its `type` attribute, or `textarea` or `select` for those elements.
5. Each expression in `maskTextPatterns` and each regular expression in a selector is used as a JavaScript regular expression. One that JavaScript cannot read is reported, and the page then masks every text and every input value.
6. `transformImageUrlFn` is called by the SDK for the image addresses in the page's events ([feature spec 004](/feature-specs/004-web-views), rule 19). The description it receives is that of an image, with the element's identifier.
7. `data:` URLs are removed unless `keepDataUrls` is on, and `blob:` URLs always are.
