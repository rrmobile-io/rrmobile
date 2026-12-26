---
title: "005: Small one-color pictures"
description: On iOS, and for a vector drawable in Android Views, a picture that is drawn in one color and no larger than 36 by 36 points, such as most icons, is recorded as a PNG in a data URL and drawn in the replay.
status: accepted
platforms: [ios, android]
---

# 005: Small one-color pictures

The rules of [Small one-color pictures](/features/005-small-one-color-pictures), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 005, rule 3".

## Purpose

SwiftUI draws most icons from a decoded picture in one color, and keeps no path for them, so a replay of an iOS app shows an empty box wherever the app showed an icon. [Decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios) lets the iOS SDK record such a picture with its pixels when it is small. Every other picture stays without pixels.

Android Views draw most icons from a vector drawable, and Android gives an app no path of one, so the same holds there: every icon of a View is an empty box. [Decision 0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views) lets the Android SDK record a small vector drawable in one color with its pixels, by the same option and the same limit. Compose keeps the paths of its icons, which are recorded as [vector drawings](/feature-specs/001-vector-drawings).

## Behavior

Rules 1 to 10 are those of the iOS SDK. Rules 2, 5, 6, 7 and 8 hold for the Android SDK too, and rules 11 to 20 add what is Android's own.

### iOS

1. The iOS SDK MUST record a picture with its pixels only when all of these hold:
   - the toolkit draws it in one color: it uses only the picture's transparency and fills it with a tint;
   - its width and its height, as drawn, are each no more than `inlineIconSize` points;
   - `inlineIconSize` is not 0;
   - it is not inside a blocked view;
   - it is not masked: it is not inside a masked view, and it does not carry the toolkit's own mark for sensitive data.
2. Such a picture MUST be an [`image`](/format/wireframes#image) whose `src` is `data:image/png;base64,` followed by the PNG file in Base64.
3. The PNG MUST show the picture as the device drew it: in its tint, with its transparency.
4. The PNG MUST NOT have more pixels on a side than `inlineIconSize` times the screen's pixels per point. A picture that has more is scaled down to that. A picture is never scaled up.
5. A `data:` URL longer than the option [`maxInlineIconLength`](/api/options#images), 10,000 characters by default, MUST be left out. The image is then an empty box.
6. A picture that the toolkit draws as paths MUST stay a [vector drawing](/feature-specs/001-vector-drawings). An image has `src` or `vector`, never both.
7. `transformImageUrlFn` MUST NOT be called for such a picture. It has no address.
8. When the picture or its tint changes, the new `src` MUST be sent in a [UI change](/format/events#ui-change).
9. The SDK MUST NOT read the pixels of any other picture.
10. The SDK SHOULD make the PNG of a picture once, and use it again for as long as the picture and its tint stay the same.

### Android Views

11. The Android SDK MUST record a picture in an Android View with its pixels only when all of these hold:
    - it is a vector drawable: of the class `VectorDrawable` or `AnimatedVectorDrawable`, or AndroidX's `VectorDrawableCompat` or `AnimatedVectorDrawableCompat`, and not of a class that extends one, whose drawing code is the app's and may draw anything;
    - its width and its height, as drawn, are each no more than `inlineIconSize` points. The size as drawn is the drawable's bounds as the view draws them, such as the place an `ImageView`'s scale type gives it. A pixel more is allowed for the rounding of a view's bounds to whole pixels;
    - `inlineIconSize` is not 0;
    - it is not inside a blocked view;
    - it is not masked: it is not inside a masked view, by a marker or by `maskTextSelector`, and it is not in a view that Android marks as sensitive ([feature spec 007](/feature-specs/007-android-views), rule 39). The keywords of an identifier mask texts, not pictures, as on iOS;
    - it is drawn in one color (rule 13).
12. The SDK MUST NOT read the pixels of any other picture, whatever its size and its tint: a bitmap, a nine-patch, an animated image, a picture drawable, an adaptive icon, a picture of a class the SDK does not know or of a class that extends a vector drawable. A vector drawable inside a drawable that changes how it draws, such as a clip, scale, rotate or transition drawable, is not drawn either.
13. To tell whether a vector drawable is drawn in one color, the SDK MUST draw a copy of that one drawable into a bitmap of its own, as large as the drawable is drawn on the screen, with the drawable's state, level, transparency, layout direction, color filter and tint. Every pixel that is not fully transparent MUST then have the same color, without its transparency, apart from the rounding of a pixel that Android keeps with its transparency multiplied in. Otherwise the bitmap is thrown away, and the picture is an image with no `src` and no `vector`.
14. The PNG MUST have the size the picture is drawn at, and MUST NOT have more pixels on a side than `inlineIconSize` times the screen's pixels per point: a picture that has more is drawn smaller. A picture is never drawn larger. Every pixel of the PNG is the one color, with the pixel's own transparency.
15. The SDK MUST NOT change the app's drawable. It draws a copy that the drawable's constant state makes, and never sets the bounds, the tint, the state or anything else of the drawable itself. A drawable that gives no constant state, or whose copy is not of one of the classes of rule 11, is not recorded with its pixels.
16. A vector drawable is a candidate wherever a view shows a drawable ([feature spec 007](/feature-specs/007-android-views), rules 13, 14, 18, 19, 25 and 27): what an `ImageView` shows, a compound drawable of a text, the drawable of an `ImageSpan`, a view's background and foreground, and a part of a control. In a drawable that is read part by part, such as a layer list, a state list or an inset, each vector drawable is a candidate on its own, in its own bounds. As a background or a foreground, such a picture is an image in its bounds, where any other picture is left out. A control whose parts are all recorded, these pictures among them, holds them.
17. The SDK SHOULD draw each drawable once for each look it has, and use its PNG again while the drawable, its size as drawn, its state, its level, its transparency, its color filter and the tint its view gives it stay the same. Drawables that show the same, such as one icon in many rows, SHOULD share one PNG, which is made once. A full snapshot that `takeFullSnapshot` asks for draws each drawable again.
18. An animated vector drawable that runs is drawn once, when it is first read running, and not on every frame. A copy of it then shows what it showed when it started. At rest it is drawn at every reading, because it may have run since the last one without anything that says so, and a new PNG is made only when what it shows has changed. When it stops, the PNG of where it ended is sent by rule 8.
19. Compose is not changed by these rules: its vector drawings are recorded by their paths ([feature spec 001](/feature-specs/001-vector-drawings)).
20. The Android SDK MUST NOT draw a view, the screen or any drawable but the copy of rule 13 into a bitmap, MUST NOT read any other pixels, and MUST NOT use `PixelCopy`.

## Format and API

- [`image`](/format/wireframes#image): `src` may be a PNG `data:` URL.
- [iOS](/platforms/ios#images): the option `inlineIconSize`, and which pictures SwiftUI draws in one color.
- [Android](/platforms/android#android-views): the same option, `RecordOptions.inlineIconSize`, an `Int` of points with the default `36`, and which drawables of a view are read this way.
- [rrweb mapping](/format/rrweb-mapping): the converter draws a PNG `data:` URL as an `<img>`, like an image with an address.

## Errors and edge cases

- A one-color picture that is drawn larger than the limit is an image with no `src` and no `vector`, as before.
- A one-color picture inside a masked view is an image with no `src` and no `vector`. Inside a blocked view nothing of it is recorded.
- A symbol that the toolkit draws in several colors or in layers is not one color. It is recorded as its paths where the toolkit gives them, and as a placeholder labelled `drawing` where it does not.
- A picture that cannot be made into a PNG is an image with no `src`. Nothing is reported.
- An opacity, a rotation or a shadow around the picture is recorded as style, as around any other content. The PNG holds none of them.
- A small picture that is stretched over a box larger than the limit is not recorded with its pixels. The size of the box decides.
- A reader that does not know this feature draws no `<img>` for a `src` that is not an `http` or `https` address, and shows an empty box.
- On Android, a vector drawable whose paths are in several colors, or filled with a gradient, is not one color. It is an image with no `src`, as before.
- On Android, an `ImageView` with the image URL marker has the marker's URL as its `src`. Its drawable is not drawn.
- On Android, a tint that the app sets on the drawable itself, and not through its view, is not seen until another part of the drawable's look changes, or a full snapshot is asked for: Android does not say what a drawable's tint is.
- On Android, the drawable of an `ImageSpan` is read once for each span ([feature spec 007](/feature-specs/007-android-views), edge cases). A span first read in a masked view is read again once it is not masked.
- On Android, a check box or a radio button whose mark is a small vector drawable holds it, also while its mark moves from one state to the other: it shows the frame the move started from until the move ends.

## Out of scope

- A picture in more than one color, whatever its size: a photo, a logo, a PNG icon in full color.
- Compose, whose icons are recorded by their paths, and the Flutter SDK, which records no pixels. The React Native SDK records through the Android and iOS SDKs, and so follows these rules where they record.
- On Android, any picture that is not a vector drawable, also a small icon in one color that is a PNG or a WebP file.
- Sending each picture once in a recording. A picture is sent with every wireframe that shows it.
- Following the outline of a picture and recording it as paths.
- A choice of file type or quality. The picture is always a PNG.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given an SF Symbol at its usual size of 17 points, the SDK emits an image whose `src` is a PNG `data:` URL that shows the symbol in its tint.
- [ ] Given a one-color picture drawn at 40 by 40 points and the default options, the SDK emits an image with no `src` and no `vector`.
- [ ] Given `inlineIconSize` set to 48 and the same picture, the SDK emits an image with a PNG `data:` URL.
- [ ] Given `inlineIconSize` set to 0, no image has a `data:` URL.
- [ ] Given a photo drawn at 20 by 20 points, the SDK emits an image with no `src`, unless it carries the image URL marker.
- [ ] Given a small one-color picture inside a masked view, the SDK emits an image with no `src`.
- [ ] Given a small one-color picture inside a blocked view, the SDK emits only the placeholder of the blocked view.
- [ ] Given a symbol that the toolkit draws as a path, the SDK emits an image with `vector` and no `src`.
- [ ] Given an image whose `src` is a PNG `data:` URL, the converter emits an `<img>` with that `src`.
- [ ] On Android, given an `ImageView` that shows a vector drawable in one color at 24 by 24 points, with and without a tint, the SDK emits an image whose `src` is a PNG `data:` URL that shows the drawable in its color.
- [ ] On Android, given a vector drawable in two colors, the SDK emits an image with no `src` and no `vector`.
- [ ] On Android, given a one-color vector drawable drawn at 40 by 40 points, the SDK emits an image with no `src`; with `inlineIconSize` set to 48 it has a PNG `data:` URL, and with `inlineIconSize` set to 0 no image has a `data:` URL.
- [ ] On Android, given a small bitmap in one color with a tint, the SDK emits an image with no `src`.
- [ ] On Android, given a small one-color vector drawable inside a masked view, the SDK emits an image with no `src`; inside a blocked view, only the placeholder of the blocked view.
- [ ] On Android, given a text with a small one-color vector drawable beside it, and a `CheckBox` whose check mark is one, the SDK emits an image with a PNG `data:` URL beside the text, and a `checkbox` that holds its mark.
- [ ] On Android, given thirty rows that show the same icon, the SDK makes one PNG, and after reading the drawable has the bounds, state, tint and color filter it had.
