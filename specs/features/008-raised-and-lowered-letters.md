---
title: Raised and lowered letters
description: A superscript or a subscript in a text, such as the 2 in m² written with a style, is drawn above or below the line in a replay, as the app drew it.
status: draft
platforms: [android, ios]
---

# Raised and lowered letters

A replay shows a superscript or a subscript where the app drew it: the 2 of "m²" above the line, the 2 of "H₂O" below it. Its rules are in its spec, `specs/feature-specs/008-raised-and-lowered-letters.md`.

This feature is built on iOS. On Android it is planned and not built yet: there a replay shows such letters smaller, on the line.

## How it works

1. The app raises or lowers some letters of a text with a style of its toolkit.
2. The SDK records how far those letters are moved, as a part of their font size, beside the size they are drawn at.
3. The replay draws them that far above or below the line. The line keeps its height where the app's did, and grows where the app's grew: iOS makes a line taller for the letters it raises or lowers in it.

## Set it up

Nothing. It is on in every recording.

## What a replay shows

- Superscripts and subscripts in their place, in Compose, in Android Views, in UIKit and in SwiftUI.
- The rest of the text, its lines and its box exactly as before.

## Privacy

Masking a text changes its letters and keeps their place. Blocking a view leaves out the text, and this with it.

## Limits

- A superscript that is a character of its own, such as "²", is text. Nothing changes for it.
- Fractions, ruby text and mathematics are not covered.
- The screens of the Flutter and React Native SDKs are not covered.
