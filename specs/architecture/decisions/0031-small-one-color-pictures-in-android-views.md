---
title: "0031: In Android Views, a small one-color vector drawable is recorded with its pixels"
description: The Android SDK records a vector drawable in an Android View that is drawn in one color, and that is no larger than 36 by 36 points, as a PNG in a data URL, because Android gives an app no path of a vector drawable; every other picture stays without pixels.
status: draft
date: 2026-12-19
---

# 0031: In Android Views, a small one-color vector drawable is recorded with its pixels

This record takes the rule of [decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios), with the limit of [decision 0024](/architecture/decisions/0024-one-color-pictures-up-to-36-points), for Android Views, as rule 6 of 0023 allows: "Whether one of them takes this rule is decided when it needs it." It narrows rules 1 and 5 of [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths) for Android Views. The rest of 0016 and 0023 stands.

## Context

Decision 0016 records an icon as its paths. That works in Compose, which keeps the paths of every vector drawing it draws, and the Android SDK reads them.

An Android View draws an icon from a `VectorDrawable`, and Android gives an app no path of one: its groups and paths are hidden from apps on every version the SDK runs on. Under decision 0016 every icon in an Android View is an empty image box: the icons of a toolbar, a tab bar, a list's rows, a text's compound drawables, and the check marks of most check boxes and radio buttons, whose controls then hold nothing and are drawn by the replay itself ([feature spec 007](/feature-specs/007-android-views), rules 14 and 25).

The project owner chose on 2026-12-19 to record small one-color pictures in Android Views with their pixels, as the iOS SDK does.

## Decision

1. In Android Views, the Android SDK records a picture with its pixels when all of these hold:
   - it is a vector drawable: of the class `VectorDrawable` or `AnimatedVectorDrawable`, or AndroidX's `VectorDrawableCompat` or `AnimatedVectorDrawableCompat`, and not of a class of the app's that extends one, whose drawing code could draw anything;
   - it is drawn no larger than the limit on either side: the option `inlineIconSize`, 36 points unless the developer sets another, as on iOS;
   - it is neither blocked nor masked;
   - it is drawn in one color.
2. To see whether it is drawn in one color, the SDK draws a copy of that one drawable, with its tint, its color filter and its state, into a bitmap of its own, as large as it is drawn on the screen. When every pixel that is not fully transparent has the same color, the picture is recorded as a PNG in a `data:` URL, in the `src` of its image wireframe. Otherwise the bitmap is thrown away, and the picture is an empty image box as before.
3. The same option as on iOS sets the limit and turns this off. It is on by default.
4. Only a vector drawable is ever drawn. A bitmap, a nine-patch, an animated image, a picture drawable, an adaptive icon and every other picture stay as decision 0016 has them, whatever their size and tint. This is narrower than on iOS on purpose: a vector drawable is made of paths and cannot be a photo.
5. The Android SDK still MUST NOT capture a screenshot, a video, or a bitmap of the screen or of a view, and MUST NOT read the pixels of anything but the copy of a vector drawable it drew itself. Compose is not affected: its vector drawings are recorded by their paths.

## Consequences

- A replay shows the icons of an Android View app in their colors, and a check box or a radio button whose mark is a small vector drawable holds it instead of being drawn by the replay.
- Reading a screen draws each icon once: about a third of a millisecond on the main thread for each new icon, measured on an emulator, and nothing for one already drawn with the same size, state and tint. The PNG of an icon that many rows show is made once.
- A recording grows with every icon in it, as on iOS: a PNG of an icon of 16 to 36 points is one to four kilobytes of `data:` URL, and is sent with every wireframe that shows it.
- A picture in one color is not always an icon. A vector drawable rarely shows the user's own data, but a developer who shows it that way blocks or masks it ([Privacy](/api/privacy)), or turns this off.
- A tint that an app sets on a drawable itself, and not through its view, is not seen until the drawable's size or state changes, or a full snapshot is asked for: Android does not say what a drawable's tint is.
- [Feature 005](/features/005-small-one-color-pictures), [feature spec 007](/feature-specs/007-android-views) and the [Android page](/platforms/android#android-views) have the rules.
