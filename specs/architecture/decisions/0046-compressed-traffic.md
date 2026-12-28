---
title: "0046: The uploader's traffic is compressed when the backend takes it"
description: WebSocket messages are compressed when the backend agrees to it, which the SDKs already offer. A new option, off by default, compresses the requests sent by POST with gzip.
status: draft
date: 2026-12-28
---

# 0046: The uploader's traffic is compressed when the backend takes it

This record replaces point 3 of [decision 0015](/architecture/decisions/0015-uploader-transport-and-queue), which sends everything uncompressed. The rest of 0015 stands.

## Context

A recording is JSON that says the same names again and again. Measured on 5,623 recordings of the example apps, 1.35 GB together, this is what is left of it:

| Compressed                                          | Left |
| --------------------------------------------------- | ---- |
| Each event by itself                                | 16%  |
| In batches of 5 seconds, as POST sends them         | 14%  |
| Over a WebSocket that remembers the messages before | 13%  |

A WebSocket has a standard way to compress, `permessage-deflate` (RFC 7692). The client offers it when it opens the socket, and the server takes it or not. The WebSockets the Android and iOS SDKs use offer it by themselves, and so do the one of the Kotlin Multiplatform SDK on the desktop, and browsers. Until now the collector turned the offer down.

HTTP has no such offer for the body of a request. A client that compresses it has to know that the backend can read it.

rrweb's browser client 2.4.2 compresses nothing itself.

## Decision

### WebSocket

1. The uploader keeps offering `permessage-deflate`, and the backend decides. Nothing in the SDKs changes, and there is no option for it.
2. The collector takes the offer. Its limit for a message counts the message as it is after it is unpacked.
3. The Flutter SDK sends uncompressed over the WebSocket on macOS, Windows and Linux. Dart compresses only on a socket it opened itself, and the uploader opens its own to follow redirects by our rules. On Android and iOS the native uploaders send, and on the web the browser does.

### POST

One new option of the uploader:

| Option             | Type    | Default | What it does                                    |
| ------------------ | ------- | ------- | ----------------------------------------------- |
| `compressRequests` | boolean | `false` | Compresses the requests sent by POST, with gzip |

1. With `true`, a request whose body has 1,024 bytes or more is sent with its body compressed and the header `Content-Encoding: gzip`. The other headers stay as they are. A shorter body is sent as it is, so a backend has to take both.
2. `maxRequestBytes`, `maxSocketMessageBytes` and `maxQueueBytes` count the events before they are compressed. They mean the same with the option and without it.
3. When the backend answers a compressed request with 400 or 415, the uploader sends the same events again at once, uncompressed, and compresses nothing more until the next `start`. It reports this to `errorHandler` once. A backend that cannot read gzip then costs one request, and not the recording.
4. Every other answer, and no answer, is treated as for an uncompressed request.
5. A redirect that keeps the body keeps the header with it.
6. The option changes nothing about the WebSocket.
7. `UploadOptions.from` reads it, as `compressRequests`.
8. It has no effect on the web, in the Flutter and Kotlin Multiplatform SDKs. A page may send the header to another site only when that site allows it, and a request that is refused for this looks like one with no network, so rule 3 could not help.
9. The work is done on the uploader's own thread, never on the one that runs the UI.
10. The collector reads a body with `Content-Encoding: gzip`. Its limit for a request counts the body after it is unpacked, and it stops unpacking there. It answers any other encoding with 415.

## Turned down

- **On by default.** A backend that speaks the rrweb Cloud protocol has never seen a compressed request. Its first one would fail in every app that updates the SDK.
- **Compressing each event, as `packFn` does.** It saves less, every backend would have to unpack each event, and an event could not be read on its way any more.
- **POST only, in compressed batches.** It saves as much as the WebSocket, and a live view would run seconds behind.

## Consequences

- With the WebSocket, an app sends about an eighth of what it sent, as soon as its backend takes the offer. It needs no new version of the SDK.
- `compressRequests` helps only where events go by POST: where a network lets no WebSocket through, with a backend that has none, and with an event over `maxSocketMessageBytes`. None of the 233,000 events measured was that large.
- The 1,024 bytes of rule 1 join the [shared numbers](/architecture/shared-numbers).
- The names and rules above go to [Uploader](/api/uploader) and [rrweb parity](/api/rrweb-parity) in the change that builds them.
