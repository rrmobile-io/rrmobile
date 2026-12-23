---
title: "0033: The Flutter SDK reads a screen by having Flutter paint it into a recorder"
description: The Flutter SDK asks Flutter to paint the screen into a canvas of its own that writes down every call and draws nothing; it knows the classes of Flutter's rendering library, finds controls by what a widget tells accessibility, and uses no class of Material or Cupertino.
status: draft
date: 2026-12-23
---

# 0033: The Flutter SDK reads a screen by having Flutter paint it into a recorder

This record answers "How the SDK reads a Flutter screen", which the [Flutter page](/platforms/flutter) left to be decided.

## Context

Flutter draws every screen itself. It keeps three trees: widgets, the elements that hold them, and the render objects that lay out and paint. None of them says by itself what is on the screen. A widget that is built may be off the screen, behind another route, in a part of a list that is not shown, or painted somewhere else than where it is laid out. Only painting knows what is drawn, where, and in what order.

Painting in Flutter is public Dart code. A render object paints into a `PaintingContext`, which hands it a `Canvas` and takes its children, its clips, its transforms and its layers. Flutter's own test library uses this: its `paints` matcher gives a render object a context and a canvas that only write down the calls.

Material and Cupertino are not part of Flutter's core any more. From Flutter 3.47 they are the packages `material_ui` and `cupertino_ui`, and the copies in `package:flutter` are deprecated. An app may use either copy, so a class such as `Checkbox` exists twice, and the SDK cannot know both without depending on both.

A widget tells accessibility what it is: a checkbox says it is checked, a slider that it is a slider, a text field that it is one. A render object gives this in `describeSemanticsConfiguration`, whether or not a screen reader is on.

A throwaway test on 2026-12-23 painted 26 screens of the example app, in Material and in Cupertino, into such a context: no call failed, the app's own layers were as before, and a reading took about 3 ms in a debug build.

## Decision

1. The Flutter SDK reads a screen by painting it again. After a frame, it calls `paint` on the render object of each view with a `PaintingContext` and a `Canvas` of its own. They write down what is painted and draw nothing: no picture is recorded, no layer is made or changed, and nothing reaches the screen.
2. What is painted becomes the wireframes: each render object that shows something, in the order and at the place it is painted, with the clips, transparency and transforms around it. What is not painted is not recorded.
3. The SDK reads the classes of Flutter's `rendering` and `painting` libraries by their own properties: a text and its style from `RenderParagraph`, a typed value from `RenderEditable`, a background, border, gradient and shadow from a `BoxDecoration` or a `ShapeDecoration`, a picture's box from `RenderImage`. What any other render object draws on the canvas is recorded as a [drawing made in code](/feature-specs/003-drawings-made-in-code).
4. The SDK walks the element tree once per reading for what only a widget knows: a marker, a string `Key`, the address of a picture, the kind of keyboard of a text field.
5. A control is found by what its render object tells accessibility, not by its class. A checkbox of Material, one of Cupertino and one the app wrote are recorded alike.
6. The SDK depends on `package:flutter` only, and imports neither Material nor Cupertino, in either copy.
7. Everything runs on the isolate that runs the app's UI. A reading starts after a frame was sent to be drawn, at most once per `sampling.mutation`.

## Consequences

- One reading works for Material, Cupertino and an app's own widgets, on all six platforms, with no code per widget set.
- The SDK runs the app's painting code a second time. Painting code that changes the app's state when it runs is wrong in Flutter too, since Flutter may paint a render object any number of times, but the SDK is one more caller. A render object whose painting fails is left out, and the recording goes on.
- A path gives no access to its segments in Flutter. The SDK follows each path's outline in small steps and records the points, so a curve drawn in code is recorded as many short lines ([feature spec 011](/feature-specs/011-flutter-screens)).
- Text that painting code draws straight on the canvas cannot be read: Flutter's paragraph object does not give its text back. It is left out, as [feature spec 003](/feature-specs/003-drawings-made-in-code) already says.
- The recorder's work is on the UI isolate, between frames. The time a reading takes is time the next frame cannot start. The performance budget of [open question 5](/open-questions) is measured there.
- The names of classes are never used to tell what a widget is, so an app built with `--obfuscate` is recorded like any other. The one place a name is read is the meta event's `toolkit` ([decision 0036](/architecture/decisions/0036-flutter-packages-platforms-and-versions)).
