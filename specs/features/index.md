---
title: Features
description: How feature specs are written, numbered and approved.
status: draft
---

# Features

Every feature gets a spec before it is built.

| No.                                            | Feature                                                                             |
| ---------------------------------------------- | ----------------------------------------------------------------------------------- |
| [001](/features/001-vector-drawings)           | Vector drawings: icons recorded as their paths, also inside text                    |
| [002](/features/002-controls-drawn-by-the-app) | Controls drawn by the app: a toggling heart or a colour swatch replayed as it looks |

## Writing a feature spec

1. Copy `_template.md` to `NNN-short-name.md`, using the next free number, for example `001-compose-capture.md`.
2. Fill in every section. Keep `status: draft`.
3. The project owner reviews the page in the local preview and sets `status: accepted`.
4. Build from the accepted spec. Plans and task lists go in `work/`.
5. When at least one SDK ships the feature, set `status: implemented`.

## What a good feature spec has

- Behavior written as numbered statements that use MUST, SHOULD and MAY.
- Links to the [wireframe format](/format/) and [SDK API](/api/) pages, without repeating them.
- A clear "Out of scope" section.
- Acceptance checks that map to [conformance scenarios](/conformance/).
