---
title: Android Views
description: The Android SDK records screens built with Android Views (XML layouts, AppCompat and Material Components), alone or mixed with Jetpack Compose.
status: accepted
platforms: [android]
---

# Android Views

A replay shows the screens an Android app builds with Views: XML layouts, AppCompat and Material Components. A screen that mixes Views and Compose replays as one screen. The app adds nothing for it: the same recorder records both.

## How it works

1. **The recorder walks every window from its root view.** Each view becomes a wireframe with its place and size, and the views inside it become its children.
2. **A view is recorded by what it is.** A `TextView` is a text with its letters, lines and style. An `EditText` is an input. A `CheckBox`, a switch, a `SeekBar` and a `ProgressBar` are controls. An `ImageView` is an image. A `ScrollView` scrolls in the replay, and a `RecyclerView` shows the items it has made.
3. **Backgrounds are read from their drawing code.** The recorder runs a drawable's drawing code into a canvas of its own that draws nothing and writes each call down. A plain shape becomes a background color, a border and a corner radius. Anything else becomes a [drawing](/features/003-drawings-made-in-code).
4. **A view's own drawing code is recorded the same way:** a custom view's `onDraw`, Material's slider, the dividers of a `RecyclerView`.
5. **Compose inside Views, and Views inside Compose, are recorded in their place.** A `ComposeView` in a layout and an `AndroidView` in a composable are part of the same tree.

No pixels are read at any step, with one exception: a small icon that is a vector drawable in one color is recorded with its pixels, as a PNG ([Small one-color pictures](/features/005-small-one-color-pictures)).

## Set it up

Nothing: start the recorder as in any Android app ([Record on Android](/guide/android/record)). An app that has no Compose gets none from the recorder. An app that also has Compose screens adds the SDK's artifact for Compose, `record-compose`, beside the recorder: without it a Compose screen is a box labelled `compose` in the replay.

To mark a view for [privacy](/guide/android/record#privacy), use Kotlin, Java or XML:

```kotlin
accountMap.rrBlock()
cardNumber.rrMask()
city.rrUnmask()
searchField.rrIgnore()
```

```xml
<TextView
    android:id="@+id/card_number"
    android:tag="rr-mask" />

<FrameLayout android:id="@+id/account_map">
    <tag android:id="@id/rr_block" android:value="true" />
</FrameLayout>
```

A view's identifier, which selectors and keywords are matched against, is the name of its `android:id`: `card_number` above. `view.rrIdentifier("name")` gives it another one.

The recorder never reads the pixels of a picture loaded from the network, so it cannot know its address. Tell it:

```kotlin
photo.rrImageUrl(product.imageUrl)
```

## What a replay shows

- Layouts, texts with their spans and line breaks, buttons, cards, bars and lists, in the app's colors and shapes.
- Paragraphs with their indents, alignment and line height, and the dots of bullets and the bars of quotes. Paragraphs in scripts that run in opposite directions each sit on their own side.
- Inputs with their kind and their value, masked by default, on the side the editor puts it. A password input is masked whatever the options say, unless the input itself has the unmask marker.
- Checkboxes, radio buttons, switches, sliders and progress indicators as controls. Material's slider and progress indicators look as they did on the device, and so do controls whose marks are small icons in one color.
- Icons that are vector drawables in one color, up to 36 points, in their colors ([Small one-color pictures](/features/005-small-one-color-pictures)), the icons and check marks of Material's chips included.
- Scroll views that scroll as far as on the device, also when their content shows under a system bar's inset, and the pages and titles of AndroidX's first `ViewPager`.
- Material's shaped pictures and carousel items, cut to their rounded corners, and views cut to their clip bounds. A cut corner replays rounded.
- A shape that a text's own span draws in place of letters, such as a tag behind a word.
- An icon of an icon font, a text with only the font's own letters, as a drawing of its shape in its color: the replay does not have the font.
- Dialogs, bottom sheets, menus and popups, each a window of its own.
- Custom views and charts as their drawing, without text they draw in code.
- Shadows of raised views, except where the app made the shadow transparent, as Material's search bar does.
- The label of Material's text field and the title of a collapsing toolbar.

## Privacy

- The four controls work as everywhere: block, ignore, mask and unmask, by marker or by selector.
- Ignore works on every view that takes input: editors, spinners, check boxes, switches, chips, sliders, rating bars and pickers. An ignored input replays as it looked when it was first recorded, its thumb, marks and texts included, until the next full snapshot. Ignore on the editor of a Material text field holds for the whole field, label and counter included.
- A marker on a view holds for the composables inside it, and a marker on a composable for the Android views inside it.
- A view that Android marks as sensitive (`setContentSensitivity`, Android 15 and newer) is masked.
- A custom view's drawing is recorded as its shapes. Block a view that draws something private, such as a signature pad.

## Limits

- An icon that is a vector drawable in several colors, or larger than the option `inlineIconSize`, 36 points by default, is an empty box. Android does not let an app read a vector drawable's paths.
- A picture that is bundled in the app, such as a PNG, is an empty image box, as in Compose. A picture background, such as the line under an AppCompat `EditText`, is left out.
- A control with a part that cannot be recorded, such as a switch whose thumb is a picture in several colors, is drawn by the replay itself, in the right place and state. Material's `MaterialSwitch` is one: its track is larger than 36 points, so it replays as the replay's own switch, without the icon on its thumb.
- An icon that a view draws itself in code is left out, such as the track icons of Material's slider and a thumb picture an app gives it.
- Text that a view draws in code is left out.
- A gradient that an app's code puts on the letters of a text, or on a shape it draws, replays as one color on Android 10 and newer. Android does not let an app read such a gradient's colors there. A gradient of a shape drawable is recorded on every version.
- What an app's own paragraph span draws beside a text is left out; the room it takes is kept. Superscript and subscript letters replay at their size, on the line.
- What a view draws over its children in code, such as the line under the selected tab of a `TabLayout`, and what sits in a view's overlay, such as a badge, are not recorded.
- The dimming behind a dialog is not recorded.
- Touches on a popup, such as a menu or a tooltip, are not recorded. What the popup shows is.
- The dividers of a `LinearLayout` are left out.
- A font that is not one of the system's families replays in the default font.
