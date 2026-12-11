---
title: "0013: The converter is a TypeScript library for the unmodified rrweb player"
description: The converter is one TypeScript package that runs in a browser or in Node, and its output plays in the rrweb player as it is.
status: draft
date: 2026-12-11
---

# 0013: The converter is a TypeScript library for the unmodified rrweb player

## Context

[Decision 0003](/architecture/decisions/0003-wireframe-format-and-converter) gives the project its own wireframe format and a converter that turns it into rrweb events. It leaves open what the converter is written in, where it runs, and how close to plain rrweb its output has to be.

rrweb and its player are written in TypeScript. The project owner's backend speaks the rrweb Cloud protocol ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)), so recordings may also be played by tools the project does not control.

## Decision

1. The converter is written in TypeScript and published as one npm package.
2. It is a library with no ties to a browser or to a server. It MUST run both in a replay page and in Node.
3. Where it runs is the choice of whoever uses it. The specs do not fix it.
4. Its output MUST play in the unmodified rrweb player. It is plain rrweb events; any styles the replay needs travel inside those events.
5. What rrweb cannot show is left out of the output. The wireframe events still hold it.

## Consequences

- The converter is a pnpm workspace package in `sdks/converter`, beside the SDKs. It is not an SDK: no SDK imports it, and it imports none ([decision 0009](/architecture/decisions/0009-repo-tooling-and-releases)).
- A recording can be stored as wireframe events and converted when it is played, so a converter fix improves recordings that already exist.
- The output shows one pointer. A second finger, which the format records with `pointerId`, is not shown.
- A device frame, several fingers or a drawn keyboard would need a replay plugin. None is planned for v1.
