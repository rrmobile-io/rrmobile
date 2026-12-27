---
title: "013: Compose Multiplatform screens"
description: On iOS, the desktop and the web the Kotlin Multiplatform SDK reads a Compose screen itself, with one reader in common Kotlin and no reflection, and records the wireframes the Android SDK records for the same screen; on the desktop it also makes the recording.
status: draft
platforms: [kmp]
---

# 013: Compose Multiplatform screens

The rules of [Compose Multiplatform screens](/features/013-compose-multiplatform-screens), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 013, rule 3".

Numbers 011 and 012 are the Flutter SDK's, on its own branch.

## Purpose

Compose Multiplatform draws its own screen on iOS, the desktop and the web, and nothing outside Compose can read it. The Android SDK reads Compose on Android, partly through private fields with the JVM's reflection, which iOS and the web do not have. So the Kotlin Multiplatform SDK has a reader of its own for those three targets ([decision 0038](/architecture/decisions/0038-the-kotlin-multiplatform-sdk)). These rules say what it reads and what it records, and what the SDK does on the desktop, where nothing else records. A prototype read the example app's catalog on the three targets with one reader, on Kotlin 2.5.0 and Compose Multiplatform 1.13.0. What the reader does with a Compose it was not built with is rule 7.

## Behavior

### The reader

1. On iOS, the desktop and the web the SDK MUST read a Compose screen with one reader, written in common Kotlin, in the artifact `record-compose`. On Android the reader does not run: the Android SDK reads ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)). What it read goes to the iOS SDK on iOS (feature spec 014), into rrweb's recording on the web ([feature spec 015](/feature-specs/015-compose-multiplatform-on-the-web)), and into events of this SDK's own on the desktop.
2. The reader MUST NOT use reflection, on the desktop either, and MUST NOT read a private field by its name. It reads through Compose's public declarations, those marked as made for tools or as needing an opt-in included, wherever they give what the format records: the nodes, their modifiers, what a modifier says about itself, a shape's outline and a text's layout.
3. Compose's public declarations do not give the order nodes are drawn in, what a node says for accessibility, a gradient's colors and points, a graphics layer set in a block, a node's drawing code, a vector picture's paths, the keyboard a text field asks for, or the size a text was laid out at. The reader reads these through declarations Compose marks `internal`, each in one place, so that a Compose release that changes one is found there. The SDK's build names Compose's modules as friend modules for it, the compiler option that lets a module's tests use the module's internal declarations. No source file turns the compiler's visibility check off. Each release names the Compose Multiplatform versions it was tested with. A class that Compose keeps private to its file cannot be reached, and the reader takes its values from what the modifier says about itself.
4. The reader MUST NOT need Compose's switch for its tools to be on, and MUST NOT turn it on: a background that says nothing about itself with the switch off is read from what its node draws.
5. The reader MUST NOT change what the app shows: it adds no node that draws, and changes no layout, no drawing and no semantics. The app puts one composable of the SDK's around its content. The reader finds the tree through it, and the trees of the dialogs and popups opened under it. That composable lays out and draws nothing of its own. A recording that starts while none is on screen starts all the same, holds no screen, and reports it to `errorHandler` once; the screen joins when the composable is there.
6. The reader reads after a frame was drawn, on the thread that runs Compose, at most once per `sampling.mutation` ([Kotlin Multiplatform](/platforms/kmp#how-the-ui-is-observed)).
7. A Compose release whose internal declarations the reader cannot use MUST NOT stop a recording and MUST NOT crash the app. The reader then records what Compose's public declarations give, the boxes and their styles with no text, reports it to `errorHandler` once, and emits one custom event with the tag `rrmobile-reader-limited`, whose payload names the Compose Multiplatform release the SDK was built with, so that a recording says of itself that it is incomplete. The owner chose this over a reading that fails as a whole, and kept it on 2026-12-25, after it was tried on iOS, the desktop and the web with a declaration taken away.
8. Masking, comparing readings and everything after them SHOULD run off the thread that runs Compose, where the target has a second thread.

### What becomes a wireframe

9. The reader walks the nodes Compose laid out and placed, in the order they are drawn, and records each by the rules the [Android page](/platforms/android) gives for Compose: [Inputs](/platforms/android#inputs), [Controls](/platforms/android#controls), [Images and placeholders](/platforms/android#images-and-placeholders), [Views that show nothing](/platforms/android#views-that-show-nothing), [Scrolling](/platforms/android#scrolling) and [Boxes of one view](/platforms/android#boxes-of-one-view). The differences are on the [Kotlin Multiplatform page](/platforms/kmp#what-is-recorded-of-a-node).
10. A text, an input, a control, a scrolling view and a disabled state are found by what Compose says about a node for accessibility. A control an app builds itself is recorded like Material's.
11. A background, a gradient, a border, a shape, a clip, an opacity, a rotation, a scale and an elevation are recorded as the [style](/format/wireframes#style) of the node's box.
12. What a node draws in code is recorded as a [drawing made in code](/features/003-drawings-made-in-code). The reader runs the drawing code into a canvas of its own, which writes down each call and draws nothing.
13. A picture drawn from paths is recorded with [`vector`](/format/wireframes#drawings). Any other picture is an `image` with no `vector`, and with a `src` only from the [image URL marker](/platforms/kmp#image-urls).
14. Where the reader cannot read a property the Android SDK reads, it MUST leave that property out. It MUST NOT guess a value. Each such property is listed in [What the reader does not give](/platforms/kmp#what-the-reader-does-not-give).
15. A node keeps its wireframe ID for as long as Compose keeps the node, across readings and full snapshots.
16. A wireframe's `identifier` is the node's test tag.

### The same as Android

17. For the same screen, the reader SHOULD record what the Android SDK records: the same wireframes in the same order, of the same types, with the same text and the same styles, and with boxes that differ by no more than what the two platforms lay out differently.
18. The measure is the catalog of the example app, `apps/kmp`: each row is recorded on Android by the Android SDK and on the other targets by the reader, and the recordings are compared.
19. A difference that stays is written on the [Kotlin Multiplatform page](/platforms/kmp#what-the-reader-does-not-give).

### Privacy

20. Everything is masked before it leaves the reader: by the markers, by a node Compose marks as sensitive, by the rule for [password inputs](/api/privacy#password-inputs), and by the selectors, keywords and patterns of the options ([Privacy](/api/privacy)).
21. A marker holds for the node it is on and everything inside it.
22. A blocked node is a placeholder labelled `blocked`, and the reader does not read inside it: it runs none of its drawing code and reads none of its text.

### Layers and windows

23. What Compose draws in a layer over the screen, inside the same window or canvas, is recorded where it is drawn, after the content under it: a dialog, a popup, a dropdown menu, a bottom sheet, a tooltip and, on the desktop, a context menu.
24. On the desktop the root wireframe is the content of the app's first window. A dialog that is a window of its own is recorded when the first window opened it or owns it: its content is placed in the root by where the dialog stands on the screen, after the root's content.
25. A second window that is no dialog of the first is not recorded in v1.
26. What the system draws is not recorded: a window's title bar, a menu bar, a tray icon and its menu, a file dialog, and the browser around the page.

### Pointers on the desktop

27. On the desktop the SDK sees every pointer event Compose receives, before any composable, and changes none. A press and a release of a finger, a pen or a mouse are recorded as [touch interactions](/format/events#touch-interaction), with `pointerType` 2, 1 and 0, and the positions of a finger or a pen between them as [touch moves](/format/events#touch-move). Every pointer reaches Compose on the desktop as a mouse, so `pointerType` is 0 there until Compose tells them apart.
28. A mouse that moves is recorded as rrweb records it, with a button down or not. Its positions are collected as a touch move's are, by `sampling.touchMove` and `sampling.touchMoveCallback`, and emitted as a mouse move (see [Format and API](#format-and-api)). `sampling.touchMove: false` records neither.
29. The wireframe under a pointer is the frontmost recorded wireframe at that point in the last reading. A press at a point where nothing is recorded is left out. A pointer that is down when the app goes to the background is recorded as a touch cancel.

### Content Compose does not draw

30. On the desktop a Swing component inside Compose, shown with `SwingPanel`, is a placeholder labelled `native` at its box.
31. On iOS a native view inside Compose is recorded by the iOS SDK (feature spec 014). On the web an HTML element over the canvas is recorded by rrweb (feature spec 015).

### The recording on the desktop

32. On the desktop the SDK makes the events itself, by the [events](/format/events) page, and the meta event has the fields of the [Kotlin Multiplatform page](/platforms/kmp#meta-event).
33. The first two events of a recording are the meta event and the full snapshot.
34. The lifecycle follows the first window ([Kotlin Multiplatform](/platforms/kmp#lifecycle-and-keyboard)). No keyboard event is emitted.
35. The uploader of the desktop is written in Kotlin and keeps the rules of the [uploader](/api/uploader), with what the [Kotlin Multiplatform page](/platforms/kmp#uploader) says of the desktop.
36. Compose draws a scrim behind a dialog itself, over everything under the dialog, and keeps it as a color of the dialog's layer, outside every tree of nodes. The reader reads that color, and no pixel: a dialog whose layer has a scrim gets a `view` of that color and of the size of the root, right before the dialog's own wireframes. While the scrim fades in or out, its color changes as any style does. The layer is found among what the dialog's composition remembers, once for each dialog. A popup has no scrim.
37. A record plugin whose name starts with `rrmobile/` is left out whole, its `observer` and its `eventProcessor`, and is reported to `errorHandler` ([Record plugins](/api/plugins)). On the desktop, on the web and for the Kotlin plugins on iOS this SDK does that itself; on Android the Android SDK does.

### Text, images, shapes, drawings and controls

38. The kind of an input is the first row that fits in the table of the [Android page](/platforms/android#inputs), read from the keyboard the text field asks for: `password`, `select`, `email`, `number`, `tel`, `url`, `search`, then `textarea` or `text`. A field that asks for a password keyboard is a password input and is masked as one, whatever else it says. Where the keyboard cannot be read, on a limited reader (rule 7) or in a Compose release without the classes that hold it, the kind is `search`, `textarea` or `text`, and the reading goes on.
39. A text is recorded as the screen showed it. A text that was cut short stops where the screen stopped it, with `…` where the screen drew an ellipsis: Compose draws the ellipsis at the end where it draws with Skia, also when the app asked for one at the start or in the middle, and it is recorded at the end. A text sized to fit its box has the font size it was laid out at. Its parts that look different are [`spans`](/format/wireframes#spans), a link among them says only `link: true` and never its address, and a shadow behind the letters is `textShadow`, whose blur is twice the blur radius Compose gives, which is a standard deviation there.
40. What Compose places among the letters of a text is its [inline content](/format/wireframes#inline-content): one U+FFFC character stands for the text Compose keeps in its place, and the composables placed there are the children of the inline box. A text wireframe holds no child wireframes.
41. `lineBreaks`, `spans` and `inline` are offsets into the text, so they are written only when the masked text is as long as the shown text; otherwise all three are left out, and the inline content with them. `maskTextPatterns` are matched against the whole text, also when the screen cut it short.
42. A node with the [image URL marker](/platforms/kmp#image-urls) is an `image` with that address as `src` and no `vector`. Only an address that starts with `http://` or `https://` and has a host counts; with any other, and with `null`, the node is read as if it had no marker. `transformImageUrlFn` is called for each such image and its result is recorded. When it returns nothing, throws, or returns what is no such address, the wireframe is a placeholder labelled `image` and no address is recorded ([Privacy](/api/privacy#image-urls)). The function is not called inside a blocked node.
43. A box whose corners differ has a `borderRadius` of four numbers: top left, top right, bottom right, bottom left. A border is read from what its modifier says: its width, its color, the first color of a gradient, and its shape. A shape that is a path counts as a rounded rectangle when the path is one that fills the box, and any other shape is recorded as a rectangle, as on Android.
44. What a node draws with `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache` is an `image` with a [`vector`](/format/wireframes#drawings), by the Android page's rules for [images and placeholders](/platforms/android#images-and-placeholders): what is drawn before the content is behind the node's children and what is drawn after is over them, and inside an input only a node with no children is recorded with its drawing. A bitmap, vertices and a text that drawing code draws are left out, and no pixel is read. A node that drew only such things, or whose path data is longer than the option [`maxDrawingLength`](/api/options#images), is a placeholder labelled `drawing`. At most 100 drawings of one node are recorded.
45. A control that draws itself holds what it draws as its children, so the replay shows the app's own mark and not a control of its own ([Android](/platforms/android#controls)). A `RangeSlider` is a view with its track and two `slider` wireframes, one for each thumb, as Compose says them for accessibility. An ignore marker on a control or on a `RangeSlider` holds for all of it, by the Android page's rules. It has no effect on a progress indicator, which is no input.
46. A progress indicator keeps a still frame: it is read when it appears, once more a second later, and whenever its value or its size changes. In between, the last reading of it is recorded again, so an animation alone makes no UI change.

### Screen names

The owner chose both helpers on 2026-12-23, beside `RRMobile.setScreenName`, and both are built. They hold on every target, Android included: each ends in `setScreenName`, which on Android and iOS is the native SDK's.

47. `RRScreenName(name)` is a composable of the artifact `record-compose`, in common code. A screen calls it in its own content. When it enters the composition, and each time `name` changes, the screen has that name, as with a call of `RRMobile.setScreenName(name)` ([Kotlin Multiplatform](/platforms/kmp#screen-names)). It works with any navigation library, and with none.
48. When an `RRScreenName` leaves the composition, nothing happens: the name stays as it is, as with the React Native SDK's `useScreenName`. A screen that enters the composition again when the one over it closes, as a destination of Navigation Compose does, names itself again. A screen that stayed composed under a dialog, a sheet or another screen does not: the app calls `RRMobile.setScreenName` when it returns to it, or changes the `name` it passes.
49. `RRMobile.setScreenName` still works. The name is whatever was set last, by the call or by a composable.
50. `RRScreenName` draws nothing, adds no node to the layout, and needs no `RRMobileRoot` around it. With no recording active, the name it sets is the name the next recording starts with, where the target keeps a name between recordings.
51. A second artifact, `io.rrmobile.kmp:record-navigation`, names screens from Navigation Compose, the multiplatform `org.jetbrains.androidx.navigation:navigation-compose`. `record`, `upload` and `record-compose` MUST NOT depend on a navigation library.
52. `RRScreenNames(navController, name)` is its composable, put beside the `NavHost`: while it is in the composition, each destination the controller goes to names the screen. `navController.recordScreenNames(name)` does the same outside a composition and returns a `StopHandle`, the handle `record` returns: calling it ends the naming, as the React Native SDK's `recordScreenNames` returns a function that stops it.
53. The default name is the destination's route as the app declared it, such as `product/{id}`, or the pattern Navigation makes for a route that is a class. It holds the names of a route's arguments and never their values. A destination with no route keeps the current name.
54. `name` is a function from the back stack entry to a name. Returning `null` keeps the current name, which is how an app leaves a dialog or a sheet that is a destination unnamed. A `name` that throws keeps the current name too, and the navigation goes on. An app that builds a name from an entry's arguments puts those values in the recording itself.
55. A destination inside a nested graph is named by its own route, not the graph's. The first name is set when the helper starts, from the controller's current destination, if it has one.
56. Navigation 3 has no controller: its back stack is a list the app owns. An app on Navigation 3, or on another navigation library, uses `RRScreenName` in each screen.

### Image addresses from Coil

The owner chose the module on 2026-12-23, beside the image URL marker, and it is built.

57. A third optional artifact, `io.rrmobile.kmp:record-coil`, reads the address of an image that Coil 3 shows, so that an app need not put `Modifier.rrImageUrl` on each. `record-compose` MUST NOT depend on an image library ([Privacy](/api/privacy#where-the-url-comes-from), rule 5): the module depends on `record-compose` and on Coil's `coil-compose-core`.
58. The module reads where this SDK's reader reads: on iOS, the desktop and the web. On Android the Android SDK reads Compose, so there the module does nothing and the marker gives the address, until the Android SDK has a Coil module of its own.
59. It reads the address of `AsyncImage`, of `SubcomposeAsyncImage`, and of a painter from `rememberAsyncImagePainter` that an `Image` or `Modifier.paint` shows. It reads it from what the image's modifier says about itself, the request or the painter with its request, and from the request's `data`, all through declarations Coil publishes. The modifiers are the ones Coil names `content` and Compose's own `paint`. It uses no reflection, reads no private field, and names Coil as no friend module.
60. Only `data` that is a string, or an address type of Coil's, and that starts with `http://` or `https://` and has a host is an address. With any other, such as a file, a resource, bytes or a model class of the app's, the image is read as without the module.
61. An address the module found is recorded as one the marker gave (rule 42): it is the image's `src`, `transformImageUrlFn` is called for it, and a result that is nothing makes the wireframe a placeholder labelled `image`. Inside a blocked node nothing is read and the function is not called.
62. When a node has both the marker and an address from the module, the marker wins ([Privacy](/api/privacy#where-the-url-comes-from), rule 3).
63. Nothing starts by itself (the Kotlin Multiplatform page's rule 5 of [Rules](/platforms/kmp#rules)): an app calls `RRMobileCoil.install()` once, from common code, before or after a recording starts. A second call does nothing. Without the call the module reads nothing.
64. `record-compose` gains one internal entry, `ImageAddressSources`, behind the SDK's own opt-in, through which a module gives the reader a way to find an address in what a modifier says about itself. A module names the modifiers it reads, and the reader asks it for no other, so a node costs nothing more where no module is installed. A module that throws gives no address. The entry is not part of the public API.
65. A Coil release whose modifiers say something else gives no address: the image is recorded as without the module, nothing is reported for each image, and the recording goes on. Each release of the module names the Coil versions it was tested with; the first are 3.6.0, which it is built with, and 3.7.0.

## Format and API

- The [wireframe format](/format/wireframes) is not changed. A placeholder MAY carry any short label; this spec uses `native`.
- The [meta event](/format/events#meta) gains the platform `kmp`, and this SDK's own field `os`.
- The custom event `rrmobile-reader-limited` is this SDK's own (rule 7). Its payload is `{ "builtWith": "1.13.0" }`: the Compose Multiplatform release the SDK was built with. Compose does not tell common Kotlin which release an app runs, so the payload cannot name that one.
- The events gain a **mouse move**, for a mouse that moves, with a button down or not. It is an incremental snapshot with `source` 1, rrweb's `MouseMove`, and the `positions` of a [touch move](/format/events#touch-move), without `pointerId`. Only an SDK on a platform with a mouse emits it. The converter passes it on as rrweb's mouse move, and turns a press and a release with `pointerType` 0 into rrweb's `MouseDown` and `MouseUp`, so that a replay shows a cursor and not a finger. The [events page](/format/events#mouse-move), the [rrweb mapping](/format/rrweb-mapping#taps) and the converter have all of this. The mouse move is part of format version 1, which can still change while the format pages are drafts ([Versioning](/format/versioning)).
- [Kotlin Multiplatform](/platforms/kmp): the API, and what differs from Android.
- `RRScreenName`, the artifact `record-navigation` with `RRScreenNames` and `recordScreenNames`, and the artifact `record-coil` with `RRMobileCoil.install()` are new. They add no event and no wireframe property: a name is a [screen change](/api/recorder#screens), and an address is an image's `src`.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): what differs from the other SDKs.

## Errors and edge cases

- A node that fails while it is read: the node is left out, the rest of the reading stands, and the error is reported once for that node.
- Drawing code that throws, or that cannot run in the reader's canvas: what it drew before that point is kept, and a node that drew nothing before it is a placeholder labelled `drawing` (rule 44).
- A Compose release whose text fields keep their keyboard, or whose texts keep the size they were laid out at, another way than this SDK knows: the kind of an input falls back (rule 38) and a fitted text has the size its style says. It is asked once, and the reading goes on.
- A link in a text: its address is never recorded (rule 39).
- Two screens that both call `RRScreenName` and are in the composition at once, as during a transition: the one that entered last gives the name (rule 47).
- `RRScreenName` in a screen that is composed and not shown, such as the next page of a pager: it names the screen all the same. An app calls it where the screen is shown, or passes the name only when it is.
- An address in an image's request that carries a token: it is recorded in full unless `transformImageUrlFn` changes it, as with the marker ([Privacy](/api/privacy#image-urls)).
- An image Coil shows from its cache with no network: its request still holds the address, and it is recorded.
- Five failed readings in a row stop the recording on the desktop. On iOS and the web the guest leaves, and the host's recording goes on.
- A Compose release the reader cannot fully read: rule 7. The recording goes on with boxes and no text, and says so.
- A Compose release that keeps a dialog's layer another way than this SDK knows: the dialog is recorded without its scrim (rule 36).
- A Compose screen that is not shown, such as a window that is minimized or a canvas that is scrolled out of the page, draws no frame and is not read.
- A lazy list holds only the items near the screen. Items come, move and go as UI changes.
- An animation draws a frame each time, and is read at most once per `sampling.mutation`. A progress indicator keeps a still frame ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).
- The web has one thread: a long reading delays the next frame. The first build measures it.
- Two Compose windows on the desktop: only the first is read, with its dialogs (rules 24 and 25).

## Out of scope

- Reading Compose on Android, which is the Android SDK's.
- A Compose screen drawn into a picture or a video, in any form ([principle 2](/principles)).
- Kotlin/JS, and Compose HTML, which builds a page of HTML elements and is recorded with rrweb.
- A Swing or an HTML user interface.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given a Compose screen with a text, a button and a text field on the desktop, the full snapshot holds a `text`, a `view` with the button's background and shape, and an `input`, in drawing order.
- [ ] Given the same screen on the web and on iOS, the same wireframes.
- [ ] Given the same screen on Android, recorded by the Android SDK, the wireframes have the same types, texts and styles.
- [ ] Given a text that changes, the SDK emits one UI change with that text's ID, and nothing for a frame that changed nothing.
- [ ] Given a text field with a password, no event holds what was typed.
- [ ] Given a Material 3 text field with a prefix or a suffix, no event holds what was typed in it, and its label, prefix, suffix and supporting text are recorded.
- [ ] Given a masked text field that draws each digit of its value in a box of its own, every box is masked while it is typed, deleted and fading out, and the label is recorded.
- [ ] Given a node with `rrBlock()`, the recording holds a placeholder labelled `blocked` and nothing inside it, and its drawing code was not run.
- [ ] Given a `Canvas` that draws three lines, the recording holds an image with `vector` and three paths.
- [ ] Given a lazy list, a lazy row and a pager that are scrolled, the items on the screen are recorded where the screen shows them, and no scroll position is recorded for the three.
- [ ] Given one of Material's carousels with a card squeezed at its edge, that card's wireframe is as wide as what shows of it, and what is inside it stays where it is on the screen.
- [ ] Given a box with `graphicsLayer { alpha = 0.5f }`, its wireframe has the opacity 0.5, as with `graphicsLayer(alpha = 0.5f)`.
- [ ] Given a dialog over a screen, its wireframes come after the screen's.
- [ ] Given a dialog with a scrim, a view of the scrim's color lies between the screen's wireframes and the dialog's.
- [ ] Given a text field that asks for an email keyboard, the input's kind is `email`, and one that asks for a password keyboard is a masked `password`.
- [ ] Given a text with a bold part, a link and an inline icon, the text has two spans, the link's says `link: true` and no address, and one inline box holds the icon.
- [ ] Given a text of three lines limited to one line with an ellipsis, the recorded text ends in `…` where the screen cut it.
- [ ] Given an image with `rrImageUrl("https://example.com/a.png")`, the image's `src` is that address; with a `transformImageUrlFn` that returns nothing, the wireframe is a placeholder labelled `image` with no address.
- [ ] Given a box with a shape whose corners differ, `borderRadius` has four numbers.
- [ ] Given a Material check box that is checked, the `checkbox` wireframe holds an image with the mark it draws.
- [ ] Given a `RangeSlider`, the recording holds two `slider` wireframes.
- [ ] Given a slider, a range slider, a switch, a checkbox and a radio button with `rrIgnore()`, when their values change, no event names them or anything inside them.
- [ ] Given a progress indicator that only animates, no UI change is emitted for it after its second reading.
- [ ] Given a text field that gains and then loses the focus, the SDK emits a focus and a blur with its ID.
- [ ] Given a screen with `RRScreenName("Checkout")` that enters the composition, the SDK emits a screen change with the name `Checkout`.
- [ ] Given a second screen with `RRScreenName("Payment")` over the first, which stays composed, and that then leaves, the names are `Checkout`, `Payment`, and no screen change follows.
- [ ] Given a destination of Navigation Compose with `RRScreenName("Checkout")` that is left for another and returned to, the names are `Checkout`, the other's, `Checkout`.
- [ ] Given `RRScreenNames(navController)` and a navigation to the route `product/{id}` with the argument 42, the screen's name is `product/{id}` and no event holds 42 because of it.
- [ ] Given `RRMobileCoil.install()` and an `AsyncImage` of `https://example.com/a.png` with no marker, on the desktop, the image's `src` is that address; without the call it has no `src`.
- [ ] Given the same image with `rrImageUrl("https://example.com/b.png")`, the `src` is the marker's.
- [ ] Given an `AsyncImage` of a file, the image has no `src`.
- [ ] Given a `SwingPanel` on the desktop, the recording holds a placeholder labelled `native` at its box.
- [ ] Given a `DialogWindow` opened from the first window on the desktop, its wireframes come after the root's content, at the dialog's place on the screen.
- [ ] Given a mouse that moves over the window with no button down, the SDK emits mouse moves with its positions, and none with `sampling.touchMove: false`.
- [ ] Given a click with a mouse on the desktop, the SDK emits a touch start and a touch end with `pointerType` 0 and the ID of the wireframe under it.
- [ ] Given a mouse that is dragged with a button down, the SDK emits mouse moves between the touch start and the touch end, and no touch move, and the converter writes rrweb's `MouseDown`, `MouseMove` and `MouseUp`, with no touch event.
- [ ] Given a mouse button that is down when the window is minimized, the SDK emits a touch cancel before the lifecycle event.
- [ ] Given a build of the SDK for iOS and the web, no reflection is used: the reader is the same code as on the desktop.
