---
title: "0024: On iOS, a one-color picture is recorded with its pixels up to 36 points"
description: The limit under which the iOS SDK records a one-color picture with its pixels is 36 points by default, not 24, so that the icons of a tab bar are recorded.
status: accepted
date: 2026-12-14
---

# 0024: On iOS, a one-color picture is recorded with its pixels up to 36 points

This record changes one number in rule 1 of [decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios): the limit a developer has not set is 36 points, not 24. The rest of 0023 stands.

## Context

Decision 0023 lets the iOS SDK record a picture that is drawn in one color with its pixels when it is no larger than 24 points on either side. The number came from the usual size of an icon in a row or on a button.

UIKit draws the icons of a tab bar larger: 25 to 33 points wide. In the example app on iOS 26.5 the five icons of a tab bar were 25 to 31 points on their longer side. Under the limit of 24 points each of them was an empty image box, in every app with a tab bar that did not set the limit itself.

The project owner chose on 2026-12-14 to raise the limit for every one-color picture. A larger limit only inside a tab bar, and keeping 24 points with a note for developers, were considered and not chosen.

## Decision

1. The limit of decision 0023, rule 1, is 36 points unless the developer sets another.
2. Nothing else changes: the picture is drawn in one color, it is neither blocked nor masked, and a picture in full color is never recorded with its pixels, whatever its size.

## Consequences

- A replay shows the icons of a tab bar, and other icons up to 36 points, as the device drew them.
- A recording carries more pixels by default: a picture of 36 points has up to 108 pixels on a side on most iPhones, where one of 24 points has 72. A PNG whose `data:` URL is longer than 10,000 characters is still left out ([feature 005](/features/005-small-one-color-pictures), rule 5).
- A picture in one color is not always an icon, and a larger limit takes in more of those that are not. A developer who shows the user's own data that way blocks or masks it, as before ([Privacy](/api/privacy)), or sets a smaller limit.
- A developer who wants the limit of before sets `inlineIconSize` to 24.
- [Feature 005](/features/005-small-one-color-pictures) and the [iOS page](/platforms/ios#images) name the new number.
