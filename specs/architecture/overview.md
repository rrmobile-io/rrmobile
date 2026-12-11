---
title: Architecture overview
description: How the SDKs, the wireframe format, the converter and the player fit together.
status: draft
---

# Architecture overview

## The pipeline

```text
 App UI (Compose, SwiftUI, Flutter, React Native)
    |
    |  walk the UI tree, apply masking
    v
 SDK recorder  -->  wireframe events  -->  callback  -->  uploader plugin  -->  backend
                                                                                   |
                                                                                   v
                              rrweb player  <--  rrweb events  <--  converter  <--+
```

1. An SDK walks the app's UI tree, applies masking and emits events in the [wireframe format](/format/).
2. The SDK hands each event to a callback supplied by the app.
3. An uploader plugin, if one is installed, sends the events to a backend.
4. At replay time, the converter turns the stored events into rrweb events, and the rrweb player shows them.

## The parts

| Part             | Where               | What it does                                                               |
| ---------------- | ------------------- | -------------------------------------------------------------------------- |
| Android SDK      | `sdks/android`      | Records Jetpack Compose in v1. Built first.                                |
| iOS SDK          | `sdks/ios`          | Records SwiftUI in v1.                                                     |
| Flutter SDK      | `sdks/flutter`      | Records Flutter's own UI tree. Independent of the native SDKs.             |
| React Native SDK | `sdks/react-native` | A thin wrapper over the Android and iOS SDKs.                              |
| Converter        | `converter`         | Wireframe format in, rrweb events out. Written once.                       |
| Uploader plugins | to be decided       | Send events from the callback to a backend.                                |
| Example apps     | `apps`              | Small apps, one per platform and toolkit, for trying and testing the SDKs. |
| Player           | not in this repo    | The rrweb player.                                                          |

## What keeps four SDKs consistent

The SDKs share no code ([decision 0002](/architecture/decisions/0002-no-shared-code)). Three things hold them together:

- the [wireframe format](/format/), which fixes what they emit;
- the [SDK API](/api/) contract, which fixes what they expose;
- the [conformance scenarios](/conformance/), which every SDK must pass.

## Where the hard part lives

Mapping mobile UI onto rrweb's web-shaped events is the hardest logic in the project. It lives in the converter, so it is written once and not four times ([decision 0003](/architecture/decisions/0003-wireframe-format-and-converter)).
