---
title: "0028: The converter is published to npm as @rrmobile/converter"
description: "The converter is published to npm as @rrmobile/converter, starting at 0.1.0; a converter-v tag stages each release through trusted publishing, and the project owner approves it with 2FA."
status: draft
date: 2026-12-19
---

# 0028: The converter is published to npm as @rrmobile/converter

The names in points 1 and 3 are replaced by [decision 0039](/architecture/decisions/0039-packages-named-record-upload-and-convert): the package is `@rrmobile/convert`, and a release is a `convert-v` tag.

## Context

[Decision 0013](/architecture/decisions/0013-converter-typescript-library) makes the converter one npm package, and [decision 0014](/architecture/decisions/0014-versions-license-and-working-name) gives it a version of its own. Its name was left pending, with `@rrmobile/converter` as the working name, and nothing was published. Replaying a recording outside this repo meant copying the converter's source.

npm can trust a GitHub workflow by its repo and file name, through GitHub's OIDC token, so that the workflow holds no npm token (trusted publishing). It can also take a version staged, not published, until a maintainer approves it with 2FA (staged publishing). Both are set on a package that already exists.

On 2026-12-19 the project owner chose the converter's name, how a release reaches npm, how the first version is published, and the first version.

## Decision

1. The converter is published to npm as `@rrmobile/converter`, a public package in the scope of the npm organization `rrmobile`. Later JavaScript packages of the project, such as the React Native SDK, can join the scope.
2. The first version is `0.1.0`. It is below 1.0 because the look of placeholders, empty images and controls that hold nothing is not designed yet, so the output may still change.
3. A release is a tag such as `converter-v0.1.1` on `main` ([decision 0009](/architecture/decisions/0009-repo-tooling-and-releases)). A GitHub workflow stops unless the tag names the version in the package's `package.json` and points at a commit on `main`. It runs the type check and the tests, packs the package and stages it on npm.
4. A staged version is not published. The project owner approves it on npmjs.com, or with `npm stage approve`, with 2FA. Nothing reaches the people who install the converter without that step.
5. The workflow holds no npm token. npm trusts it through GitHub's OIDC token, by the repo and the workflow's file name, and allows it to stage and not to publish. The package allows no token to publish. The job that can ask for the OIDC token installs nothing and runs no code of the project or its dependencies: another job tests and packs the package, without that permission, and hands on the tarball. The workflow pins every action to the commit of a release and restores no build state from an earlier run.
6. The project owner publishes `0.1.0` by hand, from the release commit, because trusted publishing is set on a package that exists. Every later version comes from the workflow. The project owner published `0.1.0` this way on 2026-12-19.
7. The published package holds the built JavaScript and its type declarations, the README and the license. From 0.2.0 the built JavaScript is also there as one file that sets a global, for a page that loads the converter with a script tag. Inside the repo the package keeps pointing at its source, and pnpm puts the published `exports`, `main` and `types` in place when it packs.

## Consequences

- An app's replay page or backend installs the converter from npm instead of copying it. The guide's [Replay](/guide/replay) page says how, once 0.1.0 is published.
- Each version is published once. npm does not let a version be used again, so a mistake in a release is fixed by the next version.
- A version the workflow stages carries provenance: npm shows that it was built by that workflow from that commit. `0.1.0`, built by hand, has none.
- npm drops a trusted publisher that has not published within 2 days of being added. The project owner adds it right before the first release the workflow stages.
- `sdks/convert/DEVELOPMENT.md` says how a release and the first version are made. `sdks/convert/README.md` is the package's page on npm, so its links are full addresses, and it names nothing internal.
