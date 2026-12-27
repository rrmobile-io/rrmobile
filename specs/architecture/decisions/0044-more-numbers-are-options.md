---
title: "0044: Seven more numbers can be set by an app"
description: An app can set how the uploader waits, how much it puts in a request and in a WebSocket message, and how large a recorded drawing or small picture may be. The defaults are today's values.
status: accepted
date: 2026-12-26
---

# 0044: Seven more numbers can be set by an app

## Context

The [shared numbers](/architecture/shared-numbers) are fixed in the code of every SDK. The uploader's are rrweb's, whose client has no options for them, and were kept so that a backend sees the same requests from an app as from a web page. Some of them depend on an app's backend, network or screens. On 2026-12-26 the project owner chose seven that an app can set.

This page has the names and rules. They go to [Options](/api/options), [Uploader](/api/uploader) and [rrweb parity](/api/rrweb-parity) in the change that builds them, because the check compares the defaults on those pages with the code.

## Decision

### Options of the uploader

| Option                  | Type                   | Default   | Least  | What it does                                                                |
| ----------------------- | ---------------------- | --------- | ------ | --------------------------------------------------------------------------- |
| `sendInterval`          | number of milliseconds | `5000`    | `1000` | How long an event waits in the queue before the queue is sent               |
| `maxRetryInterval`      | number of milliseconds | `60000`   | `1000` | The wait doubles after each request that failed, up to this                 |
| `requestTimeout`        | number of milliseconds | `30000`   | `1000` | A request with no answer by then has failed                                 |
| `maxRequestBytes`       | number of bytes        | `65000`   | `1`    | The most one request carries, but for a single event that is larger         |
| `maxSocketMessageBytes` | number of bytes        | `1000000` | `1`    | An event larger than this is sent by POST, also while the WebSocket is open |

1. While the WebSocket is open and usable, each event is sent over it at once. `sendInterval`, `maxRetryInterval`, `requestTimeout` and `maxRequestBytes` are about POST, and change nothing then.
2. A `maxRetryInterval` below `sendInterval` counts as `sendInterval`.
3. `maxSocketMessageBytes` counts bytes, as a server's limit does. Today's limit counts characters.
4. An event larger than `maxSocketMessageBytes` is sent by POST at once, in a request of its own. When that fails it goes to the front of the queue and is tried again by POST, and the events behind it wait. Today it is tried once. Events that went over the socket meanwhile arrive first: their numbers give the order.

Rule 4 is needed for the option to be safe. A replay cannot start without a full snapshot, and full snapshots are the largest events. Of 16,751 in the recordings of one development machine, 12 in 100 are larger than 128,000 bytes, and none is larger than 1,000,000.

### Options of the recorder

| Option                | Type                 | Default | Least | What it does                                                                                                               |
| --------------------- | -------------------- | ------- | ----- | -------------------------------------------------------------------------------------------------------------------------- |
| `maxDrawingLength`    | number of characters | `10000` | `0`   | A [drawing](/format/wireframes#drawings) with more path data than this is recorded without its paths. `0` records no paths |
| `maxInlineIconLength` | number of characters | `10000` | `0`   | A [small one-color picture](/features/005-small-one-color-pictures) whose `data:` URL is longer is left out                |

1. What a replay shows in place of a drawing or a picture that is left out does not change.
2. `maxDrawingLength` holds for every drawing: vector images, drawings made in code, and icons read from a font.
3. An app that raises `inlineIconSize` may need to raise `maxInlineIconLength` too.
4. `maxInlineIconLength` holds where `inlineIconSize` does.
5. When native code starts a recording that a Flutter or a Compose guest joins, both are among the options the guest is handed.
6. The format's limit of 10,000 characters for the paths of a drawing becomes the default of the option. The converter has no limit of its own.

### A value that is not allowed

A value below the least is reported to `errorHandler` and the default is used, as for the [recorder's options](/api/recorder#errors). The same holds from then on for `sessionTimeout` and `maxQueueBytes`, where today the uploader reports it and does not start: one wrong number should not lose every recording.

### Where they are

1. Every SDK has all of them, but for `maxInlineIconLength` on the platforms where nothing is recorded with its pixels.
2. In the Kotlin Multiplatform SDK the options of the uploader have no effect on the web: rrweb's own client sends there, and has no options for them. In the Flutter SDK they have, because its uploader sends there too. `maxDrawingLength` holds for the canvas in both.
3. In the Android and Kotlin Multiplatform SDKs they come with or after the block of [decision 0043](/architecture/decisions/0043-options-in-kotlin-are-built-in-a-block).

## Turned down

- **An option for the calls kept before the start.** They are made before `start` has given any option, so it would have to be a call of its own, and the only setting outside the options. Few apps make more than 1,000 such calls.
- **Options for the numbers the SDKs and the converter share**, such as the format version, the IDs and the default text size. Changing one breaks the replay.
- **Options for the waits inside the recorder**, such as the wait for a guest. An app has no reason to change them, and a wrong value leaves screens out.
- **Options for the wait before the WebSocket opens again and for the events held for a web view.** Nobody has asked for them, and adding one later is easy.

## Consequences

- An app that sets nothing sends and records as before, but for an event over the WebSocket's limit, which is now tried again.
- A backend may see other intervals and sizes than rrweb's from an app that sets them.
- Seven rows leave the shared numbers for the pages of the options, where the same check compares the defaults.
- On Android a request is cut one byte short of its limit, and on the other platforms it is not. The change that builds this makes them the same.
