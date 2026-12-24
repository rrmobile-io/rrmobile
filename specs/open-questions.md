---
title: Open questions
description: Things that are not decided yet. Check here before building.
status: draft
order: 2
---

# Open questions

If a task depends on one of these, stop and ask the project owner. When a question is answered, record the answer as a [decision](/architecture/decisions/) or in the relevant spec, and remove it from this page.

## Blocking

1. **Does the iOS SDK's way of reading SwiftUI hold on a device?** SwiftUI has no public view tree to walk. The SDK reads the list SwiftUI keeps of what it last drew, by reflection, together with the UIKit view tree ([iOS](/platforms/ios#how-a-screen-is-read)). A prototype showed this on the simulators of iOS 17.5, 18.5 and 26.5. It has to be shown on a device: 0.1.0 was released on 2026-12-19 before it was. Whether App Review accepts an app that reads SwiftUI's private structure this way is not known either.
2. **Can a toolkit supply what the format asks for?** The [wireframe format](/format/) is drafted without an SDK behind it. A prototype on Jetpack Compose has to show that the SDK can reach every view on the screen, in draw order, and read what the format records: above all backgrounds, gradients, borders, shapes, shadows, rotation and scale, line breaks and text spans.

## Scope and order

3. In what order do iOS, Flutter and React Native follow Android? The project owner decides this once the Android SDK and the converter work. [Decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1) puts Android Views and UIKit before React Native.
4. Minimum version of each platform. Jetpack Compose is chosen: 1.10, which the Android SDK's artifact for Compose depends on ([decision 0040](/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact)). iOS is chosen: iOS 17 ([iOS](/platforms/ios)). React Native is chosen: 0.87, with Expo SDK 58 ([decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges)). Flutter is chosen: 3.44 ([decision 0036](/architecture/decisions/0036-flutter-packages-platforms-and-versions)).
5. Performance budget: how much CPU, memory and data may recording use? The Compose prototype measures the example app first; the project owner sets the limits from those numbers.

## API

6. Do `sampling.scroll` and `sampling.input` work apart from `sampling.mutation`? The Android SDK finds scroll positions, input values and focus by the same reading of the UI that finds UI changes, so it never records them more often than `sampling.mutation` allows ([Android](/platforms/android#how-the-ui-is-observed)). Recording them more often means reading the UI more often. The project owner decides whether the [options](/api/options#sampling) should require it.
7. **A mask marker around a recorded web view.** A web view inside a masked view, such as one marked `rrMask` on Android, has its page recorded unmasked: the page masks only by its own markers and the recording's options ([Privacy in a page](/api/web-views#privacy-in-a-page)). Either masking reaches into the page, which then masks every text and input value, or it stops at the web view. The same goes for an unmask marker around a web view. Blocking already reaches the page: a web view inside a blocked view is not recorded.

## Format

8. **Cutting a view to any shape.** The format cuts a view off only at its box, with `borderRadius` for rounded corners, so a clip of any other shape, such as cut corners, a star or a wave, is recorded as a rectangle. A clip path in the style, path data like the `clip` of a [drawing](/format/wireframes#drawings) group, would cut a view to any shape, and the converter could draw it with CSS `clip-path`. Backgrounds and borders of such shapes could follow the same way. It needs a decision record, a change to the format and work in the converter. Until then the Android SDK records a clip that is a rounded rectangle drawn as a path, such as the mask of a Material carousel item, as a rounded rectangle.
9. **The color scheme of a page in the replay.** A page that follows `prefers-color-scheme`, such as https://example.com, is drawn on the device in the color scheme its web view reports. The replay draws it in the color scheme of the browser the replay is watched in, so a page that was light on the device can be dark in the replay. Neither the page's events nor the `web` wireframe say which scheme the device used. A property of the `web` wireframe could carry it, and the converter could set `color-scheme` on the `<iframe>`. It needs a change to the format and work in the converter.
10. **A screen's name in a Flutter recording on the web.** On the web rrweb makes the recording, and the Flutter SDK adds what Flutter draws to it ([feature spec 016](/feature-specs/016-flutter-on-the-web)). rrweb has no screen change. Its meta event holds the page's address, and its player starts a replay from the last meta event before the time it is sent to, so a meta event has to be followed by a full snapshot of the page. `setScreenName` therefore adds nothing to such a recording yet. It could add a custom event of rrweb's that holds the name, under a tag that backends can rely on. Where Dart started rrweb it could take a full snapshot of the page with each screen change, which records the whole page again each time and still leaves the name in no field of rrweb's. Or the page's address stays the only name.

## Kotlin Multiplatform

The Kotlin Multiplatform SDK is a draft, built for Android, iOS, the desktop and the web ([Kotlin Multiplatform](/platforms/kmp), [decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk)). A prototype read Compose on iOS, the desktop and the web. What is left of questions 11 and 12 is settled before the first release.

11. **What does the reader do with a Compose it was not built with?** A prototype read the example app's catalog on iOS, the desktop and the web with one reader in common Kotlin and no reflection, on Kotlin 2.5.0 and Compose Multiplatform 1.13.0 ([feature spec 013](/feature-specs/013-compose-multiplatform-screens)). Text and the order nodes are drawn in are only in declarations Compose marks `internal`, and the owner chose how the SDK uses them: its own build names Compose's modules as friend modules. Kotlin does not support that for another library, and Compose may change an internal declaration in any release. One thing is found out: the reader, built as a library of its own and used from the example app's build, links and reads in full on iOS and on the web, as it does on the desktop. Two things still have to be found out before a release. What happens in an app whose Compose is newer than the one the SDK was built with, when a declaration is gone, on each target: the SDK has a reading without text for that case, and it has never run against a Compose it cannot read. And what a reading costs on a real device.
12. **The lowest Kotlin and Compose Multiplatform.** The SDK is built with Kotlin 2.5.0 and Compose Multiplatform 1.13.0, the versions of the example app, for Android, iOS on arm64, the iOS simulator on arm64, the desktop and Wasm. The owner chose that for the build. Kotlin/JS and the iOS simulator of an Intel Mac are not in v1. The lowest versions a release supports are open: they are tested, and chosen by the owner, before the first release.
