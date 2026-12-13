---
title: Open questions
description: Things that are not decided yet. Check here before building.
status: draft
order: 2
---

# Open questions

If a task depends on one of these, stop and ask the project owner. When a question is answered, record the answer as a [decision](/architecture/decisions/) or in the relevant spec, and remove it from this page.

## Blocking

1. **React Native needs Android Views and UIKit.** React Native renders its screens as native Android Views and UIKit views. v1 records only Jetpack Compose and SwiftUI ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)), so the React Native wrapper ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)) has nothing to record. [Decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1), a draft, brings Android Views and UIKit into v1 and builds both before React Native. This question closes when it is accepted.
2. **How does the iOS SDK read a SwiftUI screen?** SwiftUI has no public view tree to walk. This needs a prototype before the iOS platform spec can be accepted.
3. **Can a toolkit supply what the format asks for?** The [wireframe format](/format/) is drafted without an SDK behind it. A prototype on Jetpack Compose has to show that the SDK can reach every view on the screen, in draw order, and read what the format records: above all backgrounds, gradients, borders, shapes, shadows, rotation and scale, line breaks and text spans.

## Scope and order

4. In what order do iOS, Flutter and React Native follow Android? The project owner decides this once the Android SDK and the converter work. [Decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1), a draft, puts Android Views and UIKit before React Native.
5. Minimum versions: Compose, iOS, Flutter and React Native. Each is chosen with that platform's prototype, when work on its SDK starts.
6. Performance budget: how much CPU, memory and data may recording use? The Compose prototype measures the example app first; the project owner sets the limits from those numbers.

## Project

7. Package names for each SDK. The project's name is `rrmobile` ([decision 0020](/architecture/decisions/0020-name-and-public-site)); the package names, such as the Android SDK's placeholder `com.example.rrmobile`, are chosen before the first release.

## API

8. Do `sampling.scroll` and `sampling.input` work apart from `sampling.mutation`? The Android SDK finds scroll positions, input values and focus by the same reading of the UI that finds UI changes, so it never records them more often than `sampling.mutation` allows ([Android](/platforms/android#how-the-ui-is-observed)). Recording them more often means reading the UI more often. The project owner decides whether the [options](/api/options#sampling) should require it.
9. **A mask marker around a recorded web view.** A web view inside a masked view, such as one marked `rrMask` on Android, has its page recorded unmasked: the page masks only by its own markers and the recording's options ([Privacy in a page](/api/web-views#privacy-in-a-page)). Either masking reaches into the page, which then masks every text and input value, or it stops at the web view. The same goes for an unmask marker around a web view. Blocking already reaches the page: a web view inside a blocked view is not recorded.

## Format

10. **Cutting a view to any shape.** The format cuts a view off only at its box, with `borderRadius` for rounded corners, so a clip of any other shape, such as cut corners, a star or a wave, is recorded as a rectangle. A clip path in the style, path data like the `clip` of a [drawing](/format/wireframes#drawings) group, would cut a view to any shape, and the converter could draw it with CSS `clip-path`. Backgrounds and borders of such shapes could follow the same way. It needs a decision record, a change to the format and work in the converter. Until then the Android SDK records a clip that is a rounded rectangle drawn as a path, such as the mask of a Material carousel item, as a rounded rectangle.
11. **The color scheme of a page in the replay.** A page that follows `prefers-color-scheme`, such as https://example.com, is drawn on the device in the color scheme its web view reports. The replay draws it in the color scheme of the browser the replay is watched in, so a page that was light on the device can be dark in the replay. Neither the page's events nor the `web` wireframe say which scheme the device used. A property of the `web` wireframe could carry it, and the converter could set `color-scheme` on the `<iframe>`. It needs a change to the format and work in the converter.
