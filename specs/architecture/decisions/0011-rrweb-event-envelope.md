---
title: "0011: Events use rrweb's envelope and numbers"
description: Every event an SDK emits has rrweb's envelope and rrweb's type and source numbers, with wireframes in place of DOM nodes; mobile-only events are plugin events.
status: draft
date: 2026-12-11
---

# 0011: Events use rrweb's envelope and numbers

## Context

[Decision 0003](/architecture/decisions/0003-wireframe-format-and-converter) gives the SDKs their own wireframe format and one converter that turns it into rrweb events. It does not say how far the format should differ from rrweb's.

Only part of a recording describes the UI tree. The rest is touches, scrolls, input changes, custom events, annotations and metadata, and rrweb already has an event for each of these. Giving them a second shape would make the converter translate every event, and every rrweb release would need a second comparison.

## Decision

1. Every event has rrweb's envelope: `type`, `data` and `timestamp`.
2. `type` uses rrweb's `EventType` numbers. An incremental event's `data.source` uses rrweb's `IncrementalSource` numbers, and a touch interaction uses rrweb's `MouseInteractions` numbers. rrmobile adds no numbers of its own.
3. An event that rrweb already has, and that holds no UI tree, keeps rrweb's `data` shape wherever it can: meta, custom, plugin, annotation, touch, scroll, input and viewport resize.
4. A full snapshot and a UI change carry wireframes where rrweb carries DOM nodes. These are the events the converter has to rebuild.
5. A screen change is a meta event, with the screen's name where rrweb puts the page address, followed by a full snapshot.
6. Events rrweb has no place for, such as the app going to the background or the keyboard opening, are plugin events: `type` 6 with a reserved plugin name that starts with `rrmobile/`, such as `rrmobile/lifecycle@1`.

## Consequences

- The converter passes most events through and rebuilds only full snapshots and UI changes.
- The format keeps rrweb's field names, such as `href` for the screen name, even where they sound like the web. The mobile names of [decision 0010](/architecture/decisions/0010-api-follows-rrweb-record) apply to the API, not to the events.
- A recording is not playable by the rrweb player until it has been converted, because the player cannot read wireframes.
- Plugin names that start with `rrmobile/` are reserved. A developer's plugin MUST NOT use one.
- The wireframes themselves, coordinates and units are still to be designed. See [Wireframe format](/format/).
