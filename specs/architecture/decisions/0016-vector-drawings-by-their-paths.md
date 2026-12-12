---
title: "0016: Structure only: no pixels, network images by URL, vector drawings by their paths"
description: Replaces decision 0006. SDKs still never capture pixels, and network images are still recorded by URL; a picture the app describes as paths, such as most icons, is now recorded as those paths.
status: accepted
date: 2026-12-12
---

# 0016: Structure only: no pixels, network images by URL, vector drawings by their paths

This record replaces [decision 0006](/architecture/decisions/0006-structure-only-no-pixels). Rules 1 to 3 are those of 0006. Rule 4 is new, and rule 5 narrows rule 4 of 0006.

## Context

Decision 0006 made every image that is bundled in the app or made at run time a placeholder in v1. That covers icons, so a replay shows an empty box wherever the app showed an icon, and an app shows many.

Most icons are not pictures made of pixels. They are vector drawings: shapes described as paths, with a color for each path. A path is structure, as a text or a box is, and recording it captures no pixels. The [format](/format/) listed icon paths as planned work.

In the Android example app, all 56 icons are vector drawings. Their path data is 122 characters long for the median icon and 940 for the longest. Compose keeps the paths of every vector drawing it draws, so an SDK can read them.

The project owner chose on 2026-12-12 to record vector drawings in v1.

## Decision

1. An SDK MUST NOT capture screenshots, bitmaps or video.
2. Content with no structure to record becomes a placeholder: a labelled box of the right size.
3. In v1, an image loaded from the network is recorded by its URL. The player downloads it at replay time.
4. A vector drawing is recorded as its paths, with their colors and transforms. A vector drawing is a picture the app describes as paths, such as most icons.
5. Any other image that is bundled in the app or made at run time, such as a PNG or WebP file or a bitmap drawn by the app, is an empty image box in v1.

## Consequences

- A replay draws icons as the device drew them, in their colors and at their size.
- Recordings grow by the path data of the drawings on screen: a few hundred characters for a typical icon. A drawing larger than a set limit is recorded as an empty box ([feature 001](/features/001-vector-drawings)).
- A drawing that an app builds from data the user sees, such as a QR code drawn as paths, is recorded like any other. A developer who shows such a drawing blocks it ([Privacy](/api/privacy#block)).
- Each SDK needs a way to read the paths from its toolkit. Until it has one, it records an empty image box, as before.
- Decision 0006 is marked `deprecated`, and the pages that linked to it link to this record.
