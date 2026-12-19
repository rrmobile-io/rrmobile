---
title: Web pages in web views
description: The page inside a web view that the app chooses is recorded with rrweb's recorder in the page, and replayed inside the app's screen.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# Web pages in web views

## Purpose

Apps show checkout, help and account pages in web views, and a replay shows a labelled box in their place. A web page has structure, and rrweb records it. [Decision 0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb) runs rrweb's recorder inside the web views the app chooses, carries the page's events in the recording and replays the page in the web view's place.

## How it works

The app gives a web view a list of allowed origins. The SDK puts rrweb's recorder into the pages of those origins and nowhere else, and the page streams its events back to the app:

1. **The app records a web view.** It passes the web view to `recordWebView` with `allowedOrigins`, or uses a web view class or view of the SDK that does it for itself. Any other web view stays a box labelled `web`.
2. **The SDK injects a small script** that runs at the start of every document, before the page's own scripts. On Android, WebView runs it only in documents of the listed origins. On iOS, the script runs in every document and stops at once in one whose origin is not listed.
3. **The SDK opens a bridge that only the listed origins can use.** On Android it is a web message listener with the same origin rules. On iOS it is two script message handlers, and WebKit tells the SDK which origin each message comes from, so a page cannot pretend to be another.
4. **The page waits for a recording.** The script greets the SDK and loads nothing until a recording is active. When one starts, the SDK answers with the recording's options; when it ends, it tells the page to stop.
5. **The page loads rrweb's recorder,** from rrweb's CDN by default, with a `<script>` element and an integrity hash: a file that does not match never runs. The page's own `rrwebRecord`, if it has one, is left as it was.
6. **rrweb records the page in the page,** with the recording's privacy rules. Masking and blocking happen there, before an event leaves the page. rrweb's mouse and touch events are off: the SDK records the touches on the web view, as on any other view.
7. **The events stream back to the app,** one at a time and in order, over the bridge. Only the top frame sends them: a frame of another listed origin hands its events to the page around it.
8. **The SDK puts them in the recording** as web page events, plugin events named `rrmobile/web@1` that carry the `id` of the web view's `web` wireframe. Before they reach a plugin or `emit`, it runs `transformImageUrlFn` on their image addresses and removes `blob:` URLs, and `data:` URLs unless `keepDataUrls` is on.
9. **The replay shows the page in the web view's box.** The converter nests the page's rrweb events inside the replay of the app's screen, and shows the page again after each full snapshot of the app.

The stream goes one way. The page sends its events and its errors; the SDK only answers the page's messages, to say that a recording started or stopped. It never runs JavaScript of its own in the page after the injected script, and never asks the page for anything.

## Behavior

### Which pages are recorded

1. An SDK MUST record the page of a web view only after the app has passed that web view to `recordWebView` ([Web views](/api/web-views)). Any other web view stays a placeholder labelled `web`.
2. The SDK MUST run its script only in documents whose origin is in `allowedOrigins`. A document of another origin MUST NOT be able to reach the SDK.
3. A frame of a listed origin inside a recorded page is recorded as part of that page: its recorder sends its events to the page around it, as rrweb does with `recordCrossOriginIframes`. A frame of an origin that is not listed is replayed as an empty frame.
4. A frame of a listed origin MUST NOT be recorded when the page around it is not recorded.
5. A page is recorded while a recording is active, from the moment its script starts or the recording starts, whichever is later. Each time it starts, the page's events begin with a meta event and a full snapshot.
6. A page that was already loaded when `recordWebView` was called MAY be recorded from then on. Otherwise it is recorded from the next page the web view loads.

### The script in the page

7. The SDK's script MUST load rrweb's record build from `scriptUrl`, with a `<script>` element that has `async`, `crossorigin="anonymous"`, `referrerpolicy="no-referrer"` and `integrity` set to `scriptIntegrity`. A script that does not load, or that fails the integrity check, never runs, and the page is not recorded.
8. The script MUST NOT change what the page shows or how it behaves. It SHOULD remove its `<script>` element once rrweb has loaded, and MUST leave a `rrwebRecord` that the page set for itself as it was.
9. The script MUST start rrweb with the options in [rrweb options in the page](/api/web-views#rrweb-options-in-the-page). rrweb records no mouse or touch interactions, no canvas, no image pixels and no font files.
10. The page receives from the SDK only the options when a recording starts and the word to stop when it ends ([decision 0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb), rule 6). The SDK never asks the page for a snapshot.

### The page's events

11. A web view whose page is recorded MUST be a [`web` wireframe](/format/wireframes#web).
12. The SDK MUST emit each event that rrweb emits in the page's top frame as a [web page event](/format/events#web-pages) carrying the `id` of the web view's wireframe, in the order the page emitted them.
13. The SDK MUST emit a web page event with `left: true` when a recorded page stops being recorded: the web view shows a page of an origin that is not listed, the script cannot load or start, `stop` is called on the web view's handle, or the web view is destroyed.
14. Events of a page are emitted whenever a recording is active, also while the web view is off the screen or the app is in the background.
15. The touches on a web view are recorded by the SDK, as on any other view ([Events](/format/events#touch-interaction)).

### Privacy in the page

16. The recording's privacy options MUST apply to the page as [Privacy](/api/privacy) defines them, with the identifiers and markers that [Privacy in a page](/api/web-views#privacy-in-a-page) defines.
17. Masking and blocking MUST happen in the page, before an event leaves it.
18. The app's `maskInputFn` and `maskTextFn` are not called for a page. The page masks with the default masks: one `*` for each character of an input, and `*` for each character of a text that is not white space.
19. The SDK MUST call `transformImageUrlFn` for every image address in a page's events before they reach a plugin or `emit`: `src` and `srcset` of `<img>` and `<source>`, `poster` of `<video>`, and `href` of an SVG `<image>`. When it returns nothing, the address is removed.
20. Unless `keepDataUrls` is on, the SDK MUST remove every `data:` URL from a page's events before they reach a plugin or `emit`. A `blob:` URL is always removed: it means nothing outside the device. An attribute that held one is left empty, and in style text `url(data:…)` becomes `url()`. The SDK SHOULD remove them in the page, so they never cross the bridge.
21. A masked value in a page is not marked as masked. rrweb's events have no place for the mark that [Masking in wireframes](/format/wireframes#masking-in-wireframes) asks for.

### Replay

22. The converter replays the page inside the web view's box ([rrweb mapping](/format/rrweb-mapping#web-views)). After every full snapshot of the app it shows the page again, from the page's last full snapshot and its changes since.

Each platform page says how its SDK runs the script and passes the events. Android: [Web views](/platforms/android#web-views). iOS: [Web views](/platforms/ios#web-views).

## Format and API

- [Web views](/api/web-views): the `recordWebView` call, its options, and how the recording's options apply in a page.
- [`web`](/format/wireframes#web): the wireframe of a recorded web view.
- [Web pages](/format/events#web-pages): the plugin event `rrmobile/web@1`, which carries the page's rrweb events.
- [Web views in the rrweb mapping](/format/rrweb-mapping#web-views): how the converter nests a page in the replay.
- [rrweb parity](/api/rrweb-parity): `recordCrossOriginIframes`, and the rrweb release whose record build the page loads.

## Errors and edge cases

- A web view that lacks what the SDK needs, such as an old Android WebView, is not recorded. `recordWebView` reports the error, and the web view stays a placeholder.
- Errors go to the `errorHandler` of the active recording. An error from a time when no recording is active is reported when the next recording starts.
- A content security policy that does not allow the script's origin, a device with no network, and a script whose hash does not match all stop the script from loading. The SDK reports it and emits `left: true`. The next page the web view loads tries again.
- A page loaded from a `file:` URL, or with another origin that cannot be listed, is not recorded. An app that wants such a page recorded serves it from an `https:` origin.
- A page that uses an AMD loader, such as RequireJS, receives rrweb's build as a module, and the global the script looks for is not set. The page is not recorded, and the SDK reports it.
- A page that records itself with rrweb is recorded twice: once by its own recorder and once by the SDK's. Neither knows about the other.
- A regular expression in the privacy options that JavaScript cannot read is reported, and the page masks every text and every input value.
- When a web view goes from one recorded page to another, the replay shows the old page until the new page's full snapshot.
- Several web views are recorded separately, each with its own `web` wireframe.
- The page's meta event holds the page's address, query string included. It is recorded as it is. The converter does not use it.
- A page the user has zoomed replays at the scale the page itself sets.

## Out of scope

- Web views that the app does not pass to `recordWebView`, and finding web views by itself.
- Pages and frames of origins that are not listed.
- rrweb's mouse and touch interactions, focus and text selection in the page.
- Canvas content, image pixels and font files (`recordCanvas`, `inlineImages`, `collectFonts`).
- Image addresses in style sheets and style attributes, which `transformImageUrlFn` does not see.
- The app's own `maskInputFn` and `maskTextFn` in a page.
- The page's console logs and network requests ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)).
- A limit on how much a page sends, beyond rrweb's sampling and checkouts.
- An rrweb build that ships inside the SDK.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a web view recorded with `https://example.test` listed, showing a page of that origin, the SDK emits a `web` wireframe for it and web page events that carry its `id`, starting with the page's meta event and full snapshot.
- [ ] Given that web view showing a page of an origin that is not listed, the SDK emits `left: true` and no events of that page.
- [ ] Given text typed into an input of a recorded page, the page's input events hold one `*` for each character.
- [ ] Given an element whose `data-testid` matches `blockSelector`, the page's full snapshot holds it blocked, with nothing inside it.
- [ ] Given a text whose element has the `id` `card_number`, the text is masked.
- [ ] Given an element with the class `rrm-unmask` around an input, the input's value is recorded as it is, unless the input is a password input.
- [ ] Given an image whose `src` is a `data:` URL, the page's events hold no `data:` URL. With `keepDataUrls` on, they hold it.
- [ ] Given a `transformImageUrlFn` that returns nothing, the page's events hold no address for the image.
- [ ] Given a `scriptIntegrity` that does not match the script, the page is not recorded, and `errorHandler` is called.
- [ ] Given a frame of a listed origin inside a recorded page, the frame's content is in the page's events under its `<iframe>`.
- [ ] Given a tap on a recorded page, the recording has the SDK's touch events and no rrweb mouse or touch interactions.
- [ ] Given a full snapshot of the app taken after a page was recorded, the converter's output shows the page directly after that snapshot.
