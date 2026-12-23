---
title: "0035: In Flutter, an icon of an icon font is recorded by its outlines, and by its pixels when they cannot be read"
description: The Flutter SDK reads the outline of an icon's letter from the font file and records it as a vector drawing; when it cannot, it records a small icon in one color with its pixels, by the option and the limit of iOS and Android Views.
status: draft
date: 2026-12-23
---

# 0035: In Flutter, an icon of an icon font is recorded by its outlines, and by its pixels when they cannot be read

This record narrows [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths) for Flutter, as [decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios) did for iOS and [decision 0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views) for Android Views.

## Context

Nearly every icon of a Flutter app is a letter of an icon font: Material Icons, Cupertino Icons, Font Awesome and the like. `Icon` draws it as a text of one letter. Recorded as a text, it replays as an empty square, because the replay has no such font.

The [wireframe format](/format/wireframes#drawings) already allows the outlines of the letters of an icon font as a vector drawing, and the native SDKs record them that way for React Native, where Android and iOS give a letter's outline. Flutter gives none. But the font is a file among the app's assets, and Dart code can read it: a font file holds each letter's outline as lines and curves.

Not every font can be read that way. A variable font draws a letter from an outline and the changes its axes make to it; an icon font may be in a form the SDK does not read; and an app may load a font the SDK cannot find.

On 2026-12-23 the project owner chose the outlines, with pixels as the fallback.

## Decision

1. A text whose letters are all in a private use area of Unicode is an icon. The Flutter SDK records it as an image, not as a text.
2. The SDK reads the letter's outline from the font file, which it loads from the app's assets by the font's family name, and records it as the image's [`vector`](/format/wireframes#drawings), with the icon's color as its `tint`. It reads fonts with TrueType outlines and fonts with CFF outlines.
3. When the outline cannot be read, because the font is not among the assets, is in a form the SDK does not read, or is drawn with a font variation the SDK does not apply, the SDK records the icon with its pixels when all of these hold:
   - it is drawn no larger than the limit on either side: the option `inlineIconSize`, 36 points unless the developer sets another, as on iOS and in Android Views;
   - it is in one color, with no shadow;
   - it is neither blocked nor masked.
4. To do so, the SDK draws that one letter, in its font, size and color, into a picture of its own, and records it as a PNG in a `data:` URL, in the `src` of the image. It draws nothing else: not the widget, not the screen, not any other text.
5. The same option sets the limit and turns the fallback off. It is on by default.
6. An icon that is neither read nor drawn is an image with no `src` and no `vector`.
7. The Flutter SDK still MUST NOT capture a screenshot, a video, or a picture of the screen, of a widget or of a layer, and MUST NOT read the pixels of any image the app shows.

## Consequences

- An icon replays as the device drew it, for the fonts most apps use, with no pixels at all.
- The SDK holds a reader for two kinds of font outline. It is the SDK's own code, in Dart.
- The pixel exception of the principles now names Flutter too, for this one case. `AGENTS.md` and the [principles](/principles) say so, and the rules are in [feature spec 011](/feature-specs/011-flutter-screens). [Feature spec 005](/feature-specs/005-small-one-color-pictures), which is accepted, still says that the Flutter SDK records no pixels; that line changes when this record is accepted.
- A letter of a private use area that is not an icon, such as a letter of a made-up script, is recorded as an image too. An app that shows such text loses it in the replay; nothing has asked for it.
- An icon in the middle of a sentence is not covered: the sentence is a text, and its private letters replay as the replay's font draws them. An [inline box](/format/wireframes#inline-content) for them can follow.
