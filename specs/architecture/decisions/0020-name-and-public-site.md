---
title: "0020: The name rrmobile, and a public site at rrmobile.io"
description: rrmobile is the project's final name; the repo becomes public and its website, with the spec site under /docs, is served from it at www.rrmobile.io.
status: draft
date: 2026-12-13
---

# 0020: The name rrmobile, and a public site at rrmobile.io

## Context

[Decision 0014](/architecture/decisions/0014-versions-license-and-working-name) made `rrmobile` a working name (point 7) and kept the spec site on the project owner's machine until someone else needed to read it (point 8).

On 2026-12-13 the project owner chose a public website at `www.rrmobile.io`, with a live demo of the Android SDK, and made `rrmobile` the final name.

## Decision

1. `rrmobile` is the project's name.
2. The package names of each SDK are still to be chosen before the first release ([Open questions](/open-questions)). Until then the Android SDK keeps the placeholder package `com.example.rrmobile`, and nothing is published.
3. The project's website is `www.rrmobile.io`. GitHub Pages serves it from this repo, which becomes public on GitHub.
4. The spec site is published under `www.rrmobile.io/docs`. Pages with `status: draft` are left out, as `pnpm docs:build` already does.
5. This replaces points 7 and 8 of decision 0014. The rest of 0014 stands.

## Consequences

- A `LICENSE` file has to be added before the repo goes public (decision 0014).
- A public repo shows `work/` and the whole history on GitHub, though the docs site never shows `work/`.
- The website is to live in `apps/website`. The plan for it and its demo is in `work/website/spec.md`.
