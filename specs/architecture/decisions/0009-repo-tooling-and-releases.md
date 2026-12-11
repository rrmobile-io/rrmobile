---
title: "0009: Repo tooling and release tags"
description: One repo with pnpm workspaces and no monorepo framework; each SDK uses its platform's build tool; a root Package.swift and prefixed tags handle releases.
status: accepted
date: 2026-12-11
---

# 0009: Repo tooling and release tags

## Context

The repo holds four SDKs in four languages, a converter and the spec site ([decision 0001](/architecture/decisions/0001-specs-in-the-repo)). Monorepo frameworks such as Turborepo and Nx are built around JavaScript packages that depend on each other. The SDKs share no code ([decision 0002](/architecture/decisions/0002-no-shared-code)), and Gradle, Xcode and Flutter already have their own incremental builds and caching.

Swift Package Manager adds two constraints. It expects `Package.swift` at the root of a git repository, and it reads plain version tags such as `1.2.0` for the whole repository.

## Decision

1. The repo stays a single repo. It uses no monorepo framework: no Turborepo, Nx or Bazel.
2. pnpm is the only JavaScript package manager. pnpm workspaces cover the JavaScript parts: the spec site, the converter and the React Native SDK.
3. Each SDK is built with its platform's own tool:

   | SDK          | Build tool            |
   | ------------ | --------------------- |
   | Android      | Gradle                |
   | iOS          | Swift Package Manager |
   | Flutter      | Flutter and pub       |
   | React Native | pnpm                  |

4. A `justfile` at the repo root holds the commands that span the repo, once real build commands exist.
5. The iOS SDK's `Package.swift` lives at the repo root and points into `sdks/ios`.
6. Release tags:

   | Component    | Tag                   |
   | ------------ | --------------------- |
   | iOS          | `1.2.0`               |
   | Android      | `android-v1.2.0`      |
   | Flutter      | `flutter-v1.2.0`      |
   | React Native | `react-native-v1.2.0` |
   | Converter    | `converter-v1.2.0`    |

   Plain version tags belong to the iOS SDK, because Swift Package Manager reads them.

7. CI builds only what changed, using path filters per component.

## Consequences

- No wrapper `package.json` files around Gradle, Xcode or Flutter projects.
- The root `Package.swift` is the one iOS file outside `sdks/ios`.
- Nobody may push a plain version tag for anything but an iOS release.
- Whether all SDKs share one version number is not decided. See [Open questions](/open-questions).
- If the JavaScript side grows to many packages that depend on each other, this decision should be revisited.
