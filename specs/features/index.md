---
title: Features
description: How feature specs are written, numbered and approved.
status: draft
---

# Features

Every feature gets a spec before it is built.

| No.                                           | Feature                                                                                          |
| --------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| [001](/features/001-vector-drawings)          | Vector drawings: icons recorded as their paths, also inside text                                 |
| [002](/features/002-controls-as-they-look)    | Controls as they look: checkboxes, switches and sliders replayed in the app's colours and shapes |
| [003](/features/003-drawings-made-in-code)    | Drawings made in code: dividers, control parts and charts recorded as paths                      |
| [004](/features/004-web-views)                | Web pages in web views: recorded with rrweb in the page, replayed in the app's screen            |
| [005](/features/005-small-one-color-pictures) | Small one-color pictures: on iOS, most icons recorded as a PNG in a data URL                     |
| [006](/features/006-blur)                     | Blur: a bar's blurred background and a blurred view recorded with the strength of the blur       |
| [007](/features/007-android-views)            | Android Views: classic widgets and Compose in one tree                                           |

## Writing a feature spec

1. Copy `_template.md` to `NNN-short-name.md`, using the next free number, for example `001-compose-capture.md`.
2. Fill in every section. Keep `status: draft`.
3. The project owner reviews the page in the local preview and sets `status: accepted`.
4. Build from the accepted spec.
5. When at least one SDK ships the feature, set `status: implemented`.

## What a good feature spec has

- Behavior written as numbered statements that use MUST, SHOULD and MAY.
- Links to the [wireframe format](/format/) and [SDK API](/api/) pages, without repeating them.
- A clear "Out of scope" section.
- Acceptance checks that map to [conformance scenarios](/conformance/).
