---
title: iOS
description: Scope and rules for the iOS SDK. Records SwiftUI in v1.
status: draft
order: 2
---

# iOS

## Scope

|             |                                           |
| ----------- | ----------------------------------------- |
| Code        | `sdks/ios`                                |
| Language    | Swift                                     |
| v1 toolkit  | SwiftUI                                   |
| Later       | UIKit                                     |
| Build order | After Android; exact position not decided |

## Rules

1. The SDK MUST NOT share code with any other SDK.
2. The SDK MUST NOT capture screenshots or bitmaps.
3. The public API SHOULD follow Swift conventions: `async`/`await` for async work.
4. `Package.swift` MUST live at the repo root and point into `sdks/ios`. Plain version tags such as `1.2.0` are iOS releases ([decision 0009](/architecture/decisions/0009-repo-tooling-and-releases)).

## To be decided

- **How the SDK reads a SwiftUI screen.** SwiftUI has no public view tree to walk. This needs a prototype before this page can be accepted.
- Minimum iOS version.
- How the SDK detects screen changes.
- How image URLs are obtained from image libraries.
- How the SDK runs its script in a `WKWebView` and receives the page's events ([feature 004](/features/004-web-views)).
- Package name and distribution.
