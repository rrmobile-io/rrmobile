---
title: "0017: Drawings made in code are recorded as paths, and controls as they look"
description: What a view draws with code, such as the box and tick of a checkbox, a divider or a chart, is recorded as paths, and a control holds what it shows instead of being drawn by the replay.
status: accepted
date: 2026-12-12
---

# 0017: Drawings made in code are recorded as paths, and controls as they look

This record adds to [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths). Its rules still hold.

One of its consequences, that a progress indicator that shows no amount holds nothing, is changed by [decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame).

## Context

The format records a checkbox, a radio button, a switch, a slider and a progress indicator by their type and value, and the replay draws a control of its own. The reason given was that toolkits draw their controls themselves, so their look has no structure to record.

In the Android example app this goes wrong in several ways. The replay draws every control in its own blue with the browser's controls, where the device shows the app's colours and Material 3's shapes. A range slider replays as two dots, a vertical slider as two small horizontal ones, and the stop marks of a stepped slider are lost. A checkbox that the app shows but the user cannot change is not recorded at all, because it tells Compose's accessibility nothing about being a control. Controls that the app draws itself, such as a heart that toggles or a colour swatch, replay as plain checkboxes and radio buttons.

A toolkit draws its controls in code, with calls such as "fill this rounded rectangle" and "outline this path". Those calls are shapes with colours: structure, like the paths of a vector drawing. A prototype on Jetpack Compose ran Material's drawing code for a checkbox, a radio button, sliders and a vertical slider into a canvas that writes down each call instead of drawing. It got rounded rectangles, circles and paths in the theme's colours, including the checkbox the user cannot change and the mark of a checkbox that is neither on nor off. The thumb of a slider and the parts of a switch are backgrounds and borders, which the SDK already records.

Dividers are drawn the same way, and a replay does not show them today. So are charts and other drawings that an app makes on a canvas, which are placeholders today.

The project owner chose on 2026-12-12 to record what controls draw.

## Decision

1. What a view draws with code is recorded as a [drawing](/format/wireframes#drawings): each shape becomes a path, with its fill or outline colour. This covers the toolkit's drawing and the app's.
2. Pixels and text drawn in code are not recorded: a bitmap drawn in code stays out, by rule 1 of decision 0016, and so does a text.
3. A drawing that cannot be recorded, because it is too large or has nothing recordable in it, becomes a placeholder labelled `drawing` when the view has nothing else to show.
4. A control keeps its type and its value, and holds what it shows: the toolkit's drawing, the app's own content, or both. The replay draws what the control holds, and draws a control of its own only when it holds nothing.

## Consequences

- Controls replay in the app's colours and shapes, including those the user cannot change. Range and vertical sliders, stop marks and the mark of a checkbox that is neither on nor off replay as the device drew them ([feature 002](/features/002-controls-as-they-look)).
- Dividers and the other lines that a toolkit draws appear in the replay. Charts and drawings that an app makes on a canvas replay as drawn, where they were placeholders ([feature 003](/features/003-drawings-made-in-code)).
- A drawing that an app makes from what the user does or sees, such as a signature drawn with a finger or a chart of the user's data, is recorded like any other. A developer who shows such a drawing blocks it ([Privacy](/api/privacy#block)).
- An SDK runs drawing code a second time, outside the toolkit's own drawing, at each snapshot that reads the view. That costs time on the main thread, which has to fit the performance budget ([open question 5](/open-questions)).
- A drawing that changes on every frame, such as a progress indicator that shows no amount, would be sent again at every change. Such a control holds nothing, and the replay draws its own moving indicator.
- The format's controls can hold children, and the [rrweb mapping](/format/rrweb-mapping) draws them.
