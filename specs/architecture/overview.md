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
4. The converter turns the stored events into rrweb events, in the replay page or on a server, and the unmodified rrweb player shows them ([decision 0013](/architecture/decisions/0013-converter-typescript-library)).

## The parts

| Part                     | Where                    | What it does                                                                                                                                               |
| ------------------------ | ------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Android SDK              | `sdks/android`           | Records Jetpack Compose and Android Views in v1. Built first.                                                                                              |
| iOS SDK                  | `sdks/ios`               | Records SwiftUI and UIKit in v1.                                                                                                                           |
| Flutter SDK              | `sdks/flutter`           | Records Flutter's own UI itself, and native content through the Android and iOS SDKs.                                                                      |
| React Native SDK         | `sdks/react-native`      | A thin wrapper over the Android and iOS SDKs.                                                                                                              |
| Kotlin Multiplatform SDK | `sdks/kmp`               | Drafted and partly built. Records through the Android and iOS SDKs and through rrweb on the web, and reads Compose Multiplatform itself where they cannot. |
| Converter                | `sdks/convert`           | Wireframe format in, rrweb events out. A TypeScript library, written once.                                                                                 |
| Uploaders                | inside each SDK's folder | Wrap the recorder and send its events to a backend. A separate artifact from the recorder.                                                                 |
| Example apps             | `apps`                   | Small apps, one per platform and toolkit, for trying and testing the SDKs.                                                                                 |
| Player                   | not in this repo         | The rrweb player.                                                                                                                                          |

[Packages](/architecture/packages) shows every package these parts are published as, and which of them each one depends on.

## What keeps four SDKs consistent

The SDKs share no code ([decision 0002](/architecture/decisions/0002-no-shared-code)). Three things hold them together:

- the [wireframe format](/format/), which fixes what they emit;
- the [SDK API](/api/) contract, which fixes what they expose;
- the [conformance scenarios](/conformance/), which every SDK must pass.

## Where the hard part lives

Mapping mobile UI onto rrweb's web-shaped events is the hardest logic in the project. It lives in the converter, so it is written once and not four times ([decision 0003](/architecture/decisions/0003-wireframe-format-and-converter)).
