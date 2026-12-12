---
title: "0006: Structure only: no pixels, network images by URL"
description: SDKs never capture pixels; unstructured content becomes a placeholder, and network images are recorded by URL.
status: deprecated
date: 2026-12-11
---

# 0006: Structure only: no pixels, network images by URL

Replaced by [decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths), which records vector drawings by their paths.

## Context

Some content has no structure to record: photos, maps, video, web views and custom-drawn canvases. rrweb records an image as an element with a URL, and the player downloads the picture again at replay time. On mobile, only images loaded from the network have a URL.

## Decision

1. An SDK MUST NOT capture screenshots, bitmaps or video.
2. Content with no structure to record becomes a placeholder: a labelled box of the right size.
3. In v1, an image loaded from the network is recorded by its URL. The player downloads it at replay time.
4. Images bundled in the app or created at runtime are placeholders in v1.

## Consequences

- Recording stays light, and no image data leaves the device through the SDK.
- A replay shows a network image only while its URL still works and is reachable without sign-in.
- An SDK has to learn each image's URL, which the view often does not expose. See [Open questions](/open-questions).
- Image URLs can be sensitive. Whether they are masked is an open question.
- The wireframe format needs an image type with an optional source, and a placeholder type.
