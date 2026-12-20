---
title: "008: Raised and lowered letters"
description: Letters that a text draws above or below its baseline, such as a superscript or a subscript, are recorded with how far they are moved and drawn there in the replay.
status: draft
platforms: [android, ios]
---

# 008: Raised and lowered letters

The rules of [Raised and lowered letters](/features/008-raised-and-lowered-letters), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 008, rule 3".

The iOS SDK and the converter follow this spec. The Android SDK does not yet.

## Purpose

An app writes "m²" or "H₂O" by raising or lowering some letters of a text. The wireframe format has no way to say that, so a replay shows those letters smaller but on the baseline, and a price, a unit or a footnote mark reads wrong. This feature adds the missing style.

## Behavior

1. The [style of a text](/format/wireframes#text-style) and of a [span](/format/wireframes#spans) gains one field, `baselineShift`: a number, the distance the letters are moved up from the baseline of their line, as a fraction of their own font size. A negative number moves them down. It is left out when it is 0.
2. An SDK MUST record `baselineShift` for letters that the toolkit moves off the baseline by a style of the text:
   - Android, Compose: `BaselineShift` in a `SpanStyle` or a `TextStyle`. Its multiplier is the value.
   - Android, Views: `SuperscriptSpan`, `SubscriptSpan`, and any other span that changes `TextPaint.baselineShift`. The value is the shift in pixels, upwards, divided by the text size the letters are drawn at.
   - iOS: `baselineOffset` in an attributed string of UIKit or SwiftUI, and SwiftUI's `baselineOffset` modifier on a text. The value is the offset in points divided by the font size.
3. The font size recorded for such letters MUST be the size they are drawn at. A toolkit that shrinks raised letters itself, as an HTML `<sup>` in an Android View does, is recorded with the smaller size.
4. The shift MUST NOT change the place or the size of the text's box, nor its [line breaks](/format/wireframes#line-breaks): they are recorded as the device laid them out.
5. A letter that is raised or lowered because it is a different character, such as U+00B2 (²), MUST NOT get a `baselineShift`. It is text.
6. An inline box in a text is not moved by this field. Its place in its line is [`verticalAlign`](/format/wireframes#inline-content).
7. The converter MUST draw letters with `baselineShift` in a `<span>` with `vertical-align` set to the value in `em`, and with `line-height: 0`, so that the shift does not make the line taller. In a text with `shiftGrowsLines` the span has no `line-height` of its own, and the line grows as the device's did.
8. Some toolkits make a line taller for the letters they raise or lower in it: UIKit and SwiftUI make it taller by the shift. A text whose toolkit does so MUST have the field `shiftGrowsLines`, set to `true`. A text whose toolkit keeps the line's height MUST NOT have it.
9. A reader that does not know the field draws the letters on the baseline, as before.

## Format and API

- [Text style](/format/wireframes#text-style) and [spans](/format/wireframes#spans): the new field `baselineShift`.
- [Text](/format/wireframes#text): the new field `shiftGrowsLines`.
- [rrweb mapping](/format/rrweb-mapping): how the converter draws it.
- [Android](/platforms/android) and [iOS](/platforms/ios): which styles of each toolkit give the value.
- No option and no method of the public API changes.

## Errors and edge cases

- A whole text that is shifted, not a part of it, has `baselineShift` in its own style.
- A span whose shift the SDK cannot read is recorded without the field.
- A text that is masked keeps the field, and `shiftGrowsLines`: masking changes the letters, not their place.
- Raised letters that reach above their line are drawn there, over whatever is above, as on the device.

## Out of scope

- The Flutter and React Native SDKs, until each is built.
- Font features that pick superscript or subscript glyphs of a font (`sups`, `subs`). They are a matter of fonts.
- Fractions, ruby text and mathematical layout.
- Moving a whole view. That is a transform.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a text "Area in m2" whose "2" is a superscript, the SDK emits a span over the "2" with a positive `baselineShift` and the font size the "2" is drawn at.
- [ ] Given a text "H2O" whose "2" is a subscript, the SDK emits a span over the "2" with a negative `baselineShift`.
- [ ] Given a text with the character "²", the SDK emits no `baselineShift`.
- [ ] Given a text with a superscript, the box and the line breaks of the text are the same as without this feature.
- [ ] Given a span with `baselineShift` 0.5, the converter emits a `<span>` with `vertical-align: 0.5em` and `line-height: 0`.
- [ ] Given a span with `baselineShift`, a converter that does not know the field emits the letters on the baseline.
- [ ] Given a UIKit label or a SwiftUI text with a superscript, the iOS SDK emits `shiftGrowsLines`. Given a text with no shift, it emits none.
- [ ] Given a span with `baselineShift` 0.5 in a text with `shiftGrowsLines`, the converter emits a `<span>` with `vertical-align: 0.5em` and no `line-height`.
