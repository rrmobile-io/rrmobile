---
title: "0014: Versions, license and working name"
description: Each platform's recorder and uploader share one version and are published together; platforms and the converter are versioned apart; the license is MIT; rrmobile is a working name.
status: draft
date: 2026-12-11
---

# 0014: Versions, license and working name

Points 7 and 8 are replaced by [decision 0020](/architecture/decisions/0020-name-and-public-site): `rrmobile` is the final name, and the spec site is published at `www.rrmobile.io/docs`.

## Context

[Decision 0009](/architecture/decisions/0009-repo-tooling-and-releases) sets one release tag per component and leaves open whether the components share a version number. [Decision 0012](/architecture/decisions/0012-uploader-wraps-recorder) adds an uploader module on every platform. The license, the final name and the home of the spec site were open as well.

## Decision

1. On each platform, the recorder and its uploader share one version number and are published together, under that platform's tag from decision 0009.
2. Android, iOS, Flutter and React Native each have their own version number. A release of one does not force a release of another.
3. The converter has its own version number.
4. What the components have in common is the [format version](/format/versioning). An SDK and the converter say which format versions they understand.
5. The uploader for the rrweb Cloud protocol lives in this repo, inside each SDK's folder under `sdks/`. It is a separate artifact from the recorder, so an app can use the recorder alone.
6. The project is licensed under the MIT license, the license rrweb uses.
7. `rrmobile` is a working name. Until a final name is chosen, the Android SDK uses the placeholder package `com.example.rrmobile`, and nothing is published.
8. The spec site is not hosted. It is read on the reader's own machine with `pnpm docs:dev`.

## Consequences

- One tag per platform covers that platform's recorder and uploader.
- The final name and the package names have to be chosen before the first release. Changing them then is one rename. See [Open questions](/open-questions).
- The `LICENSE` file at the repo root has the same MIT text as rrweb's and, like rrweb's, names the project's contributors as the copyright holder.
- Hosting the spec site is decided again when someone other than the project owner needs to read it.
