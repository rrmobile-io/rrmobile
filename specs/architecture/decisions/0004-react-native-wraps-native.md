---
title: "0004: React Native wraps the native SDKs"
description: The React Native SDK is a thin wrapper over the Android and iOS SDKs; Flutter stays independent.
status: accepted
date: 2026-12-11
---

# 0004: React Native wraps the native SDKs

## Context

A React Native screen ends up as native Android and iOS views, so recording it needs native code on both platforms. That code could be written again inside the React Native package, or the package could reuse the Android and iOS SDKs.

## Decision

1. The React Native SDK is a thin wrapper. It depends on the Android and iOS SDKs and adds a JavaScript API and React Native-specific handling.
2. This is the only exception to [decision 0002](/architecture/decisions/0002-no-shared-code).
3. The Flutter SDK stays fully independent. Flutter draws its own UI, so its SDK walks Flutter's own tree.

## Consequences

- Native capture code is not written twice.
- The React Native SDK can only record what the native SDKs can record. React Native renders Android Views and UIKit views, which are outside v1 ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)). This conflict is listed in [Open questions](/open-questions).
- The React Native SDK's releases follow the native SDKs' releases.
