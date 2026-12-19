---
title: Blur
description: A view that blurs what is behind it, such as the background of a bar, and a view that is drawn blurred itself are recorded with the strength of the blur and replayed with CSS.
status: accepted
platforms: [ios]
---

# Blur

iOS draws the background of a navigation bar, a tab bar, a sheet and many of an app's own surfaces as a material: it blurs what is behind them. Without blur, a replay would show what scrolls under a bar right through its title. rrmobile records how strong a blur is, never what it looks like, so no pixels are read, and the replay blurs with CSS. Only the iOS SDK records blur for now.

## How it works

1. **The SDK reads the blur from the toolkit.** SwiftUI and UIKit say which views blur and, for SwiftUI, how strongly. The SDK never reads the screen or a view's pixels to find a blur.
2. **It records one of two kinds of blur** as a style of the view:
   - `backdropBlur`: what lies behind the view is blurred inside its box. The view's own background, border and content are drawn over that, sharp.
   - `blur`: the view and everything inside it are blurred.
3. **It records the tint of a material.** A material also makes what is behind it lighter or darker and changes its colors. The SDK records that as a partly transparent background color, drawn over the blurred backdrop.
4. **The replay blurs with CSS:** `backdrop-filter: blur()` and `filter: blur()`.

On iOS, the SDK records these:

- SwiftUI's materials, such as `.regularMaterial` and `.bar`, and `blur(radius:)`.
- A `UIVisualEffectView` with a blur or glass effect, and the bars of iOS 17 and 18.
- The glass of iOS 26: behind the buttons of a navigation bar, in a tab bar, and from SwiftUI's `glassEffect()`.
- The edge of a scrolling view under a bar on iOS 26, which fades out towards the content.

## Set it up

Nothing: it is on in every recording, and there is no option to turn it off.

## What a replay shows

- Bars and sheets with a blurred, tinted background, and the content that scrolls under them blurred.
- Views drawn with `blur(radius:)`, blurred.
- iOS 26 glass, blurred and tinted.

## Privacy

- A blur is no privacy control. A text inside a blurred view is recorded as text, and masked by the same rules as any other text. Use masking or blocking to hide what a user should not see in a replay.
- A material inside a blocked view is not recorded. A masked view keeps its blur.

## Limits

- A text drawn over a material or on glass reaches the SDK in a form it cannot read. It is a placeholder labelled `drawing`.
- The glass of iOS 26 bends what is behind it at its edges. The replay blurs and tints, and does not bend.
- UIKit does not say how strong its blur is. For a UIKit effect view and for glass, the SDK uses the strength of SwiftUI's regular material, or one it chooses, and a tint it chooses for the light or the dark appearance.
- The edge of a scrolling view is recorded white in the light appearance and black in the dark one: the SDK cannot know the color of the page behind it.
- Glass that UIKit turns dark over dark content is recorded light.
- A view with both an opacity and a blurred backdrop replays with the blur made transparent too.
- A player that does not know these styles shows a bar with its background color alone, without blur.
- A release of iOS that names UIKit's blurring views differently records them with no background. Nothing is reported.
- It was checked by eye on simulators of iOS 17.5, 18.5 and 26.5. No device has run it yet.
- The Android, Flutter and React Native SDKs do not record blur yet.
