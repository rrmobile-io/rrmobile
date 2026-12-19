---
title: Small one-color pictures
description: On iOS, a picture that the toolkit draws in one color and no larger than 36 by 36 points, such as most icons, is recorded as a PNG in a data URL and drawn in the replay.
status: accepted
platforms: [ios]
---

# Small one-color pictures

On iOS, SwiftUI draws most icons, such as SF Symbols at their usual size and weight, from a picture in one color, and keeps no path for them. rrmobile records such a picture with its pixels when it is small, so the replay shows your icons. Every other picture stays without pixels. This is the one place where rrmobile records pixels, and only on iOS.

## How it works

1. **The SDK picks the picture.** It records a picture with its pixels only when all of these hold:
   - the toolkit draws it in one color: it fills the picture's transparency with a tint;
   - as drawn, it is no larger than `inlineIconSize` points on either side, 36 by default;
   - it is not inside a blocked or masked view, and it does not carry the toolkit's own mark for sensitive data.
2. **It makes a PNG** of the picture in its tint, with its transparency, from the picture the toolkit holds. Nothing is captured from the screen or from a view. The PNG has at most `inlineIconSize` times the screen's pixels per point on a side, and is never scaled up.
3. **It sends the PNG as a `data:` URL** in the image's `src`. A PNG is made once and used again while the picture and its tint stay the same. When either changes, the new one is sent.
4. **The replay draws it as an image.**

A picture that the toolkit draws as paths is not a picture with pixels: it stays a [vector drawing](/features/001-vector-drawings).

## Set it up

It is on by default. `RecordOptions.inlineIconSize` sets the largest size, in points, of a picture that is recorded with its pixels. `0` records no picture with its pixels. The [iOS API](/guide/ios/api) lists it with the other options.

## What a replay shows

- Tab bar icons, toolbar icons and other small icons in one color, in their tint.
- A larger one-color picture, a photo, a logo or a PNG icon in full color, as an empty image box.
- A symbol that SwiftUI draws in layers or in several colors, as its paths where SwiftUI gives them, and as a placeholder labelled `drawing` where it does not.

## Privacy

- A picture inside a masked view, or marked as sensitive, has no pixels in the recording: the replay shows an empty image box. Inside a blocked view nothing of it is recorded.
- `transformImageUrlFn` is not called for these pictures: they have no address.

## Limits

- A `data:` URL longer than 10,000 characters is left out, and the image is an empty box.
- A small picture stretched over a box larger than the limit is not recorded with its pixels: the size of the box decides.
- An opacity, a rotation or a shadow around the picture is recorded as style, as around any other view. The PNG holds none of them.
- A picture that cannot be made into a PNG is an empty image box. Nothing is reported.
- A picture is sent with every snapshot that shows it.
- The picture is always a PNG. There is no choice of file type or quality.
- A player other than rrmobile's converter may draw only images with an `http` or `https` address, and show an empty box for these.
- The Android, Flutter and React Native SDKs record no pixels.
