---
title: Feature specs
description: The spec of each feature, with its rules and acceptance checks; internal, and how a feature spec is written and approved.
status: draft
---

# Feature specs

Each feature has two pages with the same number and name. Its page in [Features](/features/) is for the people who use rrmobile: what the feature does, how it works and what a replay shows, in plain words. Its spec here is for the people who build the SDKs and the converter: the rules every SDK follows, numbered, its edge cases and its acceptance checks.

The specs are internal, like the decisions: they are in the repo and the local preview, and the published docs leave them out. Code and tests cite a rule as "feature spec 004, rule 19".

| No.                                                               | Spec                                                                                                                                                                                                |
| ----------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [001](/feature-specs/001-vector-drawings)                         | Vector drawings: icons recorded as their paths, also inside text                                                                                                                                    |
| [002](/feature-specs/002-controls-as-they-look)                   | Controls as they look: checkboxes, switches and sliders replayed in the app's colours and shapes                                                                                                    |
| [003](/feature-specs/003-drawings-made-in-code)                   | Drawings made in code: dividers, control parts and charts recorded as paths                                                                                                                         |
| [004](/feature-specs/004-web-views)                               | Web pages in web views: recorded with rrweb in the page, replayed in the app's screen                                                                                                               |
| [005](/feature-specs/005-small-one-color-pictures)                | Small one-color pictures: on iOS, most icons recorded as a PNG in a data URL                                                                                                                        |
| [006](/feature-specs/006-blur)                                    | Blur: a bar's blurred background and a blurred view recorded with the strength of the blur                                                                                                          |
| [007](/feature-specs/007-android-views)                           | Android Views: screens built with XML layouts, AppCompat and Material Components, recorded beside Compose                                                                                           |
| [008](/feature-specs/008-raised-and-lowered-letters)              | Raised and lowered letters: a superscript or subscript drawn above or below its line. Planned, not built                                                                                            |
| [009](/feature-specs/009-uikit)                                   | UIKit: an app's own UIKit screens, with markers in Swift and Interface Builder, layers and `draw(_:)`                                                                                               |
| [010](/feature-specs/010-react-native-views)                      | React Native views: its own text views, its two identifiers, clipping, images and recycling, read by the native SDKs                                                                                |
| [011](/feature-specs/011-flutter-screens)                         | Flutter screens: read by having Flutter paint them into a recorder, with no class of Material or Cupertino                                                                                          |
| [012](/feature-specs/012-flutter-on-android-and-ios)              | Flutter on Android and iOS: the native recorder is the host, and the Flutter recorder its guest                                                                                                     |
| [013](/feature-specs/013-compose-multiplatform-screens)           | Compose Multiplatform screens: read by one reader in common Kotlin on iOS, the desktop and the web, and recorded by the SDK itself on the desktop. Built on the desktop and the web, planned on iOS |
| [014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios) | Kotlin Multiplatform on Android and iOS: the native SDK owns the recording, and Compose on iOS is its guest. Built on Android, and on iOS without Compose screens so far                            |
| [015](/feature-specs/015-compose-multiplatform-on-the-web)        | Compose Multiplatform on the web: rrweb records the page, and the canvas is read, converted in the browser and added to its recording. Built, not published                                         |
| [016](/feature-specs/016-flutter-on-the-web)                      | Flutter on the web: rrweb is the host, the Flutter recorder its guest, and the converter runs in the browser. Drafted, not built                                                                    |
| [017](/feature-specs/017-keyboard-in-the-replay)                  | The keyboard in the replay: the converter draws a stand-in while the phone's keyboard is open, with keys that fit the field. Built with blank letter keys; the keyboard's language is not built     |

## Writing a feature

1. Copy `_template.md` here to `NNN-short-name.md`, using the next free number, for example `007-maps.md`. Copy `specs/features/_template.md` to `specs/features/` with the same name.
2. Fill in every section of both. Keep `status: draft` on both.
3. The project owner reviews the two pages in the local preview and sets `status: accepted`.
4. Build from the accepted spec.
5. When at least one SDK ships the feature, set `status: implemented`.
6. When the behavior changes, the spec changes, and so does the feature page where a developer would see the difference.

## What a good feature spec has

- Behavior written as numbered statements that use MUST, SHOULD and MAY. A rule keeps its number: code and tests cite it.
- Links to the [wireframe format](/format/) and [SDK API](/api/) pages, without repeating them.
- A clear "Out of scope" section.
- Acceptance checks that map to [conformance scenarios](/conformance/).

## What a good feature page has

- What the feature shows in a replay, and why it matters, first.
- How it works, in plain words and in order. A diagram where it helps.
- What the app has to do, with code for each platform, or that it has nothing to do.
- What privacy does to it, and its limits, as a developer would meet them.
- No MUST, SHOULD or MAY, and no rule numbers. A published page names no decision.
