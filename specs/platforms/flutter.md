---
title: Flutter
description: Scope and rules for the Flutter SDK. Independent of the native SDKs.
status: draft
order: 3
---

# Flutter

## Scope

|             |                                           |
| ----------- | ----------------------------------------- |
| Code        | `sdks/flutter`                            |
| Language    | Dart                                      |
| v1 toolkit  | Flutter's own UI tree                     |
| Build order | After Android; exact position not decided |

Flutter draws its own UI and does not use native views for it. The Flutter SDK walks Flutter's own tree and does not depend on the Android or iOS SDKs ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)).

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow Dart conventions: Futures and Streams for async work.

## To be decided

- Minimum Flutter version.
- How the SDK reads a Flutter screen.
- How native views embedded in a Flutter screen are recorded. A placeholder is the default under [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths).
- How the SDK records the page of a web view embedded in a Flutter screen ([feature 004](/features/004-web-views)).
- Package name and distribution.
