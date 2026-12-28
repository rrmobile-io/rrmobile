---
title: "0015: The uploader sends by WebSocket, then POST, from a queue in memory"
description: The uploader streams events over a WebSocket and falls back to HTTP POST like @rrweb/browser-client, keeps unsent events in memory only, sends them uncompressed and uses any network.
status: accepted
date: 2026-12-12
---

# 0015: The uploader sends by WebSocket, then POST, from a queue in memory

Point 3 is replaced by [decision 0046](/architecture/decisions/0046-compressed-traffic): the WebSocket is compressed when the backend takes it, and an option compresses the requests sent by POST.

## Context

[Decision 0012](/architecture/decisions/0012-uploader-wraps-recorder) makes the uploader follow `@rrweb/browser-client` and left four things open: how it sends events, what happens to events that are not sent yet, whether it compresses them, and on which networks it sends.

`@rrweb/browser-client` 2.4.0 sends each event as one WebSocket message. While the socket is not open it keeps events in memory and sends them by HTTP POST every 5 seconds. It does not compress, it has no rule about networks, and it loses what is still in memory when the page goes away.

An app differs from a web page in two ways that matter here. Android has no WebSocket client of its own, so the uploader needs a library for one. An app is often ended by the system while it is in the background, so a queue in memory loses the end of a session more often than a browser does.

The project owner chose these on 2026-12-12.

## Decision

1. The uploader sends events over a WebSocket and falls back to HTTP POST, as `@rrweb/browser-client` does. POST alone was the other option.
2. Events that are not sent yet are kept in memory only. A queue on disk is planned for a later version and is not part of this one.
3. Request bodies and WebSocket messages are not compressed.
4. The uploader sends on any network. It has no option to wait for an unmetered one.

## Consequences

- The Android uploader depends on OkHttp for its WebSocket. The recorder still has no dependency on a network library.
- Events that are in memory when the app's process ends are lost. So are events that were handed to a WebSocket that then broke, because the protocol has no acknowledgment. `sequenceId` shows the gap in both cases.
- A queue in memory needs a size limit, which rrweb's client does not have. The [uploader page](/api/uploader#queue-limit) sets it.
- The collector service accepted POST only at first, so against it the uploader always used its fallback. Since 2026-12-12 it has the WebSocket route too.
- The rest of the uploader's API and behavior is on the [uploader page](/api/uploader). Open question 7 is closed.
