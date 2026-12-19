---
title: "005: Small one-color pictures"
description: On iOS, a picture that the toolkit draws in one color and no larger than 36 by 36 points, such as most icons, is recorded as a PNG in a data URL and drawn in the replay.
status: accepted
platforms: [ios]
---

# 005: Small one-color pictures

The rules of [Small one-color pictures](/features/005-small-one-color-pictures), whose page is for the people who use rrmobile. This spec is internal. Code and tests cite its rules as "feature spec 005, rule 3".

## Purpose

SwiftUI draws most icons from a decoded picture in one color, and keeps no path for them, so a replay of an iOS app shows an empty box wherever the app showed an icon. [Decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios) lets the iOS SDK record such a picture with its pixels when it is small. Every other picture stays without pixels.

## Behavior

1. The iOS SDK MUST record a picture with its pixels only when all of these hold:
   - the toolkit draws it in one color: it uses only the picture's transparency and fills it with a tint;
   - its width and its height, as drawn, are each no more than `inlineIconSize` points;
   - `inlineIconSize` is not 0;
   - it is not inside a blocked view;
   - it is not masked: it is not inside a masked view, and it does not carry the toolkit's own mark for sensitive data.
2. Such a picture MUST be an [`image`](/format/wireframes#image) whose `src` is `data:image/png;base64,` followed by the PNG file in Base64.
3. The PNG MUST show the picture as the device drew it: in its tint, with its transparency.
4. The PNG MUST NOT have more pixels on a side than `inlineIconSize` times the screen's pixels per point. A picture that has more is scaled down to that. A picture is never scaled up.
5. A `data:` URL longer than 10,000 characters MUST be left out. The image is then an empty box.
6. A picture that the toolkit draws as paths MUST stay a [vector drawing](/feature-specs/001-vector-drawings). An image has `src` or `vector`, never both.
7. `transformImageUrlFn` MUST NOT be called for such a picture. It has no address.
8. When the picture or its tint changes, the new `src` MUST be sent in a [UI change](/format/events#ui-change).
9. The SDK MUST NOT read the pixels of any other picture.
10. The SDK SHOULD make the PNG of a picture once, and use it again for as long as the picture and its tint stay the same.

## Format and API

- [`image`](/format/wireframes#image): `src` may be a PNG `data:` URL.
- [iOS](/platforms/ios#images): the option `inlineIconSize`, and which pictures SwiftUI draws in one color.
- [rrweb mapping](/format/rrweb-mapping): the converter draws a PNG `data:` URL as an `<img>`, like an image with an address.

## Errors and edge cases

- A one-color picture that is drawn larger than the limit is an image with no `src` and no `vector`, as before.
- A one-color picture inside a masked view is an image with no `src` and no `vector`. Inside a blocked view nothing of it is recorded.
- A symbol that the toolkit draws in several colors or in layers is not one color. It is recorded as its paths where the toolkit gives them, and as a placeholder labelled `drawing` where it does not.
- A picture that cannot be made into a PNG is an image with no `src`. Nothing is reported.
- An opacity, a rotation or a shadow around the picture is recorded as style, as around any other content. The PNG holds none of them.
- A small picture that is stretched over a box larger than the limit is not recorded with its pixels. The size of the box decides.
- A reader that does not know this feature draws no `<img>` for a `src` that is not an `http` or `https` address, and shows an empty box.

## Out of scope

- A picture in more than one color, whatever its size: a photo, a logo, a PNG icon in full color.
- The Android, Flutter and React Native SDKs. They record no pixels.
- Sending each picture once in a recording. A picture is sent with every wireframe that shows it.
- Following the outline of a picture and recording it as paths.
- A choice of file type or quality. The picture is always a PNG.

## Acceptance checks

Each check maps to a conformance scenario.

- [ ] Given an SF Symbol at its usual size of 17 points, the SDK emits an image whose `src` is a PNG `data:` URL that shows the symbol in its tint.
- [ ] Given a one-color picture drawn at 40 by 40 points and the default options, the SDK emits an image with no `src` and no `vector`.
- [ ] Given `inlineIconSize` set to 48 and the same picture, the SDK emits an image with a PNG `data:` URL.
- [ ] Given `inlineIconSize` set to 0, no image has a `data:` URL.
- [ ] Given a photo drawn at 20 by 20 points, the SDK emits an image with no `src`, unless it carries the image URL marker.
- [ ] Given a small one-color picture inside a masked view, the SDK emits an image with no `src`.
- [ ] Given a small one-color picture inside a blocked view, the SDK emits only the placeholder of the blocked view.
- [ ] Given a symbol that the toolkit draws as a path, the SDK emits an image with `vector` and no `src`.
- [ ] Given an image whose `src` is a PNG `data:` URL, the converter emits an `<img>` with that `src`.
