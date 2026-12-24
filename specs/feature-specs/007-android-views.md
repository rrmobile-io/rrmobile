---
title: "007: Android Views"
description: The Android SDK records Android Views, the toolkit of XML layouts, as wireframes, in the same SDK and the same tree as Jetpack Compose, with markers and identifiers of their own.
status: draft
platforms: [android]
---

# 007: Android Views

The rules of [Android Views](/features/007-android-views), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 007, rule 3".

## Purpose

Most Android apps are built with Views: XML layouts, AppCompat and Material Components. Many others mix Views and Compose on one screen. Until now the Android SDK recorded Compose only, and a screen made of Views replayed empty. [Decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1) puts Views in v1, in the same SDK, and leaves three things to this spec: whether the recorder brings Compose into an app, how a view is marked, and what a view's identifier is. The React Native SDK will record through the same code.

## Behavior

### One tree

1. The SDK MUST record every window of the app from its root view: each view becomes wireframes by the rules below, and the views inside it become their children.
2. A Compose tree inside a view MUST be recorded in its place by the Compose rules ([Android](/platforms/android)), and an Android view inside Compose MUST be recorded in its place by these rules. A screen that mixes the two is one tree, and an `id` is unique across both.
3. A marker or selector on a view MUST hold for a Compose tree inside it, and one on a composable for an Android view inside it, as it holds for any view inside ([Privacy](/api/privacy#which-control-wins)).
4. Children are listed in the order the view draws them: the order of its children, changed by a drawing order of the view's own and by how far each child is raised. Android lets an app read a view's own drawing order from Android 10 on; on older versions the order of the children is used. A view that fails when asked for its drawing order, as AndroidX's `ViewPager` does while it has no page transformer, has none turned on, and the order of its children is used.
5. A view that is not visible (`INVISIBLE` or `GONE`), that is fully transparent or that takes no space MUST be left out together with everything inside it.
6. The views that show nothing are left out as in Compose ([Views that show nothing](/platforms/android#views-that-show-nothing)): a view with no identifier and no children that paints nothing is left out, and a view with no identifier, no style and exactly one child gives way to that child. The root of each window, a view with an identifier and every view inside a control are always recorded.

### The boxes of a view

7. A view's box is its bounds. When a view shows one thing only, and has no style of its own but its opacity, that thing is the view's wireframe, with the view's `id` and identifier: a text for a view that shows only letters, an image for a view that shows only a picture or one drawing that fills it, a `view` with a style for a view that shows only a plain background. Otherwise the view is a `view`, with the view's `id` and identifier, that holds what it shows, from back to front: its background, what it draws in code, its content and children, and its foreground. A marker, a selector or a keyword that fits the view holds for every part of it.
8. A view that is moved by `translationX` or `translationY` is recorded where it is drawn. Its turn and scale are a [`transform`](/format/wireframes#rotation-and-scale) around its pivot, its `alpha` is `opacity`, and the height it is raised to, `elevation` plus `translationZ`, is `elevation` when the view has an outline that casts a shadow. From Android 9 on, a view whose ambient and spot shadow colors are both transparent, as Material's search bar has them, casts none.
9. A view that cuts off what is inside it has `clip`: one that clips to its outline (`clipToOutline`), with the outline's corner radius as `borderRadius`, and one whose children reach outside its box while its parent clips them (`clipChildren`, the default). A view that clips its children to its padding (`clipToPadding`, the default) while they reach into the padding holds them in a `view` of the padding box that has `clip`. A scrolling view or a list with padding that clips to it always has that box, and the box is the scrolling wireframe (rule 31): a scroll event names the box. A view with clip bounds (`setClipBounds`) holds everything it shows, its background included, in a `view` of those bounds that has `clip`. Material's `ShapeableImageView` holds what it shows in a `view` of its padding box, and the carousel's `MaskableFrameLayout` its children in a `view` of its mask, each with `clip` and the radius of each corner of the view's shape as `borderRadius`; a corner that is cut rather than rounded is recorded rounded. The outline a `ShapeableImageView` draws along its shape is a `view` over it with `borderWidth`, `borderColor` and the outer radius, centered on the shape's edge.

### Backgrounds and drawables

10. What a drawable draws MUST be read without pixels, by running the drawable's drawing code into a canvas of the SDK's own that writes each call down and draws nothing ([feature spec 003](/feature-specs/003-drawings-made-in-code), rule 10). This holds for a view's background and foreground, and for every other drawable these rules name. The one exception is a small vector drawable in one color, which is recorded with its pixels ([feature spec 005](/feature-specs/005-small-one-color-pictures), rules 11 to 20).
11. A drawable that draws one rectangle, rounded rectangle or oval that fills its bounds, with at most one outline along the same edge, is recorded as style: `backgroundColor`, `borderRadius`, `borderWidth` and `borderColor`. A `GradientDrawable` filled with a linear or radial gradient is recorded with `backgroundGradient`. A box of any other drawable whose paint has a shader is recorded with the shader's gradient (rule 43): a linear or radial one as `backgroundGradient`, and an outline in the gradient's first color.
12. Any other drawable that draws shapes is recorded as a [drawing made in code](/feature-specs/003-drawings-made-in-code): an image with `vector`, in the bounds of the drawable. A drawing whose paths reach outside those bounds, such as the `outline` of a React Native view, is in a box grown to hold them and their outlines, with its paths moved by as much. An outline that only reaches past the bounds by half its width does not grow the box, and shapes that are clipped, turned or scaled do not count.
13. A drawable made of other drawables (a layer list, an inset, a state list, a ripple and the like) is read part by part, each in its own bounds: the state that is showing of a state list, and the layers of a ripple without its mask.

    Android draws a vector drawable without a call to the canvas, so a vector drawable that another drawable or a view's drawing code draws is not in what the SDK's canvas writes down. A Material `ChipDrawable` is the one such drawable the SDK reads: the icon, the check mark of a checked chip and the close icon it draws are read by these rules, each where the chip draws it, over the chip's shape. A small one in one color is an image with its PNG.

14. A drawable that is a picture (a bitmap, a nine-patch, a vector drawable, an animated vector drawable) MUST NOT be drawn into the SDK's canvas. Android gives an app no path of a vector drawable. A vector drawable that is drawn in one color and no larger than `inlineIconSize` points is an image with its PNG as `src`, wherever it is ([feature spec 005](/feature-specs/005-small-one-color-pictures), rules 11 to 20); any other picture MUST NOT be read for its pixels. As a view's background or foreground such another picture is left out. Where it is what the view shows (an `ImageView`, rule 27), a compound drawable (rule 19) or the drawable of an `ImageSpan` (rule 18) it is an image with no `src` and no `vector`. In a control it is a part that cannot be recorded (rule 25).

### Text

15. A `TextView` is a text with the box its letters were laid out in, inside the view's padding. `text` is the text as shown: after the view's transformation, such as all caps, and cut as the device cut it ([Wireframes](/format/wireframes#text), rule 2), with the ellipsis among the letters. A text on one line is laid out in a box as wide as Android can make one: its box is the room inside the padding, and it has `clip` only when its letters reach outside that room. A text of more lines than the room shows has `clip` too.
16. `lineBreaks` are where the device began each line. The text's style is the color, size, weight, slant, family, alignment, line height, letter spacing, underline, strike-through, shadow and small capitals the view draws it with. Small capitals are `fontVariant`: `small-caps` when the paint's font feature settings turn on `smcp`, and `all-small-caps` when they turn on `c2sc` too. The family is one of `sans-serif`, `serif`, `monospace` and `cursive` where the view's typeface is the system's font of that family, and is left out for any other font. A view whose paint has a shader fills its letters with the shader's gradient (rule 43): a linear or radial one is `colorGradient` in place of `color`, spread over the box of the letters as the shader places it, and faded by the transparency of the text's color.
17. Spans are recorded from the text's character styles. The text is cut where the styles change, and each piece that differs from the whole text is one span with what differs: color, background color, size, weight, slant, family, underline, strike-through, letter spacing, small capitals and, from Android 10, a shadow of its own (`textShadow`). A piece under a `ClickableSpan` has `link`. A piece whose style gives the paint a shader of its own has the `color` of the shader's first color (rule 43).

    A text with a paragraph style that places, aligns or spaces its lines is recorded paragraph by paragraph: a `LeadingMarginSpan` of any class (such as `BulletSpan`, `QuoteSpan` and `LeadingMarginSpan.Standard`), an `AlignmentSpan` or a `LineHeightSpan`. So is a text whose paragraphs sit on different sides with no span at all, such as paragraphs in scripts that run in opposite directions in a view whose alignment follows each paragraph's direction. The text is then a `view` in the box of its letters that holds a text for each paragraph, in the box the layout gave its lines: from the end of its leading margin to the other edge, from the top of its first line to the bottom of its last, with the paragraph's alignment and line height. A paragraph whose first lines start at another place than the rest (`LeadingMarginSpan.Standard` with two margins, or a `LeadingMarginSpan2`) is two texts, its first lines and the rest, because the format has no indent of a first line. The character styles, inline boxes and line breaks of a paragraph stay with it, counted from its start. Each paragraph keeps its `id` for as long as the view lives, counted from the top, so a paragraph that changes is a text change.

    The dot of a `BulletSpan` is a `view` with the dot's color and a corner radius of half its size, and the stripe of a `QuoteSpan` a `view` with the stripe's color, each where Android draws it, before the text it stands beside. The span gives their size and color from Android 9 on. Before Android 9 they are recorded at Android's own sizes, a dot in the color of the text and a stripe in the span's color. A bullet made with no color is in the color of the text. Any other margin span, such as an app's own or an `IconMarginSpan`, takes its room, and what it draws is not recorded.

    Where the text view shows nothing else, this `view` is the text view's wireframe, with its `id` and identifier (rule 7); otherwise it is a part of it. Each paragraph is masked as the whole text would be: a marker or a selector masks every paragraph, and so does a pattern that matches anywhere in the text. `maskTextFn` is called once for each paragraph. A text of one paragraph that fills the box and has nothing drawn beside it stays one text, with that paragraph's style, and a text with no paragraph style is one text as before.

18. A span that draws in place of letters (`ReplacementSpan`, such as `ImageSpan`) is an [inline box](/format/wireframes#inline-content) of the size the span takes, and its letters are one U+FFFC character. An `ImageSpan` holds its drawable, read by rules 11 to 14. Any other span holds what its drawing code draws in its box, as a drawing made in code (rule 29): an image with `vector`, without the letters it draws.
19. A text's compound drawables (`drawableStart` and the others) are recorded where the view draws them, each by rules 11 to 14: a small vector drawable in one color is an image with its PNG.
20. A hint that shows because the text is empty is a text with the hint's color, in the box the view's text would have, on the side the direction of its own letters gives it: from Android 10, the view's text direction is applied to the hint, as Android lays it out, so a Latin hint in a right-to-left view starts at the left. Android does not say where it broke the hint's lines, so `lineBreaks` is left out for a hint of several lines.

### Inputs

21. A `TextView` that is a text editor (`EditText` and its subclasses) is an `input`, in the box its letters are typed in: inside the view's padding and compound drawables. `value` is what was typed, not the dots a password field shows, and is masked before it leaves the recorder ([Privacy](/api/privacy)). An editor with a background or compound drawables is a `view` that holds them and the input (rule 7); the input holds its hint. The input has the `textAlign` of the side its first line sits on, as a text has (rule 16), so the value of a centered editor, such as the one inside a `NumberPicker`, is centered.
22. The input kind is the first row that fits:

    | Input kind | An editor with                                                                |
    | ---------- | ----------------------------------------------------------------------------- |
    | `select`   | No way to type: an input type of none, as in Material's exposed dropdown menu |
    | `email`    | An email input type                                                           |
    | `number`   | A number input type                                                           |
    | `tel`      | A phone input type                                                            |
    | `url`      | A URI input type                                                              |
    | `search`   | The search action as its keyboard action, or a place inside a `SearchView`    |
    | `textarea` | None of the above, and more than one line                                     |
    | `text`     | None of the above, and a single line                                          |

    An editor written in XML with no input type takes several lines on Android, so it is a `textarea`.

    An editor with a password input type (text, web, visible or number password) or a password transformation is a [password input](/api/privacy#password-inputs), whatever the table says, also while the user makes it visible. An editor that was a password input once stays one for as long as the view lives.

23. A `Spinner` is an `input` of kind `select` whose `value` is the text of the item it shows, in that text's style and on the side its layout puts it, as rule 20 says for a hint. The views of that item are not recorded.

### Controls

24. A control is found by its class:

    | Wireframe  | A view that is                                                                                                     |
    | ---------- | ------------------------------------------------------------------------------------------------------------------ |
    | `switch`   | A `Switch`, a `SwitchCompat` or a subclass, such as `MaterialSwitch`                                               |
    | `radio`    | A `RadioButton` or a subclass                                                                                      |
    | `checkbox` | Any other `CompoundButton`, such as `CheckBox` and `ToggleButton`. A Material `Chip` only when it is checkable     |
    | `slider`   | A `SeekBar` or another `AbsSeekBar` whose value the user can set, or Material's `Slider`                           |
    | `progress` | Any other `ProgressBar`, and a `RatingBar` that only shows a rating. `shape` is `circular` when it is about square |

    A `CheckedTextView` is not a control: it is recorded as the text it is, with its check mark. The mark, the drawable `getCheckMarkDrawable()` gives, is a part over the text, where the view last drew it: at the end of the view inside its padding by default, at the left in a right-to-left layout, and placed up and down by the view's gravity. It is read by rules 11 to 14 like a compound drawable (rule 19). The platform's marks are state lists of small vector drawables in one color: the mark that shows is an image with its PNG ([feature spec 005](/feature-specs/005-small-one-color-pictures)), so a row that is checked or unchecked is a UI change with the new mark. While the mark moves from one state to the other it shows the frame the move started from, and where it ended once it has stopped. A mark that is a picture of another kind, such as the bitmap of `simple_list_item_checked`, is an image with no `src`.

25. A control holds what it shows ([feature spec 002](/feature-specs/002-controls-as-they-look)): its button, track and thumb drawables and what it draws in code, by rules 10 to 14. A control with a label, such as a `CheckBox` with a text, stays a `view` that holds the control, in the box of its button drawable, and the text. A small vector drawable in one color, such as the check mark of most check boxes, is a part that is recorded, as an image with its PNG ([feature spec 005](/feature-specs/005-small-one-color-pictures)). When any part of what a control shows cannot be recorded, such as a thumb that is a vector drawable in two colors or larger than `inlineIconSize`, or a picture of another kind, the control holds nothing, and the replay draws a control of its own. So does a switch that shows a text on its thumb, a bar with tick marks, and a platform bar in a right-to-left layout, which Android may mirror without saying. A control whose whole view is the control, such as a `ToggleButton` or a checkable `Chip`, keeps the parts that were read.
26. A progress indicator keeps a still frame, as in Compose ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)). Any view that is not enabled has `disabled`, a control or not.

### Images

27. An `ImageView` is an image. Its box is where the picture is drawn: the place its scale type puts the drawable, inside the view's padding, with `fit: "fill"`. When the picture is larger than the view shows, the box is the part the view shows and `fit` is `cover`.
28. `src` is the URL the [image URL marker](#markers-and-identifiers) gives. With no marker, a drawable that draws shapes is recorded by rules 11 and 12, a small vector drawable in one color has its PNG as `src` ([feature spec 005](/feature-specs/005-small-one-color-pictures)), and any other picture is an image with no `src` and no `vector`.

### Drawing in code

29. A view's own drawing code (`onDraw`) MUST be run into the SDK's canvas and recorded as a [drawing made in code](/feature-specs/003-drawings-made-in-code), behind the view's children, for every view whose class has drawing code of its own and is not a class of Android itself, except a `TextView` and an `ImageView`, whose content rules 15 to 28 read. The drawing code of Android's own classes is not run, so the dividers of a `LinearLayout` are left out. Android's code is not run either for a view Android would not draw (`willNotDraw` with no background or foreground). A `ProgressBar` or `SeekBar` is read from its drawables; only Material's indicators and `Slider` are read from their drawing code. That covers Material's `Slider` and progress indicators, the dividers a `RecyclerView` draws for its items, and an app's custom views.
30. Text drawn in code is left out ([feature spec 003](/feature-specs/003-drawings-made-in-code), rule 6), with two exceptions that Material draws itself: the label of a `TextInputLayout` and the title of a `CollapsingToolbarLayout` are recorded as texts, where and as large as the library draws them. The title is masked like any other text. The label is masked like a hint: by the mask scope and markers around it, not by the keywords of the field's identifier. The line under a filled `TextInputLayout` and the scrim of a `CollapsingToolbarLayout` are recorded as well. The gap an outlined field leaves in its border for the label is not recorded: the border runs behind the label.

### Scrolling

31. A view that moves its content by its scroll position (`ScrollView`, `HorizontalScrollView`, `NestedScrollView`, and any view whose `scrollX` or `scrollY` is not 0) is a [scrolling wireframe](/format/wireframes#scrolling) with that position. A `ScrollView`, a `HorizontalScrollView` and a `NestedScrollView` are one from the start, so their first scroll is a scroll event. Any other view becomes one at its first scroll, which is a UI change; the scrolls after it are scroll events. An editor's own scrolling is not recorded.

    A replay scrolls a wireframe as far as what it holds reaches. These three scroll on until the end of their child and their padding comes into view, and a `NestedScrollView` until the end of the child's margins too. When that end lies past the child, as it does when the view does not clip to its padding (`clipToPadding="false"`, as under a system bar's inset) or the child has a margin, the scrolling wireframe holds an empty `view` from the end of the child to the end of the content, so that the replay scrolls as far as the device.

32. A view that makes its items as they come into view (`RecyclerView`, `ListView`, `GridView`, `ViewPager2`) is an ordinary `view` with `clip`. Its items come, move and go as UI changes.

### Content with no structure

33. A `SurfaceView`, a `TextureView` or a `VideoView` is a placeholder labelled `video`. A player view of a library is recorded as the views it is made of, so its surface is such a placeholder and its buttons are views. A view of a class named `MapView` is one labelled `map`, CameraX's `PreviewView` one labelled `camera`, and a `WebView` whose pages are not recorded one labelled `web`. Nothing inside them is recorded. A recorded `WebView` is a [`web`](/format/wireframes#web) wireframe ([feature spec 004](/feature-specs/004-web-views)).
34. A view whose drawing has nothing recordable left, and that shows nothing else, is a placeholder labelled `drawing` ([feature spec 003](/feature-specs/003-drawings-made-in-code), rule 7).

### Markers and identifiers

35. Each of the four [privacy controls](/api/privacy) has a marker for a view, set in one of three ways that mean the same:
    - in Kotlin or Java: `view.rrBlock()`, `view.rrIgnore()`, `view.rrMask()`, `view.rrUnmask()`. Each takes `false` to take off again what code or a keyed tag set; a word in `android:tag` stays a marker;
    - in XML, as a word of the view's tag: `android:tag="rr-block"`, `rr-ignore`, `rr-mask` or `rr-unmask`. A tag may hold several words, separated by spaces;
    - in XML, as a keyed tag inside the view: `<tag android:id="@id/rr_block" android:value="true" />`, and `rr_ignore`, `rr_mask`, `rr_unmask`. A value of `false` is no marker.

    Ignore, by marker or by `ignoreSelector`, holds for a view that takes input: an editor, a `Spinner`, a view that can be checked (`Checkable`, which a `CompoundButton`, a `Chip`, a `CheckedTextView` and Material's checkable button and card are), a bar the user can set, any of Material's sliders (`BaseSlider`, so `RangeSlider` too), and a `NumberPicker`, `DatePicker`, `TimePicker` or `CalendarView`, each one input with everything inside it. Ignore on the editor of a Material `TextInputLayout` holds for the whole field: its label, counter, icons and messages change with what is typed. Once such a view is recorded, its wireframe and everything inside it stay as they were until the next full snapshot, apart from their place and size and the focus ([Privacy](/api/privacy#ignore), rule 5): a value shows in the drawables, the drawing code and the texts the recorder reads too.

36. `view.rrImageUrl(url)` is the image URL marker of an `ImageView`. A `null` takes it off.
37. A view's identifier is the name of its `android:id` in the app's resources, such as `account_number` for `@+id/account_number`. An ID that a library brings into the app's resources is such a name too, such as AppCompat's `search_src_text`. An ID of the platform itself, such as `android:id/content`, and an ID with no name are no identifier.
38. `view.rrIdentifier(name)`, or the keyed tag `@id/rr_identifier` in XML, gives a view an identifier that wins over its `android:id`.
39. A view that Android marks as sensitive (`View.setContentSensitivity` with `CONTENT_SENSITIVITY_SENSITIVE`, Android 15 and newer) is masked as if it carried `rrMask()`. `rrUnmask()` on the same view wins.

### The recorder and Compose

40. The recorder MUST NOT bring Compose into an app that has none. Everything that reads Compose is in an artifact of its own, `io.rrmobile.android:record-compose`, which an app with Compose screens adds ([Android](/platforms/android#the-recorder-and-the-toolkits)):
    1. The recorder's artifact, `io.rrmobile.android:record`, does not depend on Compose or on `record-compose`, and nothing in it reads Compose.
    2. `record-compose` depends on the recorder and on Compose UI 1.10.0, the lowest Compose the SDK reads.
    3. The recorder looks for the reader of `record-compose` once, when recording starts, by the name of its class.
    4. In an app with no reader, or with one of another version than the recorder's, a view that hosts a Compose tree is a `placeholder` labelled `compose`, with nothing of what it shows, and the meta event's `toolkit` does not count it as Compose. The recorder writes one warning to the log, which names the artifact to add or the two versions it found.
41. The recorder MUST NOT depend on AppCompat or Material Components either. It knows their classes by name and reads them only in an app that has them.
42. A shrunk app is recorded like an unshrunk one: the recorder's artifact carries the keep rules for what it reads of AppCompat and Material by name.

### Gradients of a shader

43. A paint's shader that is a `LinearGradient` or a `RadialGradient` is read for its colors, their places, its ends or its middle and radius, and its own matrix. Android has no getter for these, so the SDK reads the shader's private fields by name, as each Android version lays them out, and looks them up once for each class. A field that Android hides from apps is missing, and the shader is then not read, with nothing reported: what it fills is recorded as it would be with no shader. Android lets apps read these fields up to Android 9. From Android 10 on it keeps a shader's colors in a field it hides from every app, so no shader is read there. A radial gradient that starts from a circle of its own or from another point is not a gradient the format has, and only its first color is recorded. A `SweepGradient`, a `BitmapShader`, a `ComposeShader` and a shader of any other class are never read. Where a view's drawing code (rule 29) or a drawable fills or outlines a path with a gradient that is read, the path has the gradient's first color ([Wireframes](/format/wireframes#drawings), rule 4).

### Icon fonts

44. An icon font draws pictures in place of letters, and the replay does not have the app's fonts. A text whose every character is one of Unicode's private use characters (U+E000 to U+F8FF, U+F0000 to U+FFFFD and U+100000 to U+10FFFD), which have no meaning of their own, MUST be recorded as an [image](/format/wireframes#image) with a [drawing](/format/wireframes#drawings) of the letters' outlines, in place of the `text`.
    - The outlines are the ones Android gives for the text in its own paint (`Paint.getTextPath`), where the layout drew each line. Each run of letters in one style is one path, filled with the color of those letters.
    - The image has the text's box, grown to hold a letter that reaches outside it. A text that is cut off at its box (`clip`) keeps its box. Of the text's style only `opacity` is kept.
    - A masked text stays a `text` and is masked like any other ([Privacy](/api/privacy)): the drawing is made only where the text is not masked. `maskTextFn` is not called for a text that is recorded as a drawing.
    - A text with any other character, a text that was cut short, a text with spans that draw in place of letters, a letter with no outline, and outlines longer than a drawing may be ([Wireframes](/format/wireframes#drawings), rule 7) stay a `text`.
    - This covers a `TextView` and React Native's text views ([React Native views](/feature-specs/010-react-native-views)). A text in Compose is not covered.

## Format and API

- The [wireframe format](/format/wireframes) does not change. In the [meta event](/format/events#meta), `toolkit` is `compose`, `views` or `compose+views`, by what the screen that was read is built with.
- [Android](/platforms/android#android-views): the rules of Views, the markers and the identifier of a view, the tables of inputs and controls, and what Views do not give.
- [Privacy](/api/privacy): unchanged. Its markers, identifiers and the toolkit's own mark are defined for Views on the Android page.
- New public API of the Android recorder, in Kotlin and as static methods of `RRViews` in Java: `View.rrBlock()`, `View.rrIgnore()`, `View.rrMask()`, `View.rrUnmask()`, `View.rrImageUrl(url)` and `View.rrIdentifier(name)`, and the resource IDs `rr_block`, `rr_ignore`, `rr_mask`, `rr_unmask`, `rr_identifier` and `rr_image_url`.
- The record options do not change. [rrweb parity](/api/rrweb-parity) gains the identifier marker; the other markers are the ones it already lists.
- In an event stream, a `scrollX` or `scrollY` that a wireframe gains or loses is a UI change of that wireframe's attributes; only a position that changes is a scroll event.

## Errors and edge cases

- Drawing code that fails when the SDK runs it is skipped, and the view is recorded without that drawing. Recording goes on.
- A change of state that changes nothing on the screen, such as checking a box whose two states look the same, is recorded when the app next draws a frame.
- A custom view's drawing is recorded as paths, so a signature or a code drawn in `onDraw` is in the recording unless the app blocks the view.
- A view whose drawing code asks for another frame each time it runs is read once for each frame the app draws; the SDK never causes frames itself.
- A view that is recycled, such as an item of a `RecyclerView` that shows another row, keeps its `id`: it is the same view.
- A text or drawable that changes while nothing else does is found at the next reading, as in Compose ([How the UI is observed](/platforms/android#how-the-ui-is-observed)).
- A dialog, a popup window and a menu are windows of their own, recorded like any other. The dimming behind a dialog is drawn by the system and is not recorded.
- A shader's gradient is read only up to Android 9 (rule 43). From Android 10 on, a text whose letters a shader fills keeps the color of its text, a span the color it would have, and a shape filled with a gradient that is not a `GradientDrawable`'s is recorded with no fill. A gradient that repeats or mirrors itself past its ends is recorded as one that does not.
- A `RangeSlider` is recorded as its drawing, not as sliders: moving a thumb is a UI change. An ignored one keeps the drawing it was first recorded with (rule 35).
- A vector drawable that a view's drawing code draws is not recorded (rule 13): the track icons of Material's `Slider` and a thumb drawable the app gives it, so such a slider replays without them.
- A `MaterialSwitch` is larger than 36 points, the default `inlineIconSize`: its track is a vector drawable that is too large for a PNG, so the switch holds nothing and the replay draws a switch of its own (rule 25), without the icon on its thumb.
- What an app's own paragraph span draws beside a text is not recorded; the room it takes is. A tab stop (`TabStopSpan`) and a line background (`LineBackgroundSpan`) are not recorded either: tabs replay at the replay's own stops.
- Superscript and subscript letters (`SuperscriptSpan`, `SubscriptSpan`, `<sup>` and `<sub>` in HTML) are recorded at their size, on the line: a span has no place in the format for a shift of the baseline.
- A paragraph with a `LineHeightSpan` replays its letters in the middle of each line. Android may put them lower in the line, as `LineHeightSpan.Standard` does.
- A text that scrolls inside its view, such as a long line in a single-line editor, is recorded from its start.
- The drawable of an `ImageSpan` is read once for each span. A drawable that changes afterwards is not read again.
- A modifier on an `AndroidView` composable, such as a background or a clip, is a wireframe around the view, as around any composable.

## Out of scope

- The paths of a vector drawable. Android keeps them from apps. A small one in one color is recorded with its pixels ([decision 0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views), [feature spec 005](/feature-specs/005-small-one-color-pictures)); any other is an empty image box.
- A module that reads an image's URL from an image library's views. The marker works with any library.
- What is drawn in a view's overlay, such as a Material badge, and what a view draws over its children in code, such as the selected tab's line in a `TabLayout` or an edge glow.
- A picture background, such as the nine-patch line under an AppCompat `EditText`.
- The name of a font that is not one of the four families.
- Fragments as screen names. A screen's name is the activity's, or the one `setScreenName` gives.
- Touches on a popup window, as in Compose.

## Acceptance checks

- [ ] A `TextView` in an icon font that shows one private use character is an `image` with a `vector` of one path, filled with the text's color, and has no `text`.
- [ ] Two such letters in two colors are two paths, each in its own color.
- [ ] The same view inside a mask marker is a masked `text`, with no `vector`.
- [ ] A text with an icon letter and a word stays a `text`.

Each check maps to a conformance scenario.

- [ ] Given a `LinearLayout` with a `TextView` and a `Button`, the SDK emits a `view` holding a `text` with the label's text, color and size, and a `view` with the button's background color and corner radius that holds its text.
- [ ] Given a `TextView` whose text has two paragraphs with a `BulletSpan`, one with a `QuoteSpan` and one with `LeadingMarginSpan.Standard(28dp, 0)`, the SDK emits a `view` that holds a dot before each bullet's text, a stripe before the quote's text, and the indented paragraph as a text of its first line 28 points in and a text of the rest, each where the layout put it.
- [ ] Given a `TextView` with an `android:id` of `account_number`, the SDK emits a text with `identifier: "account_number"`, and the built-in keywords mask it.
- [ ] Given `view.rrIdentifier("total")`, the wireframe has `identifier: "total"` whatever its `android:id`.
- [ ] Given `android:tag="rr-block"` on a layout, the SDK emits a placeholder labelled `blocked` of its size and nothing inside it.
- [ ] Given a keyed tag `rr_mask` on a layout, every text and input value inside it is masked, and `view.rrUnmask()` on a view inside it records that view's text as it is.
- [ ] Given an `EditText` with a password input type, the SDK emits an `input` with `inputType: "password"` whose value is masked, also with `maskAllInputs` off.
- [ ] Given an `EditText` with an email input type, typing emits input events with the masked value, and `view.rrIgnore()` stops them.
- [ ] Given `rrIgnore()` on a `SeekBar`, a Material `Slider`, a `RangeSlider`, a `Switch`, a `MaterialSwitch`, a `CheckBox`, a `ToggleButton`, a checkable `Chip`, a `CheckedTextView`, a `Spinner`, a `NumberPicker` and the editor of a `TextInputLayout`, changing each of them emits nothing about it, not in its drawables, its drawing or its texts, while the same views with no marker emit the change.
- [ ] Given a `CheckBox` with a label, the SDK emits a `view` holding a `checkbox` and a `text`, and a tap emits an input event with `checked`.
- [ ] Given Material chips with an icon, a check mark and a close icon, each chip holds an image with the PNG of each icon where the chip draws it, mirrored in a right-to-left layout, and unchecking a filter chip takes its check mark away.
- [ ] Given a `NestedScrollView` with `clipToPadding="false"` and a bottom padding, the scrolling wireframe holds an empty `view` after its child as tall as the padding, and scrolled to its end it reports the scroll position the device has.
- [ ] Given a single-line `TextView` whose letters fit, such as a chip's label, its text has no `clip`; one whose letters run past its padding has `clip`.
- [ ] Given a `CheckedTextView` with `?android:attr/listChoiceIndicatorMultiple` as its check mark, the SDK emits a `view` holding the text and an image with the mark's PNG at the view's end, and checking it emits a UI change with the PNG of the checked mark.
- [ ] Given a `TextView` whose paint has a `LinearGradient` on Android 9 or older, the SDK emits a text with `colorGradient`: the shader's colors, places and ends. On Android 10 or newer it emits the text in its text color, and reports nothing.
- [ ] Given a `SeekBar`, the SDK emits a `slider` with its `value`, `min` and `max`. Given Material's `Slider`, the slider holds the drawing of its track and thumb.
- [ ] Given a `ProgressBar` that shows no amount, the SDK emits a `progress` with no `value`, and after its first second sends no change while it turns.
- [ ] Given an `ImageView` with a center-crop scale type and the image URL marker, the SDK emits an image with `src` and `fit: "cover"`.
- [ ] Given an `ImageView` that shows a vector drawable in two colors, or one larger than `inlineIconSize`, the SDK emits an image with no `src` and no `vector`. Given one in one color at 24 points, the image has a PNG `data:` URL as `src` ([feature spec 005](/feature-specs/005-small-one-color-pictures)).
- [ ] Given a view whose background is a shape with a solid color, a corner radius and a stroke, the SDK emits a `view` with `backgroundColor`, `borderRadius`, `borderWidth` and `borderColor`.
- [ ] Given a `ScrollView`, the SDK emits a scrolling wireframe, and scrolling emits scroll events and no UI change.
- [ ] Given a `RecyclerView`, the SDK emits a `view` with `clip` whose items are added, moved and removed as UI changes when it scrolls, and the dividers it draws for its items are a drawing.
- [ ] Given a custom view that draws a chart in `onDraw`, the SDK emits an image with the chart's `vector`.
- [ ] Given a `ComposeView` inside a layout, its composables are recorded in its place, inside the wireframe of the layout. Given an `AndroidView` with a `TextView` inside Compose, the text is recorded in its place.
- [ ] Given `rrMask()` on a layout that holds a `ComposeView`, the texts of its composables are masked.
- [ ] Given a `TextInputLayout` with a label, the SDK emits the label as a text, in the field when the field is empty and above it when it is not.
- [ ] Given an AndroidX `ViewPager` with no page transformer and a `PagerTitleStrip`, the SDK emits its pages and titles; on the next page the pager has `scrollX` and the strip stays in place.
- [ ] Given a `ShapeableImageView` with rounded corners and an outline, the SDK emits its picture in a `view` with `clip` and `borderRadius`, and the outline as a `view` with `borderWidth` over it. Given a carousel item, its children are in a `view` of its mask.
- [ ] Given a view with clip bounds, the SDK emits what it shows in a `view` of those bounds with `clip`.
- [ ] Given a raised view whose shadow colors are transparent, on Android 9 or newer, the SDK emits no `elevation`.
- [ ] Given a centered editor, the input has `textAlign: "center"`.
- [ ] Given a text whose paragraphs run in opposite directions and are aligned by them, the SDK emits one text for each paragraph, on its side.
- [ ] Given a `ReplacementSpan` of the app that draws a shape, its inline box holds an image with `vector`.
- [ ] Given an app that has no Compose, the recorder starts and records its Views.
- [ ] Given an app that has Compose and no `record-compose`, a Compose screen is one placeholder labelled `compose`, the views beside it are recorded, and `toolkit` is `views`.
- [ ] Given a release build shrunk by R8, the recording is the same as the unshrunk build's.
