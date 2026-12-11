---
title: "0007: Default masking: typed input and keyword matches"
description: Text inputs are masked by default, keyword matches mask other text, and developers can override per view.
status: accepted
date: 2026-12-11
---

# 0007: Default masking: typed input and keyword matches

## Context

A session recording can pick up private data. The default behavior, before a developer configures anything, decides how safe the SDK is out of the box and how useful the first replay looks.

## Decision

1. Text inputs are masked by default.
2. Other text is masked when it matches certain keywords.
3. A developer can override masking on any view, turning it on or off.

## Consequences

- Labels and buttons are readable in a replay by default, and typed values are not.
- The keyword list and what it is matched against are not decided. See [Open questions](/open-questions).
- Masking MUST happen on the device, before an event reaches the callback.
- Every SDK needs the same per-view override in its API, and the [conformance scenarios](/conformance/) need masking cases.
