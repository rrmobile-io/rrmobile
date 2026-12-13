---
title: rrmobile
description: Session replay for mobile apps that records UI structure, not pixels.
status: accepted
---

# rrmobile

rrmobile records what users see and do in a mobile app and replays it later, the way [rrweb](https://www.rrweb.io/) does for the web.

## What it is

- **Open-source SDKs** for Android, iOS, Flutter and React Native.
- **Structure, not pixels.** An SDK walks the app's UI tree and records views, text, positions and styles. It never takes screenshots.
- **One format.** Every SDK emits the same wireframe format. A converter turns it into rrweb events, so the rrweb player can replay a mobile session.
- **You own the data.** An SDK hands events to the app through a callback. Uploader plugins send them to a backend.

## Start here

| Page                                | What it holds                                          |
| ----------------------------------- | ------------------------------------------------------ |
| [Getting started](/guide/)          | How rrmobile works, and the steps to add it to an app  |
| [Platforms](/guide/platforms)       | Which platforms and toolkits are recorded, and when    |
| [Install](/guide/install)           | How each SDK is added to an app. Pending for now       |
| [Record on Android](/guide/android) | Recording, screens, events, privacy, images, web pages |
| [Replay](/guide/replay)             | Where recordings go, and how they are played           |

The [features](/features/001-vector-drawings) say in detail what a replay shows: vector drawings, controls as they look, drawings made in code and web pages.

## How to read these specs

The rest of these pages are the specs, the source of truth that the code is built from. Pages still in draft are published once they are accepted. The decisions are internal: they are in the repo and in the local preview, not on the published site.

| Section                                | What it holds                                                           |
| -------------------------------------- | ----------------------------------------------------------------------- |
| [Principles](/principles)              | Rules that never bend                                                   |
| [Architecture](/architecture/overview) | How the parts fit together                                              |
| Decisions                              | What was decided, and why. Internal: in `specs/architecture/decisions/` |
| [Wireframe format](/format/)           | The events every SDK emits                                              |
| [SDK API](/api/)                       | The public API each SDK exposes                                         |
| [Platforms](/platforms/android)        | Scope and rules per platform                                            |
| [Features](/features/)                 | One spec per feature, written before it is built                        |
| [Conformance](/conformance/)           | Shared test scenarios every SDK must pass                               |
| [Open questions](/open-questions)      | What is not decided yet                                                 |
| [Glossary](/glossary)                  | Terms used across the specs                                             |

## Page status

Every page carries a `status` in its frontmatter.

| Status        | Meaning                                                            |
| ------------- | ------------------------------------------------------------------ |
| `draft`       | Being written. Not published. Do not build from it without asking. |
| `accepted`    | Approved by the project owner. Code must match it.                 |
| `implemented` | Accepted, and at least one SDK ships it.                           |
| `deprecated`  | Kept for history. Do not build from it.                            |
