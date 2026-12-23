---
title: Flutter screens
description: A Flutter screen is replayed with its boxes, texts, inputs, controls, pictures, icons and drawings, whether it is built with Material, Cupertino or widgets of the app's own.
status: draft
platforms: [flutter]
---

# Flutter screens

Flutter draws every screen itself, so to Android and iOS a Flutter app is one flat surface. The Flutter SDK reads the screen in Dart and records it as structure: a replay shows the screen as the device drew it, and not one pixel of it was captured. Its rules are in its spec, `specs/feature-specs/011-flutter-screens.md`.

## How it works

1. After Flutter draws a frame, the SDK asks Flutter to paint the screen once more, into a recorder of the SDK's own. The recorder writes down what is painted and draws nothing.
2. What is painted becomes the recording: a text with its style and its line breaks, a box with its color, border and corners, a picture with its address, a text field with its value, a control with its state.
3. What a widget draws in code, such as the tick of a checkbox, the track of a slider or a chart, is recorded as shapes and lines.
4. An icon is recorded as the outline of its letter, read from the icon font among the app's assets.
5. Each reading is compared with the one before, and only what changed is sent.

Only what is painted is recorded. A screen under another one, a tab that is not shown and the rows of a list that are not on the screen are not in the recording until they are drawn.

The SDK knows no widget by its class. It finds a checkbox, a switch, a slider and a progress indicator by what they tell accessibility, so Material's, Cupertino's and an app's own controls are recorded alike, and an app built with `--obfuscate` is recorded like any other.

## Set it up

Add the recorder and start it. Nothing wraps the app.

```dart
import 'package:rrmobile_recorder/rrmobile_recorder.dart';

void main() {
  RRMobile.record(emit: (event, isCheckout) => queue.add(event));
  runApp(const MyApp());
}
```

To name screens, give the observer to the app's navigator, or call `RRMobile.setScreenName` on every navigation:

```dart
MaterialApp(navigatorObservers: [RRScreenObserver()], ...)
```

To send recordings to a server, use the uploader package in place of `record`: [Flutter](/platforms/flutter#uploader).

## What a replay shows

- Texts in their size, weight, color and font family, broken into lines where the device broke them.
- Boxes with their colors, gradients, borders, rounded corners and shadows, and with their transparency, rotation and scale.
- Text fields with what was typed, masked unless the app unmasks it.
- Checkboxes, radio buttons, switches, sliders and progress indicators as the device drew them, and their changes as the user makes them.
- Pictures from the network by their address. Any other picture is an empty box of its size.
- Icons of an icon font, such as Material Icons and Cupertino Icons, as the device drew them.
- Drawings made in code: `CustomPaint`, charts, dividers, ink.
- Dialogs, sheets, menus and tooltips, which Flutter draws in the same view.
- Scrolling, touches and the keyboard.

## Privacy

Typed text is masked unless the app unmasks it. A password is masked too, unless an `RRUnmask` holds that one field and nothing else to read: no label, no hint and no other text. The markers are widgets: `RRBlock`, `RRIgnore`, `RRMask` and `RRUnmask`, each around one child. A widget gets an identifier, for the selectors of the options, from a string `Key`, from the `identifier` of a `Semantics` widget, or from `RRIdentifier`.

The painting code of a blocked widget is not run, and nothing of it is read.

## Limits

- A picture that is not loaded from the network has no address to record, and is an empty box. `RRImageUrl` gives it one.
- Text that painting code draws straight on a canvas, such as the labels of a chart, cannot be read and is left out.
- A curve drawn in code is recorded as short lines. At the size of an icon or a control the difference does not show.
- A shader, a shader mask, a color filter and a blend mode are not recorded. What is under them is recorded without them.
- An SVG that a library turned into drawing calls ahead of time is an empty box.
- A list built from slivers is recorded by the rows on the screen, and scrolls in the replay in steps.
- A slider is recorded by its place on its track, from 0 to 1, not by its own value.
- An icon inside a sentence is recorded as its letter, which the replay cannot draw.
- An app with more than one view records the first.
