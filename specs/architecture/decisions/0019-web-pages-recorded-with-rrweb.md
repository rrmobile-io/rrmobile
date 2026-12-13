---
title: "0019: Web pages in a web view are recorded with rrweb"
description: An SDK records the page inside a web view the app chooses by running rrweb's recorder in the page, and the converter replays the page inside the app's screen.
status: accepted
date: 2026-12-13
---

# 0019: Web pages in a web view are recorded with rrweb

## Context

A web view is a placeholder today ([Wireframes](/format/wireframes#placeholder)). Apps show checkout, help and account pages in web views, and the replay shows a labelled box where the user read and typed.

A web page has structure: its HTML. rrweb records it, and rrweb's player replays it, also inside a frame of another page. rrweb records a frame of another origin by having the recorder in the frame send its events to the recorder in the page around it, which gives every node a new ID and nests the frame's document under its `<iframe>`.

The project owner proposed on 2026-12-13 to run rrweb's recorder inside the web view and pass its events to the native recorder, and chose the details in an interview the same day.

## Decision

1. An SDK records the page inside a web view when the app asks it to, by running rrweb's recorder in the page. The behaviour is the same on every platform. The Android SDK builds it first.
2. Only pages and frames of the origins the app lists are recorded. The page reaches the SDK through a bridge that only those origins can use.
3. The page loads rrweb's record build from a URL, with an integrity hash that the browser checks. The default is rrweb's own CDN, pinned to the rrweb release the specs track. The app can give another URL and its hash.
4. The page's rrweb events travel in the recording as plugin events, each naming the web view's wireframe. The converter nests the page under an `<iframe>` in the web view's place.
5. The recording's options apply in the page: masking, selectors, keywords, patterns, checkouts and sampling. Touches are recorded by the SDK only, never by rrweb in the page.
6. The stream of page events goes one way, from the page to the SDK. The SDK sends the page only what it needs to start and stop: the options, when a recording starts, and the word to stop.
7. After each full snapshot of the app, the converter sends the page's last snapshot and its changes since then again, so a replay that starts or seeks there shows the page.
8. Image data that a page holds in `data:` and `blob:` URLs is left out by default. An option keeps the `data:` URLs.

## Consequences

- A recording can hold rrweb's own events for HTML inside rrmobile's events. The converter gives their nodes IDs of their own.
- A web view the app does not ask for, and a page whose origin is not listed, stays a placeholder labelled `web`.
- The script in the page is fetched by the web view, as the page fetches its own files. The SDK itself makes no request, so its core still does no networking ([decision 0005](/architecture/decisions/0005-callback-and-uploader-plugins)). With the default URL, rrweb's CDN learns the device's address when a recorded page loads and the script is not in the web view's cache yet.
- A page whose content security policy does not allow the script's origin is not recorded.
- The script's version is part of what the converter reads. A new rrweb release changes the default URL and hash together with the [tracked release](/api/rrweb-parity#tracked-release).
- A web view is an Android View or a UIKit view, which v1 does not record ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)). This does not change that: the web view is one box, and what is recorded is the page inside it.
- Keeping `data:` URLs copies image bytes that the page holds into the recording. It never captures the screen, so [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths) rule 1 holds. It is the one place where an image that is not loaded from the network can reach a recording, and only when the app turns it on.
- A piece of a recording that starts at a full snapshot of the app shows a recorded page only from the page's own next full snapshot.
- The details are in [feature 004](/features/004-web-views) and [Web views](/api/web-views).
