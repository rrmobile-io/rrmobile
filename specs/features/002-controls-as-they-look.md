---
title: Controls as they look
description: A checkbox, radio button, switch, slider or progress indicator holds what it shows, and the replay draws that in place of a control of its own.
status: accepted
platforms: [android, ios, flutter, react-native]
---

# Controls as they look

Checkboxes, radio buttons, switches, sliders and progress indicators replay as they looked on the device: in the app's colors and shapes, with their thumbs, tracks, stop marks and check icons. They stay controls in the recording, so a tap that toggles one is still an input event.

## How it works

1. **A control keeps its type and value,** such as a switch that is on or a slider at 0.4, as before.
2. **It also holds what it shows:** what the toolkit draws for it in code ([Drawings made in code](/features/003-drawings-made-in-code)), and its backgrounds, borders, pictures and texts.
3. **The replay draws what the control holds,** in place of a control of its own. A control that holds nothing is drawn by the replay itself, as before.
4. **Changes are reported as before.** Turning a checkbox on or moving a slider is an input event. A change to how the control looks, such as an outlined heart that becomes a filled one, is a UI change.

A progress indicator can change on every frame while its value stays the same. So the SDK reads it when it appears, once more a second later, and whenever its value or its size changes. The replay turns a round one that shows no amount.

## Set it up

Nothing: it is on in every recording.

## What a replay shows

- Controls in the app's own colors and shapes, also when they are disabled.
- A slider with two thumbs as two sliders, one for each thumb, over the track. Vertical sliders, and the stop marks of a stepped slider.
- A checkbox that is neither on nor off with the mark the device showed.
- In a row made of a control and its label, the part that shows the control is the control. When no part does, the whole row is.
- A view that looks like a control but does not tell the toolkit it is one, such as a checkbox the user cannot change, as what it draws. It is not a control in the recording, and a change to it is a UI change.

On iOS, SwiftUI's `Toggle`, `Slider` and `ProgressView` in their standard styles are recorded this way. iOS has no checkbox and no radio button.

## Privacy

- A text inside a control is masked like any other text, and a blocked control is a placeholder.
- The state of a control, such as on or off, and a slider's value, are not masked.

## Limits

- A control that animates when it changes, such as a checkbox drawing its tick, is recorded as it is at each snapshot.
- A checkbox that is neither on nor off is still recorded as off. Only its drawing shows the mark.
- How the replay draws a control that holds nothing is up to the replay.
- On Android, this covers Compose. Android Views are not part of it.
