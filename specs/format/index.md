---
title: Wireframe format
description: The events every rrmobile SDK emits. Not specified yet; this page lists what is fixed and what is open.
status: draft
---

# Wireframe format

The wireframe format is the central contract of rrmobile. Every SDK emits it, and the converter reads it. **It is not specified yet.** This page records what earlier decisions already fix and what still has to be designed.

## Fixed by decisions

1. The format MUST describe UI as structure and MUST NOT carry pixels ([0006](/architecture/decisions/0006-structure-only-no-pixels)).
2. The format MUST be convertible to rrweb events ([0003](/architecture/decisions/0003-wireframe-format-and-converter)).
3. The format MUST be the same on every platform ([0002](/architecture/decisions/0002-no-shared-code)).
4. The format needs at least these kinds of wireframe:
   - text;
   - containers and shapes;
   - text inputs, masked by default ([0007](/architecture/decisions/0007-default-masking));
   - images, with an optional source URL ([0006](/architecture/decisions/0006-structure-only-no-pixels));
   - placeholders for content with no structure.
5. The format needs at least these kinds of event ([0008](/architecture/decisions/0008-v1-scope-and-order)):
   - the UI at a point in time, and changes to it;
   - touches and gestures;
   - scrolling;
   - screen changes and app lifecycle;
   - custom events from the developer.
6. A masked value MUST be marked as masked, so a replay can show that something was hidden.

## To be designed

- Is a screen a tree of wireframes or a flat, back-to-front list?
- How are wireframes identified from one event to the next?
- How do full snapshots and incremental changes work, and how often is a full snapshot taken?
- Units and coordinates: density-independent points or pixels, and how screen size, density and rotation are reported.
- Which style properties are recorded: colors, borders, corner radius, opacity, fonts, text alignment.
- Timestamps and event ordering.
- Session and device metadata.
- Encoding: JSON or something more compact.
- Versioning: how the format's version is carried and how it may change.

## Pages to write

- `events.md`: the event envelope and every event type.
- `wireframes.md`: every wireframe type and its properties.
- `versioning.md`: version numbers and compatibility rules.
- `rrweb-mapping.md`: how the converter maps each wireframe and event to rrweb.
