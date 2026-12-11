---
title: "0003: Own wireframe format, converted to rrweb for replay"
description: SDKs emit a small mobile wireframe format; one converter turns it into rrweb events.
status: accepted
date: 2026-12-11
---

# 0003: Own wireframe format, converted to rrweb for replay

## Context

rrweb records the web page's DOM and replays it in a player. Mobile apps have no DOM. The SDKs could emit rrweb events directly, emit their own format and convert it, or emit their own format for a purpose-built player.

Emitting rrweb events directly would put the mapping from mobile UI to web-shaped events inside every SDK. With no shared code ([decision 0002](/architecture/decisions/0002-no-shared-code)), that mapping would be written four times.

## Decision

1. The SDKs emit a small wireframe format designed for mobile UI. It is defined in [Wireframe format](/format/).
2. One converter turns wireframe-format events into rrweb events.
3. Replay uses the rrweb player.

## Consequences

- The hardest logic is written once, in the converter.
- The SDKs stay simple, which makes four independent implementations easier to keep consistent.
- The wireframe format is the central contract of the project. It needs a version number and rules for changing it.
- The converter is one more component to build, test and version alongside the format.
- Replay fidelity is limited to what can be expressed in rrweb events.
