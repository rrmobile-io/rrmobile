---
title: Wireframe format
description: The events every rrmobile SDK emits and the wireframes inside them. This page lists the pages, what decisions fix and what is still open.
status: draft
---

# Wireframe format

The wireframe format is the central contract of rrmobile. Every SDK emits it, and the converter reads it. **These pages are drafts.** No SDK has emitted the format yet, so a prototype still has to show that a toolkit can supply everything the pages ask for.

## Pages

| Page                                   | What it defines                                                    |
| -------------------------------------- | ------------------------------------------------------------------ |
| [Events](/format/events)               | Every event an SDK emits and what its `data` holds                 |
| [Wireframes](/format/wireframes)       | Every wireframe type, its properties, units, coordinates and style |
| [Versioning](/format/versioning)       | How the version is carried and what may change without a new one   |
| [rrweb mapping](/format/rrweb-mapping) | How the converter turns events and wireframes into rrweb events    |

## Fixed by decisions

1. The format MUST describe UI as structure and MUST NOT carry pixels ([0016](/architecture/decisions/0016-vector-drawings-by-their-paths)). The one exception is a small one-color picture on iOS and in Android Views ([0023](/architecture/decisions/0023-small-one-color-pictures-on-ios), [0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views)).
2. The format MUST be convertible to rrweb events ([0003](/architecture/decisions/0003-wireframe-format-and-converter)).
3. The format MUST be the same on every platform ([0002](/architecture/decisions/0002-no-shared-code)).
4. The format needs at least these kinds of wireframe:
   - text;
   - containers and shapes;
   - text inputs, masked by default ([0007](/architecture/decisions/0007-default-masking));
   - images, with an optional source URL ([0016](/architecture/decisions/0016-vector-drawings-by-their-paths));
   - placeholders for content with no structure.
5. The format needs at least these kinds of event ([0008](/architecture/decisions/0008-v1-scope-and-order)):
   - the UI at a point in time, and changes to it;
   - touches and gestures;
   - scrolling;
   - screen changes and app lifecycle;
   - custom events from the developer.
6. A masked value MUST be marked as masked, so a replay can show that something was hidden.
7. Every event has rrweb's envelope: `type`, `data` and `timestamp`, with rrweb's type, source and interaction numbers ([0011](/architecture/decisions/0011-rrweb-event-envelope), draft).
8. An event rrweb already has, and that holds no UI tree, keeps rrweb's `data` shape wherever it can ([0011](/architecture/decisions/0011-rrweb-event-envelope), draft).
9. A screen change is a meta event followed by a full snapshot. The meta event carries the screen's name where rrweb puts the page address ([0011](/architecture/decisions/0011-rrweb-event-envelope), draft).
10. Mobile-only events are plugin events with a reserved name that starts with `rrmobile/` ([0011](/architecture/decisions/0011-rrweb-event-envelope), draft).

## Decided by the project owner

Answers from 2026-12-11. They are written into the pages and are not yet accepted.

- A screen is a tree of wireframes, and a child is positioned inside its parent.
- Units are points; a color is a hex string.
- The encoding is JSON.
- Scrolling is reported with scroll events, except for lazily created lists, which are recorded by new positions.
- UI changes are limited by a `sampling.mutation` option, 100 milliseconds by default.
- An icon or a bundled image is an image wireframe with no source. On 2026-12-12 the owner chose to record vector drawings, such as most icons, by their paths ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths)).
- A text records where its lines break and which parts have their own style.
- An SDK never emits a tap; the converter works it out.
- Every finger is recorded, with a `pointerId`.
- Checkboxes, radio buttons, switches, sliders and progress indicators have their own wireframe types. On 2026-12-12 the owner chose to record what they draw, and what any view draws in code, as paths ([decision 0017](/architecture/decisions/0017-drawings-made-in-code)). On 2026-12-13 the owner chose that a progress indicator that moves on its own holds a still frame, and that the replay turns the round ones ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).
- The [style properties](/format/wireframes#style) include linear and radial gradients, shadows and elevation, and rotation and scale.
- The meta event carries the app's version and build, the OS version, the screen density, the layout direction and the user's language, and with `includePii` the device model.
- The converter is a TypeScript library whose output plays in the unmodified rrweb player ([decision 0013](/architecture/decisions/0013-converter-typescript-library)).
- On 2026-12-13 the owner chose to record the page inside a web view that the app picks with rrweb's recorder, carry the page's rrweb events in [web page events](/format/events#web-pages) and replay the page in a [`web`](/format/wireframes#web) wireframe ([decision 0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb)).

## Planned work

Things v1 does in a simple way on purpose, and that are expected to change.

- **Lazy lists.** They are recorded by new positions on every scroll. Moving them to scroll events, like every other scrolling view, needs a way for an SDK to learn how far a lazy list's content has moved.

## Not designed yet

- The exact look of placeholders, and of controls that hold nothing, in a replay.
