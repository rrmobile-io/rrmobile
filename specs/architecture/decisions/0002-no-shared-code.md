---
title: "0002: No shared code between SDKs"
description: Each platform SDK is written natively and independently; the spec keeps them consistent.
status: accepted
date: 2026-12-11
---

# 0002: No shared code between SDKs

## Context

A cross-platform SDK can share a core written once (for example in Kotlin Multiplatform or Rust) or be written separately for each platform. Recording a UI tree is almost entirely platform-specific work.

## Decision

1. Each SDK is written in its platform's own language, with no shared codebase at any level.
2. The spec keeps the SDKs consistent: the wireframe format, the SDK API contract and the conformance scenarios.
3. The React Native SDK is the one exception. See [decision 0004](/architecture/decisions/0004-react-native-wraps-native).

## Consequences

- No cross-language build tooling, and each SDK feels native to its platform.
- Anything hard in the output format would be written four times. This is why the format is kept simple and the hard mapping lives in one converter ([decision 0003](/architecture/decisions/0003-wireframe-format-and-converter)).
- Nothing but the spec and the conformance scenarios stops the SDKs from drifting apart, so both must be precise and kept current.
