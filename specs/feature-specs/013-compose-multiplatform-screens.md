---
title: "013: Compose Multiplatform screens"
description: On iOS, the desktop and the web the Kotlin Multiplatform SDK reads a Compose screen itself, with one reader in common Kotlin and no reflection, and records the wireframes the Android SDK records for the same screen.
status: draft
platforms: [kmp]
---

# 013: Compose Multiplatform screens

The rules of [Compose Multiplatform screens](/features/013-compose-multiplatform-screens), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 013, rule 3".

Numbers 011 and 012 are the Flutter SDK's, on its own branch.

## Purpose

Compose Multiplatform draws its own screen on iOS, the desktop and the web, and nothing outside Compose can read it. The Android SDK reads Compose on Android, partly through private fields with the JVM's reflection, which iOS and the web do not have. So the Kotlin Multiplatform SDK has a reader of its own for those three targets ([decision 0033](/architecture/decisions/0033-the-kotlin-multiplatform-sdk)). These rules say what it reads and what it records. How it reads is [open question 11](/open-questions#kotlin-multiplatform): no rule here is proven by a build yet.

## Behavior

### The reader

1. On iOS, the desktop and the web the SDK MUST read a Compose screen with one reader, written in common Kotlin. On Android the reader does not run: the Android SDK reads ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)).
2. The reader MUST read only through declarations that Compose publishes for every target. Those that Compose marks as made for tools, or as needing an opt-in, are allowed. It MUST NOT read a private field by its name and MUST NOT use the reflection of the JVM, on the desktop either.
3. The reader MUST NOT change what the app shows: it adds no node that draws, and changes no layout, no drawing and no semantics.
4. The reader reads after a frame was drawn, on the thread that runs Compose, at most once per `sampling.mutation` ([Kotlin Multiplatform](/platforms/kmp#how-the-ui-is-observed)).
5. A reading that meets a Compose release it cannot read MUST fail as a whole and be reported. It MUST NOT record a screen with parts missing as if it were whole.
6. Masking, comparing readings and everything after them SHOULD run off the thread that runs Compose, where the target has a second thread.

### What becomes a wireframe

7. The reader walks the nodes Compose laid out and placed, in the order they are drawn, and records each by the rules the [Android page](/platforms/android) gives for Compose: [Inputs](/platforms/android#inputs), [Controls](/platforms/android#controls), [Images and placeholders](/platforms/android#images-and-placeholders), [Views that show nothing](/platforms/android#views-that-show-nothing), [Scrolling](/platforms/android#scrolling) and [Boxes of one view](/platforms/android#boxes-of-one-view). The differences are on the [Kotlin Multiplatform page](/platforms/kmp#what-is-recorded-of-a-node).
8. A text, an input, a control, a scrolling view and a disabled state are found by what Compose says about a node for accessibility. A control an app builds itself is recorded like Material's.
9. A background, a gradient, a border, a shape, a clip, an opacity, a rotation, a scale and an elevation are recorded as the [style](/format/wireframes#style) of the node's box.
10. What a node draws in code is recorded as a [drawing made in code](/features/003-drawings-made-in-code). The reader runs the drawing code into a canvas of its own, which writes down each call and draws nothing.
11. A picture drawn from paths is recorded with [`vector`](/format/wireframes#drawings). Any other picture is an `image` with no `vector`, and with a `src` only from the [image URL marker](/platforms/kmp#image-urls).
12. Where the reader cannot read a property the Android SDK reads, it MUST leave that property out. It MUST NOT guess a value. Each such property is listed in [What the reader does not give](/platforms/kmp#what-the-reader-does-not-give).
13. A node keeps its wireframe ID for as long as Compose keeps the node, across readings and full snapshots.
14. A wireframe's `identifier` is the node's test tag.

### The same as Android

15. For the same screen, the reader SHOULD record what the Android SDK records: the same wireframes in the same order, of the same types, with the same text and the same styles, and with boxes that differ by no more than what the two platforms lay out differently.
16. The measure is the catalog of the example app, `apps/kmp`: each row is recorded on Android by the Android SDK and on the other targets by the reader, and the recordings are compared.
17. A difference that stays is written on the [Kotlin Multiplatform page](/platforms/kmp#what-the-reader-does-not-give).

### Privacy

18. Everything is masked before it leaves the reader: by the markers, by a node Compose marks as sensitive, by the rule for [password inputs](/api/privacy#password-inputs), and by the selectors, keywords and patterns of the options ([Privacy](/api/privacy)).
19. A marker holds for the node it is on and everything inside it.
20. A blocked node is a placeholder labelled `blocked`, and the reader does not read inside it: it runs none of its drawing code and reads none of its text.

### Layers and windows

21. What Compose draws in a layer over the screen, inside the same window or canvas, is recorded where it is drawn, after the content under it: a dialog, a popup, a dropdown menu, a bottom sheet, a tooltip and, on the desktop, a context menu.
22. On the desktop the root wireframe is the content of the app's first window. Another window of the system's that the app opens is not recorded until [open question 15](/open-questions#kotlin-multiplatform) is answered.
23. What the system draws is not recorded: a window's title bar, a menu bar, a tray icon and its menu, a file dialog, and the browser around the canvas.

### Pointers

24. On the desktop and the web the SDK sees every pointer event Compose receives, before any composable, and changes none. A finger, a pen and a mouse with a button down are recorded as [touch interactions](/format/events#touch-interaction) and [touch moves](/format/events#touch-move), with `pointerType` 2, 1 and 0.
25. The wireframe under a pointer is the frontmost recorded wireframe at that point in the last reading.

### Content Compose does not draw

26. On the desktop a Swing component inside Compose, shown with `SwingPanel`, is a placeholder labelled `native` at its box.
27. On the web an HTML element laid over the canvas is a placeholder labelled `native` at its box. One that is an `<iframe>` is a placeholder labelled `web`.
28. On iOS a native view inside Compose is recorded by the iOS SDK ([feature spec 014](/feature-specs/014-kotlin-multiplatform-on-android-and-ios)).
29. Where the reader cannot tell what a native view is, the label is `native`.

### The recording on the desktop and the web

30. On the desktop and the web the SDK makes the events itself, by the [events](/format/events) page, and the meta event has the fields of the [Kotlin Multiplatform page](/platforms/kmp#meta-event).
31. The first two events of a recording are the meta event and the full snapshot.
32. The lifecycle follows the first window on the desktop and the document on the web ([Kotlin Multiplatform](/platforms/kmp#lifecycle-and-keyboard)). No keyboard event is emitted.

## Format and API

- The [wireframe format](/format/wireframes) is not changed. A placeholder MAY carry any short label; this spec uses `native`.
- The [meta event](/format/events#meta) gains the platform `kmp`, and this SDK's own field `os`.
- [Kotlin Multiplatform](/platforms/kmp): the API, and what differs from Android.
- [rrweb parity](/api/rrweb-parity#in-the-kotlin-multiplatform-sdk): what differs from the other SDKs.

## Errors and edge cases

- A node that fails while it is read, such as drawing code that throws: the node is left out, the rest of the reading stands, and the error is reported once for that node.
- Five failed readings in a row stop the recording on the desktop and the web. On iOS the guest leaves, and the iOS SDK's recording goes on.
- A Compose screen that is not shown, such as a window that is minimized or a canvas that is scrolled out of the page, draws no frame and is not read.
- A lazy list holds only the items near the screen. Items come, move and go as UI changes.
- An animation draws a frame each time, and is read at most once per `sampling.mutation`. A progress indicator keeps a still frame ([decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame)).
- The web has one thread: a long reading delays the next frame. The first build measures it.
- Two Compose windows on the desktop: only the first is read (rule 22).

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
- [ ] Given a node with `rrBlock()`, the recording holds a placeholder labelled `blocked` and nothing inside it, and its drawing code was not run.
- [ ] Given a `Canvas` that draws three lines, the recording holds an image with `vector` and three paths.
- [ ] Given a dialog over a screen, its wireframes come after the screen's.
- [ ] Given a `SwingPanel` on the desktop, the recording holds a placeholder labelled `native` at its box.
- [ ] Given an HTML element over the canvas on the web, the same.
- [ ] Given a click with a mouse on the desktop, the SDK emits a touch start and a touch end with `pointerType` 0 and the ID of the wireframe under it.
- [ ] Given a build of the SDK for iOS and the web, no reflection is used: the reader is the same code as on the desktop.
