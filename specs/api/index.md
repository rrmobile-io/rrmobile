---
title: SDK API
description: The public API every rrmobile SDK exposes. It follows rrweb's record API; this page lists the pages, what is fixed and what is open.
status: draft
---

# SDK API

Every SDK exposes the same capabilities, written in the way that is natural for its platform. The API follows rrweb's `record` API ([decision 0010](/architecture/decisions/0010-api-follows-rrweb-record)). **These pages are drafts.** They hold the project owner's answers from 2026-12-11 and are not accepted yet.

## Pages

| Page                              | What it defines                                                                              |
| --------------------------------- | -------------------------------------------------------------------------------------------- |
| [Recorder](/api/recorder)         | Starting and stopping a recording, the calls available while recording, and how `emit` works |
| [Options](/api/options)           | Every option `record` accepts, with its type and default                                     |
| [Privacy](/api/privacy)           | Block, ignore, mask and unmask, by marker, selector, keyword and pattern                     |
| [Plugins](/api/plugins)           | Record plugins, and how uploaders differ from them                                           |
| [Web views](/api/web-views)       | Recording the page inside a web view, and how the recording's options apply in it            |
| [Uploader](/api/uploader)         | The uploader's calls and options, the recording ID, and how events are sent to a backend     |
| [rrweb parity](/api/rrweb-parity) | Every part of rrweb's recording interface, and what rrmobile does with it                    |

## Fixed by decisions

1. An SDK MUST deliver events to a callback supplied by the app ([0005](/architecture/decisions/0005-callback-and-uploader-plugins)). This is the `emit` option.
2. An SDK MUST accept uploader plugins, and its core MUST NOT do networking ([0005](/architecture/decisions/0005-callback-and-uploader-plugins)).
3. An SDK MUST let a developer turn masking on or off for a specific view ([0007](/architecture/decisions/0007-default-masking)).
4. An SDK MUST let a developer add custom events to the recording ([0008](/architecture/decisions/0008-v1-scope-and-order)).
5. The API follows rrweb's `record` API, with mobile names where rrweb's name only fits a mouse or a web page ([0010](/architecture/decisions/0010-api-follows-rrweb-record), draft).
6. Events have rrweb's envelope and numbers ([0011](/architecture/decisions/0011-rrweb-event-envelope), draft).
7. An uploader is a separate module that wraps the recorder. It owns the recording ID, and the recorder has none ([0012](/architecture/decisions/0012-uploader-wraps-recorder), draft).
8. The uploader sends over a WebSocket and falls back to POST, from a queue in memory ([0015](/architecture/decisions/0015-uploader-transport-and-queue), draft).
9. An SDK records the page inside a web view that the app passes to it, with rrweb's recorder in the page, and only for origins the app lists ([0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb)).

## How this section is organized

Each page describes one part of the API without reference to any one language. Signatures use a neutral notation: `name(argument: type) → result`. Each [platform page](/platforms/android) then shows how the API looks in that platform's language.
