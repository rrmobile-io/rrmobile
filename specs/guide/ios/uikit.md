---
title: UIKit on iOS
sidebarTitle: UIKit
description: Record iOS screens built with UIKit, in code, storyboards or XIBs, mark views for privacy in Swift or in Interface Builder, give views identifiers and image addresses, and name screens.
status: accepted
order: 3
---

# UIKit on iOS

The iOS SDK records an app's own UIKit screens, made in code, in storyboards or in XIBs. A screen that mixes UIKit and SwiftUI replays as one screen. The same recorder records both, so there is nothing to turn on.

An app's own UIKit screens are recorded from 0.2.0.

## Start recording

Start the uploader once, on the main thread, when the app starts, as in any iOS app ([Start recording](/guide/ios/record#start-recording)). In a UIKit app that is the app delegate:

```swift
import RRMobileRecord
import RRMobileUpload
import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        RRMobileUpload.start(
            UploadOptions(
                serverUrl: "https://replay.example.com/recordings/{recordingId}/events/ws",
                publicApiKey: "public_key_..."
            )
        )
        return true
    }
}
```

The recorder finds the app's windows itself: it needs no window, scene or view controller.

## What a replay shows

- Layouts, cells, bars, tables and collection views, in the app's colors and shapes. Any view is a box with its background, corners, border, shadow and opacity.
- A `UILabel` with its letters, lines and style. A `UITextView` scrolls, with its text inside its insets and around its exclusion paths.
- A `UITextField` as an input with its kind and value, masked by default. A password input is masked whatever the options say, unless the input itself has the unmask marker.
- Switches, sliders, steppers, segmented controls, progress bars and spinners as controls.
- A `UIScrollView`, a table and a collection view scroll as on the device.
- The layers the app adds: a `CAShapeLayer` as its path, a `CAGradientLayer` as a gradient, a `CATextLayer` as a text, and a layer that shows a picture as an image.
- Search bars, alerts, action sheets, popovers, sheets and menus, each where it is on the screen.
- A `UIHostingController` on a UIKit screen, and a `UIViewRepresentable` in a SwiftUI view, in their place.

A view from a storyboard or a XIB is recorded as the same view made in code. The [UIKit](/features/009-uikit) feature page lists everything a replay shows, and what it leaves out.

## Privacy

What people type is masked by default, and so is text that looks private, as in every iOS app ([Privacy](/guide/ios/record#privacy)).

Four markers change what is recorded of a view and every view inside it, SwiftUI included:

| Marker | What is recorded                                            |
| ------ | ----------------------------------------------------------- |
| Block  | Nothing: a placeholder of the same size takes its place     |
| Mask   | The view, with its text and the values of its inputs masked |
| Unmask | The view, with text and values as they are                  |
| Ignore | An input, but not the changes to its value                  |

Block wins over the others.

A shape layer is recorded as its path. Block a view that shows something private with one, such as a signature pad.

### In Swift

```swift
accountMap.rrBlock()
cardNumberLabel.rrMask()
cityField.rrUnmask()
searchField.rrIgnore()
```

Each takes `false` to take the marker off again, however it was set: `cardNumberLabel.rrMask(false)`.

### In Interface Builder

Select the view, open the Attributes inspector and type rrweb's class name in its **Rr Class** field:

| Swift        | Rr Class    |
| ------------ | ----------- |
| `rrBlock()`  | `rr-block`  |
| `rrMask()`   | `rr-mask`   |
| `rrUnmask()` | `rr-unmask` |
| `rrIgnore()` | `rr-ignore` |

- The field takes several names, separated by spaces, such as `rr-mask rr-ignore`.
- A name that is not one of the four, or not in lowercase, is no marker.
- The field is the property `rrClass`, which the SDK adds to `UIView`. Where the field does not show, add a user-defined runtime attribute in the Identity inspector: key path `rrClass`, type String, and the names as its value.

### Identifiers and selectors

A UIKit view's identifier is its accessibility identifier, set in code or in the Identity inspector's **Identifier** field under Accessibility. Selectors and keywords are matched against it, so a view can be marked without touching its code:

```swift
accountNumberLabel.rrIdentifier("account_number")

let options = RecordOptions(
    blockSelector: ["account_map"],
    ignoreSelector: ["search_field"],
    maskTextSelector: ["account_number", .regex(try! NSRegularExpression(pattern: "^payment_"))]
)
```

- `rrIdentifier(_:)` sets the view's `accessibilityIdentifier`, so the app's UI tests and its recordings share it.
- The built-in keywords match an identifier too: a view whose identifier holds a word such as `password`, `card`, `email`, `phone` or `address` has its text masked.
- A view with no identifier is not matched by a selector or a keyword. The patterns still mask its text, because they are matched against the text itself.

## Images

The screen is never captured, and no picture is recorded as pixels, with one exception below.

A picture loaded from the network is recorded by its address when the app marks the image view. Without it, the picture replays as an empty box of its size:

```swift
photoView.rrImageUrl(product.imageUrl)
```

- It takes a `URL?` or a `String?`; `nil` takes it off. Only an `http` or `https` address is recorded.
- It works with any image library: call it where the picture is set.
- `transformImageUrlFn` can change or drop the address before it is recorded ([Images](/guide/ios/record#images)). A picture inside a masked view is recorded without its address.

A small picture drawn in one color, such as an image view that UIKit draws as a template in its tint color, as it does a symbol, is recorded with its pixels, as a small PNG ([Small one-color pictures](/features/005-small-one-color-pictures)). `inlineIconSize` changes the largest size, 36 points, and `0` turns it off.

## Name screens

A screen is named after the view controller in front, such as `CheckoutViewController`, when its class is the app's own. The view controller in front is found from the window's root: what is presented over it, the top of a navigation controller, the chosen tab. A UIKit app often needs nothing more.

To give a screen another name, call `RRMobile.setScreenName` as it comes in:

```swift
override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated)
    RRMobile.setScreenName("Checkout")
}
```

The name holds until the next call, or until another view controller of the app's own comes to the front. The recording's meta event also says which toolkit each screen uses: `uikit` for a screen with no SwiftUI on it, and `swiftui` for one with SwiftUI.

## Web pages

A `WKWebView` is recorded as a placeholder labelled `web` unless the app records its pages. In UIKit, create an `RRWebView`, or call `RRMobile.recordWebView(_:options:)` on a web view from a storyboard before it loads the page ([Web views on iOS](/guide/ios/web-views)).

## Limits

- What a view draws in `draw(_:)` is a placeholder labelled `drawing`: the recorder never calls the app's drawing code.
- A layer added inside one of UIKit's own views, such as a label, an image view or a stack view, is not recorded. Add it to a plain `UIView`, or to a view class of the app's own.
- The copies of a `CAReplicatorLayer`, the particles of a `CAEmitterLayer` and the content of a Metal layer are placeholders.
- A layer that moves is recorded where its animation ends.
- A dashed outline replays solid.
- A mask of any shape other than a rectangle, a rounded rectangle, a circle or the letters of a text cuts at its box.
- A font that is not one of the system's families replays in the default font.

Next: [Web views on iOS](/guide/ios/web-views).
