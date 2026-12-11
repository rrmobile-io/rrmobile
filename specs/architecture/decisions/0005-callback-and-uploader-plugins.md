---
title: "0005: Delivery through a callback and uploader plugins"
description: SDKs hand events to a callback; uploading is done by separate plugins.
status: accepted
date: 2026-12-11
---

# 0005: Delivery through a callback and uploader plugins

## Context

Once an SDK produces events, they have to go somewhere. rrweb hands each event to an `emit` callback and leaves storage to the developer. An SDK could also upload to a fixed backend itself.

## Decision

1. An SDK's core hands events to a callback supplied by the app. The core does no networking.
2. Uploading is done by uploader plugins, which are separate from the core.
3. The project owner builds a custom uploader plugin for their own backend.

## Consequences

- The open-source SDKs are not tied to any backend.
- The uploader plugin interface is part of the [SDK API](/api/) contract and has to be specified.
- Where the custom uploader lives is not decided. See [Open questions](/open-questions).
