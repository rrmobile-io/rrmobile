---
title: "0023: On iOS, a small one-color picture is recorded with its pixels"
description: The iOS SDK records a picture that its toolkit draws in one color, and that is no larger than 24 by 24 points, as a PNG in a data URL, because SwiftUI keeps no path for most icons; every other picture stays without pixels.
status: accepted
date: 2026-12-14
---

# 0023: On iOS, a small one-color picture is recorded with its pixels

This record narrows rules 1 and 5 of [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths) for the iOS SDK. The rest of 0016 stands.

## Context

Decision 0016 records an icon as its paths, and makes every other picture that is bundled in the app an empty image box. That works on Android, where Compose keeps the paths of every vector drawing it draws.

SwiftUI keeps the path of an SF Symbol only when the symbol is large, bold or scaled. A symbol at its usual size and weight, which is how most icons are shown, is drawn from a decoded picture in one color: SwiftUI uses the picture's transparency and fills it with a tint. A prototype saw this on iOS 17.5, 18.5 and 26.5: a symbol of 24 points was a path, and one of 17 points a picture. Nothing the SDK can read says which symbol such a picture is, and iOS gives a symbol's outline to no public call.

Under decision 0016 those icons are empty boxes, and nearly every iOS screen shows some.

The project owner chose on 2026-12-14 to record such pictures with their pixels, and answered the questions around it the same day. Following the picture's outline on the device and recording that as paths was considered and not chosen.

## Decision

1. The iOS SDK records a picture with its pixels when all of these hold:
   - its toolkit draws it in one color: it uses only the picture's transparency and fills it with a tint;
   - it is drawn no larger than a limit on either side, which is 24 points unless the developer sets another;
   - it is neither blocked nor masked.
2. Such a picture is recorded as a PNG in a `data:` URL, in the `src` of its image wireframe.
3. An option of the iOS SDK sets the limit and turns the recording of these pictures off. It is on by default.
4. Every other picture stays as decision 0016 has it: recorded by its URL, by its paths, or as an empty image box. A picture in full color is never recorded with its pixels, whatever its size.
5. The iOS SDK still MUST NOT capture a screenshot, a video, or a bitmap of the screen or of a view.
6. The other SDKs record no pixels. Whether one of them takes this rule is decided when it needs it.

## Consequences

- A replay shows the icons of an iOS app as the device drew them.
- A recording carries pixels of the app's own UI for the first time, and without the developer turning anything on. Until now only a web page's `data:` URLs could bring image bytes into a recording, and only when the app kept them ([decision 0019](/architecture/decisions/0019-web-pages-recorded-with-rrweb)). [Principle 2](/principles), the [format](/format/) and the pages that say a recording holds no pixels now name this exception.
- A recording grows with every icon in it. A picture is sent with each wireframe that shows it, so an icon in every row of a list is sent with every row, and again in every full snapshot. Sending each picture once in a recording is planned work and is not part of this decision.
- A picture in one color is not always an icon. A developer who shows the user's own data that way blocks or masks it ([Privacy](/api/privacy)).
- The converter has to draw a PNG `data:` URL. It draws only `http` and `https` addresses today.
- [Feature 005](/features/005-small-one-color-pictures) has the rules.
