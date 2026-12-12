---
title: Controls drawn by the app
description: A checkbox, radio button or switch that the app draws itself, such as a heart that toggles or a colour swatch, keeps its type and state and is replayed with what it shows instead of a control drawn by the replay.
status: draft
platforms: [android, ios, flutter, react-native]
---

# Controls drawn by the app

## Purpose

The format records a checkbox, a radio button and a switch by their type and state, and the replay draws a control of its own ([Controls](/format/wireframes#controls)). That suits the controls a toolkit draws. Many apps draw their own instead: a heart or a bookmark that toggles, a colour swatch to choose, a segmented button with only an icon, a toggle button with an icon and a label. The toolkit still marks them as checkboxes or radio buttons, so the replay shows a plain checkbox or radio button where the device showed a heart or a colour.

Found in the Android example app:

- The shop's wishlist heart (SHP-04, SHP-05, SHP-07) and the catalog's bookmark toggles (BTN-03) are recorded as checkboxes.
- The shop's grid and list buttons (SHP-05), segmented buttons with only an icon, are recorded as radio buttons.
- The shop's colour swatches (SHP-07) are recorded as radio buttons.
- In the catalog's toggle buttons with an icon and a label (BTN-04), the empty gap between the icon and the label is recorded as an 8 by 8 checkbox.

Such a control keeps its type and `checked`, so the replay keeps its state and toggling it is still an input event. Recording it as a plain view with its picture would show the same picture, but would lose both.

## Behavior

1. A control that the toolkit draws itself, such as Material's `Checkbox`, `RadioButton` and `Switch`, MUST be recorded as before: one wireframe with its type and state, and no children.
2. A `checkbox`, `radio` or `switch` that the app draws itself MUST keep its type and `checked`, and MUST hold what it shows as its children: its background, border and shape, its pictures and its texts, as ordinary wireframes.
3. When a control holds children, the replay MUST draw them in place of a control of its own.
4. A change to `checked` MUST still be reported with an [input event](/format/events#input). A change to what the control shows, such as an outlined heart that becomes a filled one, is a UI change.
5. In a row that is a control together with its label, the part that the toolkit draws as a control is the control, as before. When no part of the row is, the whole row MUST be the control, holding its parts. A part that shows nothing, such as a spacer, MUST NOT become the control.
6. When an SDK cannot tell whether the toolkit drew a control, it MUST record it as rule 1 says.
7. The children of a control follow the usual [privacy](/api/privacy) rules: a text inside it is masked like any other text, and a blocked control is a placeholder. The state of a control is still not masked.

Each platform page says how its SDK tells a control that the toolkit draws from one that the app draws.

## Format and API

- [Children and draw order](/format/wireframes#children-and-draw-order): `checkbox`, `radio` and `switch` may have `children`.
- [Controls](/format/wireframes#controls): rule 1 changes. A control with children is drawn from them.
- [rrweb mapping](/format/rrweb-mapping): a control with children becomes a box that holds its children and an input the replay does not show, which input events still change.
- The SDK API does not change.

## Errors and edge cases

- A checkbox that is neither on nor off is recorded as not ticked, as before.
- A disabled control keeps `disabled: true`.
- A control that the toolkit draws with a picture the app gave it, such as Material's `Switch` with an icon on its thumb, is still the toolkit's own control. The picture is not recorded.
- When `checked` and what the control shows change at the same time, both are reported.

## Out of scope

- Sliders and progress indicators that the app draws itself. They are recorded as before.
- How the replay draws the toolkit's own controls. That is still the converter's choice.
- Android Views, which v1 does not record ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)).

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given Material's `Checkbox`, `RadioButton` and `Switch`, the SDK emits each as one control with its state and no children.
- [ ] Given an icon toggle button that shows an outlined heart, the SDK emits a `checkbox` with `checked: false` that holds an image with the heart's `vector`.
- [ ] Given that button tapped, the SDK emits an input event with `checked: true` and a UI change that replaces the outlined heart with the filled one.
- [ ] Given a round colour swatch that the app made selectable as a radio button, the SDK emits a `radio` with its `checked` that holds the swatch's colour, its ring and its round shape.
- [ ] Given a segmented button that shows only an icon, the SDK emits a `radio` that holds the button's shape and the icon.
- [ ] Given a toggle button with an icon and a label, the SDK emits one `checkbox` that holds the icon and the label, and no other checkbox.
- [ ] Given a row with Material's `Checkbox` and a label, the row is a view and only the `Checkbox` part is a `checkbox`, as before.
- [ ] Given a control with children, the replay shows the children and no control of its own, and an input event changes its state without drawing one.
