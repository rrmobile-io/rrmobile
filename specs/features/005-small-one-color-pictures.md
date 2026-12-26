---
title: Small one-color pictures
description: On iOS, and for a vector drawable in Android Views, a picture that is drawn in one color and no larger than 36 by 36 points, such as most icons, is recorded as a PNG in a data URL and drawn in the replay.
status: accepted
platforms: [ios, android]
---

# Small one-color pictures

On iOS, SwiftUI draws most icons, such as SF Symbols at their usual size and weight, from a picture in one color, and keeps no path for them. In Android Views, most icons are vector drawables, and Android does not let an app read their paths. rrmobile records such a picture with its pixels when it is small, so the replay shows your icons. Every other picture stays without pixels. This is the one place where rrmobile records pixels: on iOS, and for vector drawables in Android Views.

Compose keeps the paths of its icons, so on Android a Compose icon is recorded as a [vector drawing](/features/001-vector-drawings), not with its pixels.

## How it works

1. **The SDK picks the picture.** It records a picture with its pixels only when all of these hold:
   - the toolkit draws it in one color: it fills the picture's transparency with a tint;
   - as drawn, it is no larger than `inlineIconSize` points on either side, 36 by default;
   - it is not inside a blocked or masked view, and it does not carry the toolkit's own mark for sensitive data.
2. **It makes a PNG** of the picture in its tint, with its transparency, from the picture the toolkit holds. Nothing is captured from the screen or from a view. The PNG has at most `inlineIconSize` times the screen's pixels per point on a side, and is never scaled up.
3. **It sends the PNG as a `data:` URL** in the image's `src`. A PNG is made once and used again while the picture and its tint stay the same. When either changes, the new one is sent.
4. **The replay draws it as an image.**

A picture that the toolkit draws as paths is not a picture with pixels: it stays a [vector drawing](/features/001-vector-drawings).

### In Android Views

The same steps, with three differences:

- **Only a vector drawable is a candidate**: a `VectorDrawable`, an `AnimatedVectorDrawable`, and AndroidX's `VectorDrawableCompat` and `AnimatedVectorDrawableCompat`, but not a class of your own that extends one. A bitmap, a PNG or WebP icon, a nine-patch or any other picture is never read, whatever its size and tint. A vector drawable is made of paths, so it cannot be a photo.
- **The SDK finds out whether it is one color by drawing it.** It draws a copy of that one drawable, with its tint, color filter and state, into a small bitmap of its own, as large as the drawable is drawn on the screen. When every pixel it drew has the same color, that bitmap becomes the PNG. Otherwise it is thrown away. The app's own drawable is not touched, and nothing is captured from the screen or from a view.
- **It works everywhere a view shows a drawable:** an `ImageView`, the drawables beside a text, an `ImageSpan`, a background or a foreground, and the parts of a control. A check box or a radio button whose mark is a small vector drawable then holds its mark, instead of being drawn by the replay.

## Set it up

It is on by default. `RecordOptions.inlineIconSize` sets the largest size, in points, of a picture that is recorded with its pixels. `0` records no picture with its pixels. The [iOS API](/guide/ios/api) lists it with the other options. On Android the option has the same name and default, and holds for Android Views ([Android API](/guide/android/api)).

## What a replay shows

- Tab bar icons, toolbar icons and other small icons in one color, in their tint.
- A larger one-color picture, a photo, a logo or a PNG icon in full color, as an empty image box.
- A symbol that SwiftUI draws in layers or in several colors, as its paths where SwiftUI gives them, and as a placeholder labelled `drawing` where it does not.
- In Android Views: the icons of a toolbar, a tab bar or a list, the icons beside a text, and the marks of check boxes and radio buttons, in their colors. A vector drawable in several colors, or larger than the limit, is an empty image box.

## Privacy

- A picture inside a masked view, or marked as sensitive, has no pixels in the recording: the replay shows an empty image box. Inside a blocked view nothing of it is recorded. In Android Views, a view that Android marks as sensitive counts as masked.
- `transformImageUrlFn` is not called for these pictures: they have no address.

## Limits

- A `data:` URL longer than the option [`maxInlineIconLength`](/api/options#images), 10,000 characters by default, is left out, and the image is an empty box.
- A small picture stretched over a box larger than the limit is not recorded with its pixels: the size of the box decides.
- An opacity, a rotation or a shadow around the picture is recorded as style, as around any other view. The PNG holds none of them.
- A picture that cannot be made into a PNG is an empty image box. Nothing is reported.
- A picture is sent with every snapshot that shows it.
- The picture is always a PNG. There is no choice of file type or quality.
- A player other than rrmobile's converter may draw only images with an `http` or `https` address, and show an empty box for these.
- In Android Views, a tint that your code sets on a drawable itself, and not through its view, shows in the replay once the drawable's size or state changes, or at a full snapshot that `takeFullSnapshot` asks for.
- In Android Views, an animated vector drawable shows its first frame while it runs, and its last once it stops.
- Compose and the Flutter SDK record no pixels.
