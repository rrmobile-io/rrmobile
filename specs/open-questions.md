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
4. Minimum version of Compose. It is chosen with the platform's prototype. iOS is chosen: iOS 17 ([iOS](/platforms/ios)). React Native is chosen: 0.87, with Expo SDK 58 ([decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges)). Flutter is chosen: 3.44 ([decision 0036](/architecture/decisions/0036-flutter-packages-platforms-and-versions)).
5. Performance budget: how much CPU, memory and data may recording use? The Compose prototype measures the example app first; the project owner sets the limits from those numbers.

## API

6. Do `sampling.scroll` and `sampling.input` work apart from `sampling.mutation`? The Android SDK finds scroll positions, input values and focus by the same reading of the UI that finds UI changes, so it never records them more often than `sampling.mutation` allows ([Android](/platforms/android#how-the-ui-is-observed)). Recording them more often means reading the UI more often. The project owner decides whether the [options](/api/options#sampling) should require it.
7. **A mask marker around a recorded web view.** A web view inside a masked view, such as one marked `rrMask` on Android, has its page recorded unmasked: the page masks only by its own markers and the recording's options ([Privacy in a page](/api/web-views#privacy-in-a-page)). Either masking reaches into the page, which then masks every text and input value, or it stops at the web view. The same goes for an unmask marker around a web view. Blocking already reaches the page: a web view inside a blocked view is not recorded.

## Format

8. **Cutting a view to any shape.** The format cuts a view off only at its box, with `borderRadius` for rounded corners, so a clip of any other shape, such as cut corners, a star or a wave, is recorded as a rectangle. A clip path in the style, path data like the `clip` of a [drawing](/format/wireframes#drawings) group, would cut a view to any shape, and the converter could draw it with CSS `clip-path`. Backgrounds and borders of such shapes could follow the same way. It needs a decision record, a change to the format and work in the converter. Until then the Android SDK records a clip that is a rounded rectangle drawn as a path, such as the mask of a Material carousel item, as a rounded rectangle.
9. **The color scheme of a page in the replay.** A page that follows `prefers-color-scheme`, such as https://example.com, is drawn on the device in the color scheme its web view reports. The replay draws it in the color scheme of the browser the replay is watched in, so a page that was light on the device can be dark in the replay. Neither the page's events nor the `web` wireframe say which scheme the device used. A property of the `web` wireframe could carry it, and the converter could set `color-scheme` on the `<iframe>`. It needs a change to the format and work in the converter.

## Flutter on the web

These come before [Flutter on the web](/feature-specs/016-flutter-on-the-web) is built. Until then the web is recorded in Dart.

10. **How does what Flutter draws over HTML end up over it in a replay?** The Flutter screen goes into one frame that the SDK puts under Flutter's whole view, and rrweb records the HTML inside a Flutter screen, an `HtmlElementView`, as the element it is, above that frame. So a replay shows the HTML over everything Flutter drew, also over what Flutter drew on top of it. A prototype confirmed that: two HTML boxes covered a Flutter dialog. The project owner chooses between:
    - **A frame for each layer.** The guest splits its subtree by draw order: what is drawn over an HTML view goes into a layer above it. The first layer stays in the frame under Flutter's view. Each other layer goes into a frame that exists only in the recording: the plugin adds it to rrweb's stream inside Flutter's own scene element, right after the element of the HTML view it is over, and nothing is added to the live page. A prototype with the SDK's Dart recorder showed a dialog, its dimming and a badge over HTML at the right places, in rrweb's player as it is. It costs a subtree and a comparison for each layer, it follows Flutter's own elements, which a version of Flutter can change, and the converter's document has to be clear instead of white in the upper layers.
    - **One frame, and the limit is written down.** HTML inside a Flutter screen is always shown over what Flutter drew.
    - **One frame, and an HTML view that Flutter draws over is not shown.** Its place is an empty box while something of Flutter's covers it.

    The same question is open for any SDK that draws on a canvas in a page.

11. **How are Flutter's own elements kept out of a recording the page started?** The SDK keeps the input Flutter types into, its accessibility elements and its canvases out of rrweb's recording. When Dart starts rrweb it chooses the options that do so. When the page started rrweb, the SDK does not know the page's options: the marks rrweb looks for by default, such as the class `rr-block`, can have other names there. Either `attach` takes those names, or the SDK joins only a recording whose marks it can tell, or the page is told what to set. A page that is joined lists rrmobile's plugin in its rrweb call, so what it has to set could come with the plugin.
12. **How does a backend tell an rrweb recording from one in the wireframe format?** The Flutter uploader would send rrweb's events from the web and wireframe events from the other platforms, with the same protocol. An rrweb meta event has no `rrmobile` object, so the events say it themselves, but only once the first event is read. The [recording's metadata](/api/uploader#recording-metadata) could say it instead, which changes the uploader's contract.
