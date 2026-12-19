---
title: "002: Controls as they look"
description: A checkbox, radio button, switch, slider or progress indicator keeps its type and value and holds what it shows, so the replay draws it as the device did instead of drawing a control of its own.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# 002: Controls as they look

The rules of [Controls as they look](/features/002-controls-as-they-look), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 002, rule 3".

## Purpose

The format records a checkbox, a radio button, a switch, a slider and a progress indicator by their type and value, and the replay draws a control of its own ([Controls](/format/wireframes#controls)). In the Android example app that goes wrong in many places:

- Every control replays in the converter's blue with the browser's controls, where the device shows the app's colours and Material 3's shapes (SEL-01 to SEL-06).
- A range slider replays as two dots (SEL-05), a vertical slider as two small horizontal ones (SEL-06), and the stop marks of a stepped slider are lost (SEL-04).
- A checkbox or radio button that the user cannot change is not recorded at all (SEL-01, SEL-02).
- A checkbox that is neither on nor off replays as off (SEL-01).
- The check icon on a switch's thumb and a slider's own thumb and track are lost (SEL-03, SEL-04).
- Controls that the app draws itself replay as plain checkboxes and radio buttons: the shop's wishlist heart and the catalog's bookmark toggles (SHP-04, SHP-05, SHP-07, BTN-03), the shop's grid and list buttons (SHP-05) and its colour swatches (SHP-07).
- In a toggle button with an icon and a label (BTN-04), the empty gap between the icon and the label is recorded as an 8 by 8 checkbox.

[Decision 0017](/architecture/decisions/0017-drawings-made-in-code) lets a control hold what it shows. It keeps its type and value, so toggling it is still an input event.

## Behavior

1. A `checkbox`, `radio`, `switch`, `slider` or `progress` MUST keep its type and value, and MUST hold what it shows as its children: what the toolkit draws for it in code ([feature 003](/feature-specs/003-drawings-made-in-code)), and its backgrounds, borders, pictures and texts, as ordinary wireframes.
2. When a control holds children, the replay MUST draw them in place of a control of its own. When it holds none, the replay draws its own, as before.
3. A change to `checked` or to a slider's `value` MUST still be reported with an [input event](/format/events#input). A change to what the control shows, such as an outlined heart that becomes a filled one, is a UI change.
4. A progress indicator MUST hold what it draws, also when it shows no amount. Its drawing can change on every frame while its value stays the same, so what it holds MUST be read when it appears, once more one second later, and whenever its value or its size changes, and kept in between ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)). The replay turns a round one that shows no amount.
5. In a row that is a control together with its label, the part that shows the control is the control, as before. When no part does, the whole row MUST be the control, holding its parts. A part that shows nothing, such as a spacer, MUST NOT become the control.
6. A slider with two ends is recorded as two sliders, one for each thumb, each holding its thumb. The track is drawn by the view around them.
7. A view that looks like a control but tells the toolkit nothing about being one, such as a checkbox that the user cannot change, is recorded as what it shows ([feature 003](/feature-specs/003-drawings-made-in-code)), not as a control.
8. The children of a control follow the usual [privacy](/api/privacy) rules: a text inside it is masked like any other text, and a blocked control is a placeholder. The state of a control is still not masked.

Each platform page says what its SDK records inside a control. Android: [Controls](/platforms/android#controls).

## Format and API

- [Children and draw order](/format/wireframes#children-and-draw-order): the controls may have `children`.
- [Controls](/format/wireframes#controls): rule 1 changes. A control with children is drawn from them.
- [rrweb mapping](/format/rrweb-mapping#controls): a control with children becomes a box that holds its children and a hidden input, which input events still change.
- The SDK API does not change.

## Errors and edge cases

- A checkbox that is neither on nor off is still recorded with `checked: false`. Its drawing shows the mark the device showed.
- A disabled control keeps `disabled: true`, and its drawing shows the colours the device showed.
- A control that animates when it changes, such as a checkbox drawing its tick, is recorded as it is at each snapshot.
- When `checked` and what the control shows change at the same time, both are reported.

## Out of scope

- How the replay draws a control that holds nothing. That is still the converter's choice.
- Android Views. v1 records them ([decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1)), and their own feature spec covers them.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given Material's `Checkbox`, ticked, the SDK emits a `checkbox` with `checked: true` that holds a drawing of the box and the tick in the theme's colours.
- [ ] Given a stepped slider, the SDK emits a `slider` with its `value` that holds the drawing of its track, stop marks included, and its thumb.
- [ ] Given a range slider, the SDK emits two sliders that each hold a thumb, and the drawing of the track behind them.
- [ ] Given a vertical slider, the SDK emits a `slider` whose drawing is as tall as the device drew it.
- [ ] Given a switch with an icon on its thumb, the SDK emits a `switch` that holds its track, its thumb and the icon.
- [ ] Given an icon toggle button that shows an outlined heart, the SDK emits a `checkbox` with `checked: false` that holds an image with the heart's `vector`. Tapped, the SDK emits an input event with `checked: true` and a UI change that replaces the outlined heart with the filled one.
- [ ] Given a round colour swatch that the app made selectable as a radio button, the SDK emits a `radio` that holds the swatch's colour, its ring and its round shape.
- [ ] Given a toggle button with an icon and a label, the SDK emits one `checkbox` that holds the icon and the label, and no other checkbox.
- [ ] Given Material's `Checkbox` that the user cannot change, the SDK emits an image with its drawing and no `checkbox`.
- [ ] Given a progress indicator that shows no amount, the SDK emits a `progress` with no `value` that holds its drawing, and after its first second it sends no change while it moves.
- [ ] Given a round `progress` with no `value` that holds children, the replay turns it.
- [ ] Given a control with children, the replay shows the children and no control of its own, and an input event changes its state without drawing one.
