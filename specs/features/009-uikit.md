---
title: UIKit
description: The iOS SDK records screens built with UIKit, alone or mixed with SwiftUI, with markers you set in Swift or in Interface Builder.
status: accepted
platforms: [ios]
---

# UIKit

A replay shows the screens an iOS app builds with UIKit, in code, in storyboards or in XIBs. A screen that mixes UIKit and SwiftUI replays as one screen. The app adds nothing for it: the same recorder records both.

## How it works

1. **The recorder walks every window's views.** Each view becomes a wireframe with its place and size, and the views inside it become its children. A view from a storyboard or a XIB is recorded like one made in code.
2. **A view is recorded by what it is.** A `UILabel` is a text with its letters, lines and style. A `UITextView` that shows text scrolls in the replay, with its text inside its insets, flowing around its exclusion paths, and with the views you put in it. A `UITextField`, and a `UITextView` the user can edit, is an input. A `UISwitch`, a `UISlider` and a `UIProgressView` are controls. A `UIImageView` is an image. A `UIScrollView`, a table and a collection view scroll in the replay. Any other view is a box with its background, corners, border, shadow and opacity.
3. **The layers you add are read too.** A `CAShapeLayer` is recorded as its path, a `CAGradientLayer` as a gradient, a `CATextLayer` as a text, and a layer that shows a picture as an image.
4. **What a view draws in `draw(_:)` is a placeholder** labelled `drawing`, behind the view's subviews. The recorder never calls your drawing code and never reads the pixels it drew.
5. **SwiftUI inside UIKit, and UIKit inside SwiftUI, are recorded in their place.** A `UIHostingController` in a UIKit screen and a `UIViewRepresentable` in a SwiftUI view are part of the same tree.

No pixels are read at any step, with one exception: a small picture in one color, such as most icons, is recorded with its pixels, as a PNG ([Small one-color pictures](/features/005-small-one-color-pictures)).

## Set it up

Nothing: start the recorder as in any iOS app ([Record on iOS](/guide/ios/record)).

To mark a view for [privacy](/guide/ios/record#privacy), call a method on it in Swift:

```swift
accountMap.rrBlock()
cardNumberLabel.rrMask()
cityField.rrUnmask()
searchField.rrIgnore()
```

Or, in Interface Builder, type rrweb's class name in the view's **Rr Class** field in the Attributes inspector: `rr-block`, `rr-ignore`, `rr-mask` or `rr-unmask`. The field takes several names, separated by spaces. `rrMask(false)` takes a marker off again, however it was set.

A view's identifier, which selectors and keywords are matched against, is its accessibility identifier, from code or from the Identity inspector. `view.rrIdentifier("name")` sets it.

The recorder never reads the pixels of a picture loaded from the network, so it cannot know its address. Tell it:

```swift
photoView.rrImageUrl(product.imageUrl)
```

## What a replay shows

- Layouts, texts with their styles and line breaks, buttons, cells, bars, tables and collection views, in the app's colors and shapes.
- Inputs with their kind and their value, masked by default. A password input is masked whatever the options say, unless the input itself has the unmask marker.
- Switches, sliders, steppers, segmented controls, progress bars and spinners as controls.
- An icon of an icon font, a label with only the font's own letters, as a drawing of its shape in its color: the replay does not have the font.
- Shapes, gradients and texts you draw with layers, and a gradient or a color cut to the letters of a label or a text layer that masks it.
- Search bars with their fields, buttons and tokens, the glass UIKit puts behind them from iOS 26, and paste controls as they look. The text of a token is masked as the field's value is.
- Alerts, action sheets, popovers, sheets and menus, each where it is on the screen.
- The toolkit of each screen: the recording's meta event says `uikit` for a screen with no SwiftUI on it, and `swiftui` for one with SwiftUI.

## Privacy

- The four controls work as everywhere: block, ignore, mask and unmask, by marker or by selector.
- A marker on a UIKit view holds for the SwiftUI views inside it, and a marker on a SwiftUI view for the UIKit views inside it.
- A shape layer is recorded as its path. Block a view that shows something private with one, such as a signature pad.
- What a view draws in `draw(_:)` is never recorded, so a signature pad that draws that way shows as a placeholder. Block it all the same if its subviews show something private.

## Limits

- What a view draws in `draw(_:)` is a placeholder, not its shapes.
- The copies of a `CAReplicatorLayer`, the particles of a `CAEmitterLayer` and the content of a Metal layer are placeholders.
- A layer that moves is recorded where its animation ends, and one that turns without end is recorded still.
- A layer added inside one of UIKit's own views, such as a label, an image view, a text field, a control or a stack view, is not recorded: the recorder reads what that view shows. Add it to a plain `UIView`, or to a view class of your own, and it is recorded.
- A dashed outline replays solid.
- A `UILabel` subclass that draws more than its text in `drawText(in:)`, such as a box around it, or moves its text in from its edges there, replays as its text alone, at the label's edges. The recorder does not call your drawing code. Put the box in a view around the label, and the space in the layout, and both are recorded.
- A mask of any shape other than a rectangle, a rounded rectangle, a circle or the letters of a text cuts at its box.
- A font that is not one of the system's families replays in the default font.
- A search bar replays without its background, unless you gave it a `barTintColor`: UIKit draws the background as a picture.
- A paste control replays with the picture and the word iOS 26.5 shows. The recorder never reads the clipboard.
- A button with prominent or clear glass replays as plain glass, without the tint of a prominent one: UIKit does not say which glass a button has.
