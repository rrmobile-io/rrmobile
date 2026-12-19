---
title: "006: Blur"
description: A view that blurs what is behind it, such as the background of a bar, and a view that is drawn blurred itself are recorded with the strength of the blur and replayed with CSS.
status: accepted
platforms: [ios]
---

# 006: Blur

The rules of [Blur](/features/006-blur), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 006, rule 3".

## Purpose

iOS draws the background of a navigation bar, a tab bar, a sheet and many of an app's own surfaces as a material: it blurs what is behind the view and does not fill it with a color. The format records no blur, so in a replay such a view has no background, and what scrolls under a bar shows through its title. This feature adds blur to the format. An SDK records how strong a blur is and never what it looks like, so no pixels are read.

## Behavior

### In the format

1. A wireframe's style MAY have `backdropBlur`, a number. What lies behind the wireframe's box is drawn blurred inside the box. The wireframe's background, its border and what it holds are drawn over that, and are not blurred.
2. A wireframe's style MAY have `blur`, a number. The wireframe and everything inside it are drawn blurred.
3. Both numbers have the unit of a shadow's `blur`: twice the standard deviation of the blur, in points. An SDK converts the number its platform uses. A property that is left out, or is 0, is no blur.
4. `backdropBlur` follows the box and its `borderRadius`, as a background does.
5. An SDK MUST record a blur only from what the toolkit says about the view. It MUST NOT read the screen, or the pixels of a view, to find one.
6. A material does more than blur: it makes what is behind it lighter or darker and changes its saturation. An SDK records that as the wireframe's `backgroundColor`, a color that is partly transparent and is drawn over the blurred backdrop. The format has no other property for it.
7. A view that changes its blur is sent in a [UI change](/format/events#ui-change), as for any other style property.
8. A blur is how a view looks, and is no privacy control. A text inside a blurred view is recorded as a text, and is masked by the same rules as any other text ([Privacy](/api/privacy)).
9. Both properties are new style properties, so the format's version stays 1 ([Versioning](/format/versioning#changes-that-keep-the-version)).

### In the converter

10. The converter MUST write `backdropBlur` as `backdrop-filter: blur()` and as `-webkit-backdrop-filter: blur()`, with half the number in pixels: CSS takes the standard deviation.
11. The converter MUST write `blur` as `filter: blur()`, with half the number in pixels.
12. A number that is not above 0, or is no number, writes nothing.

### On iOS

13. The iOS SDK MUST record `backdropBlur` for a SwiftUI material, such as `.regularMaterial` or `.bar`. SwiftUI's display list holds a material as an item of its own with the radius of its blur. The wireframe has the box of the shape the material fills, and its `borderRadius`.
14. The iOS SDK MUST record `blur` for a SwiftUI view with `blur(radius:)`. The display list holds the radius.
15. The iOS SDK MUST record `backdropBlur` for a `UIVisualEffectView` that blurs: one whose `effect` is a `UIBlurEffect`, one whose `effect` is glass (iOS 26), and the one a navigation bar or a tab bar of iOS 17 and 18 draws its background in. UIKit does not say how strong the blur is or which material it is, so the SDK records the radius of SwiftUI's regular material, and for glass a radius it chooses.
16. The iOS SDK MUST record `backdropBlur` for the views UIKit itself blurs with from iOS 26, which have no public description: the edge of a scrolling view under a bar, the glass behind the buttons of a navigation bar, and the glass of a tab bar. The SDK knows them by the class of the view, as it knows a map ([iOS](/platforms/ios#uikit-views)). Their names are kept with the other names the SDK reads by, for each iOS release they were tested on.
17. The iOS SDK MUST record `backdropBlur` for SwiftUI's `glassEffect()` of iOS 26, with the `borderRadius` of the shape the display list gives for it.
18. SwiftUI says how a material changes the luminance of what is behind it, and the SDK works the `backgroundColor` of rule 6 out from that. Where the toolkit does not say, for a view of UIKit's and for glass, the color is one the SDK chooses for the light or the dark appearance. The numbers are in the [iOS](/platforms/ios#blur) page.
19. The edge of a scrolling view under a bar fades out towards the content. It is recorded with a `backgroundGradient` from the color of rule 18 to the same color fully transparent. Its blur is a `view` inside it with `backdropBlur`, over the part nearest the bar: the format has one strength for a box.
20. A material inside a blocked view is not recorded. A masked view keeps its blur: masking changes only `text` and `value`.

A probe read these on simulators of iOS 17.5, 18.5 and 26.5. A SwiftUI regular material had a blur radius of 29.5 and an ultra-thin one 22.5, each with a change of saturation, of brightness and a curve for luminance. `blur(radius: 6)` had a radius of 6. A `UIVisualEffectView` gave its effect and nothing about its strength.

The SDK was then run in the example app on simulators of the same three releases, and its replays were compared with the screen by eye: a navigation bar over a scrolled list on each release, the tab bar and the bar buttons of iOS 26.5, and the app's own materials and glass on iOS 26.5. No device has run it.

## Format and API

- [Style](/format/wireframes#style): `backdropBlur` and `blur` join the properties of every wireframe, and "Blur" leaves [Not recorded in v1](/format/wireframes#not-recorded-in-v1).
- [rrweb mapping](/format/rrweb-mapping#style): the two CSS properties of rules 10 and 11.
- [iOS](/platforms/ios#blur): what is read for each kind of view, the names of rule 16, and the numbers of rules 15, 18 and 19.
- No public API changes. There is no option for blur.

## Errors and edge cases

- A reader that does not know the two properties ignores them. A bar is then filled with its `backgroundColor` alone, which lets what is under it show through less than before, and not blurred.
- A material whose blur radius the SDK cannot read is recorded with the radius of SwiftUI's regular material.
- A release of iOS that names the views of rule 16 differently records them as before this feature, with no background. Nothing is reported.
- UIKit gives the views of a bar a dark appearance while dark content is under the bar, and draws the bar's glass as the window is. The glass, and the glyphs on it, are recorded in the window's appearance. Glass that UIKit itself turns dark over dark content is recorded light.
- A view with both `opacity` and `backdropBlur` is replayed by the browser with the blur made transparent too.
- A view with `blur` and a `backdropBlur` inside it: the browser may draw the inner one without its backdrop. No check has looked at it.
- A blur whose radius changes over time, such as a view that comes in out of a blur, is recorded at each reading, as any style is.
- A text drawn over a material or on glass is drawn by SwiftUI through a filter of its own, and reaches the display list in a form the SDK cannot read. It is a placeholder labelled `drawing`, as before this feature, on all three releases.
- The glass of iOS 26 bends what is behind it at its edges. The replay blurs and tints, and does not bend.
- The edge of a scrolling view takes its color from the page behind it. The SDK cannot know that color, and records white in the light appearance and black in the dark one.

## Out of scope

- A material's saturation, brightness and luminance curve as properties of their own. Rule 6 stands in for them.
- A blur that is stronger in one part of a view than in another, other than the edge of rule 19.
- A blend mode, and any other drawing effect.
- The Android, Flutter and React Native SDKs. Compose's `Modifier.blur` can follow as `blur`.
- An option to turn blur off.
- Recording a text that is drawn over a material as a text.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a SwiftUI shape filled with `.regularMaterial`, the SDK emits a view with `backdropBlur` of twice the material's radius and a partly transparent `backgroundColor`.
- [ ] Given the same shape with rounded corners, the view has the shape's `borderRadius`.
- [ ] Given a SwiftUI text with `blur(radius: 6)`, the SDK emits a view with `blur` 12 that holds the text.
- [ ] Given a `UIVisualEffectView` with a `UIBlurEffect`, the SDK emits a view with `backdropBlur`.
- [ ] Given a `UIVisualEffectView` with no effect, the SDK emits no `backdropBlur`.
- [ ] Given a navigation bar over a scrolled list, on each iOS release the SDK supports, the replay shows nothing sharp under the bar's title.
- [ ] Given a bar button of iOS 26 in a bar that UIKit made dark, in a light window, the SDK emits its glass with the light color.
- [ ] Given a SwiftUI scrolling view of iOS 26 whose edge appears as it scrolls, the SDK emits the edge and does not send what scrolls again.
- [ ] Given a material inside a blocked view, the SDK emits only the placeholder of the blocked view.
- [ ] Given a blur radius that changes, the SDK emits a UI change with the new number.
- [ ] Given a wireframe with `backdropBlur` 40, the converter emits `backdrop-filter: blur(20px)` and `-webkit-backdrop-filter: blur(20px)`.
- [ ] Given a wireframe with `blur` 12, the converter emits `filter: blur(6px)`.
- [ ] Given a wireframe with `backdropBlur` 0, the converter emits no `backdrop-filter`.
