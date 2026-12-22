---
title: Principles
description: The rules every rrmobile SDK and spec must follow.
status: draft
internal: true
order: 1
---

# Principles

These rules apply to every SDK, the converter and every spec. A feature spec that conflicts with a principle is wrong.

## Decided

1. **The spec is the source of truth.** Code MUST match the accepted specs. When they disagree, the code is wrong or the spec gets changed first.
2. **Structure, never pixels.** An SDK MUST NOT capture screenshots, bitmaps or video of the screen. Content with no structure to record becomes a placeholder. See [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths). The one exception is a small picture in one color on iOS and in Android Views, such as most icons: it is recorded with its pixels ([decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios), [decision 0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views)). In Flutter the same holds for an icon of an icon font whose outline cannot be read ([decision 0035](/architecture/decisions/0035-icon-fonts-in-flutter), a draft).
3. **One format, independent SDKs.** Every SDK MUST emit the same [wireframe format](/format/). The SDKs share no code; the spec and the [conformance scenarios](/conformance/) keep them consistent. See [decision 0002](/architecture/decisions/0002-no-shared-code).
4. **Typed input is private by default.** What a user types MUST be masked unless the developer unmasks it. See [decision 0007](/architecture/decisions/0007-default-masking).

## Proposed

These have not been discussed with the project owner yet.

5. **The host app comes first.** Recording MUST NOT crash the app or slow it down in a way a user can notice. If the recorder fails, it stops recording and the app carries on.
6. **Same screen, same output.** Given the same screen and the same interactions, every SDK SHOULD emit equivalent wireframe events.
