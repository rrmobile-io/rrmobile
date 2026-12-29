---
title: Features
description: What rrmobile records beyond views, text and styles, one page per feature.
status: draft
---

# Features

Each feature adds something to what a replay shows. Its page says what that is, how it works and what the app has to do, if anything.

| No.                                                          | Feature                                                                                                                                                              |
| ------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [001](/features/001-vector-drawings)                         | Vector drawings: icons recorded as their paths, also inside text                                                                                                     |
| [002](/features/002-controls-as-they-look)                   | Controls as they look: checkboxes, switches and sliders replayed in the app's colours and shapes                                                                     |
| [003](/features/003-drawings-made-in-code)                   | Drawings made in code: dividers, control parts and charts recorded as paths                                                                                          |
| [004](/features/004-web-views)                               | Web pages in web views: recorded with rrweb in the page, replayed in the app's screen                                                                                |
| [005](/features/005-small-one-color-pictures)                | Small one-color pictures: on iOS, most icons recorded as a PNG in a data URL                                                                                         |
| [006](/features/006-blur)                                    | Blur: a bar's blurred background and a blurred view recorded with the strength of the blur                                                                           |
| [007](/features/007-android-views)                           | Android Views: screens built with XML layouts, AppCompat and Material Components, recorded beside Compose                                                            |
| [008](/features/008-raised-and-lowered-letters)              | Raised and lowered letters: a superscript or subscript drawn above or below its line. Planned, not built                                                             |
| [009](/features/009-uikit)                                   | UIKit: screens built with UIKit, in code or storyboards, recorded beside SwiftUI                                                                                     |
| [010](/features/010-react-native-views)                      | React Native views: text, identifiers, clipping and images of a React Native screen                                                                                  |
| [011](/features/011-flutter-screens)                         | Flutter screens: boxes, texts, inputs, controls, pictures, icons and drawings of a Flutter screen                                                                    |
| [012](/features/012-flutter-on-android-and-ios)              | Flutter on Android and iOS: one recording by the native SDK, with Flutter screens, native views, native screens and web views                                        |
| [013](/features/013-compose-multiplatform-screens)           | Compose Multiplatform screens: replayed on iOS, the desktop and the web as on Android. Built on the desktop and the web, planned on iOS                              |
| [014](/features/014-kotlin-multiplatform-on-android-and-ios) | Kotlin Multiplatform on Android and iOS: Compose screens, native screens and web views in one recording. Built on Android, and on iOS without Compose screens so far |
| [015](/features/015-compose-multiplatform-on-the-web)        | Compose Multiplatform on the web: an rrweb recording that also shows what the Compose canvas shows. Built, not published                                             |
| [016](/features/016-flutter-on-the-web)                      | Flutter on the web: one recording by rrweb, with the Flutter screens, the page around them and the HTML inside them. Drafted, not built                              |
| [017](/features/017-keyboard-in-the-replay)                  | The keyboard in the replay: a simple keyboard drawn while the phone's is open, with keys that fit the field. Built, not published                                    |

Each feature also has a spec with its rules, in `specs/feature-specs/`, written before the feature is built. The specs are internal: they are in the repo, and not on the published site.
