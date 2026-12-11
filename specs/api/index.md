---
title: SDK API
description: The public API every rrmobile SDK exposes. Not specified yet; this page lists what is fixed and what is open.
status: draft
---

# SDK API

Every SDK exposes the same capabilities, written in the way that is natural for its platform. **The API is not specified yet.** This page records what earlier decisions already fix.

## Fixed by decisions

1. An SDK MUST deliver events to a callback supplied by the app ([0005](/architecture/decisions/0005-callback-and-uploader-plugins)).
2. An SDK MUST accept uploader plugins, and its core MUST NOT do networking ([0005](/architecture/decisions/0005-callback-and-uploader-plugins)).
3. An SDK MUST let a developer turn masking on or off for a specific view ([0007](/architecture/decisions/0007-default-masking)).
4. An SDK MUST let a developer add custom events to the recording ([0008](/architecture/decisions/0008-v1-scope-and-order)).

## To be designed

- Starting, stopping, pausing and resuming a recording.
- Configuration: sampling, masking keywords, which interactions are recorded.
- Session identity: who creates the session ID and when a new session starts.
- The uploader plugin interface.
- How a developer supplies an image's URL when the SDK cannot find it.
- Errors: what an SDK reports and how.
- Threading and async rules per platform.

## How this section will be organized

One page per module, written without reference to any one language. Each [platform page](/platforms/android) then states how the module looks in that platform's language.
