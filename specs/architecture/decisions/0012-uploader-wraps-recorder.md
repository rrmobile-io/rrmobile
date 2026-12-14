---
title: "0012: Uploaders wrap the recorder and speak the rrweb Cloud protocol"
description: An uploader is a separate module that wraps the recorder as @rrweb/browser-client wraps record; it owns the recording ID and sends events with the rrweb Cloud protocol.
status: accepted
date: 2026-12-11
---

# 0012: Uploaders wrap the recorder and speak the rrweb Cloud protocol

## Context

[Decision 0005](/architecture/decisions/0005-callback-and-uploader-plugins) keeps networking out of the core and gives uploading to uploader plugins. It leaves their shape open.

rrweb has two different things that could be called a plugin. A record plugin is passed to `record` and adds or changes events. `@rrweb/browser-client` is a separate package that wraps `record`: it supplies `emit`, gives the recording an ID, numbers the events and sends them to a server. The project owner's backend accepts the same protocol as rrweb Cloud, which is the protocol `@rrweb/browser-client` speaks.

## Decision

1. An uploader is a separate module that wraps the recorder, the way `@rrweb/browser-client` wraps `record`. It has its own start and stop calls and supplies `emit` itself. It is not passed in the `plugins` option. This is what decision 0005 means by an uploader plugin.
2. The first uploader speaks the rrweb Cloud protocol and follows `@rrweb/browser-client`: the same calls, the same options and the same messages to the server, wherever they make sense in an app.
3. The recorder has no recording ID and no idea of a session. The uploader creates the recording ID.
4. The uploader starts a new recording ID when the app process starts, and when the app returns to the foreground after more than 30 minutes in the background. The 30 minutes can be changed by the developer.
5. The uploader keeps custom events and annotations that are added before the recording starts, and emits them with their original time once it does. The recorder itself ignores such calls.

## Consequences

- The recorder can be built and tested with `emit` alone, before any uploader exists.
- `@rrweb/browser-client` joins the files that [rrweb parity](/api/rrweb-parity) tracks.
- A short trip to another app stays in the same recording. A cold start always begins a new one.
- The uploader lives in this repo, next to each recorder ([decision 0014](/architecture/decisions/0014-versions-license-and-working-name)).
- How the uploader sends, and what it does with events that are not sent yet, is [decision 0015](/architecture/decisions/0015-uploader-transport-and-queue). Its calls and options are on the [Uploader](/api/uploader) page.
