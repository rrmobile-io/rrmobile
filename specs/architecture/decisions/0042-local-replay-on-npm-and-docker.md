---
title: "0042: The collector is published as local-replay, to npm and as a Docker image"
description: The collector, the tool that receives and replays recordings on a developer's own computer, is published as `local-replay`, an npm package and a Docker image, and only that computer can reach it unless the developer says otherwise.
status: draft
date: 2026-12-26
---

# 0042: The collector is published as local-replay, to npm and as a Docker image

## Context

A developer who adds an SDK has nowhere to send a recording until they have a backend and a replay page. The collector in `apps/collector-service` is that place, for development. It ran as Vite's dev server only, so using it meant cloning this repo and installing its packages.

On 2026-12-26 the project owner chose to publish it, in which forms, where the image is kept, who can reach it by default, and its name.

## Decision

1. The collector is published as an npm package, started with `npx`, and as a Docker image. The image holds the files of the npm package, so there is one build.
2. The package is one JavaScript file and the files of the page, with every dependency built in. It carries their licenses.
3. The image is kept in GitHub's registry, `ghcr.io/rrmobile-io`, for Intel and ARM.
4. Its name is `local-replay`: `@rrmobile/local-replay` on npm, and `ghcr.io/rrmobile-io/local-replay` for the image. Its source stays in `apps/collector-service`. The guide and the tool say `local-replay`; the documents of this repo may say collector.
5. It has no login. It listens on the developer's own computer only. `--host` opens it to the network, and the collector then says that anyone there can open the recordings.
6. It answers to `localhost`, to addresses and to the computer's own name, and to another name only when `--allowed-host` gives it. It takes recordings from web pages with the same names only. An app that is not a web page is not held to this.
7. It has a version of its own, from 0.1.0. A release is a `local-replay-v` tag, and the npm package is staged and approved as in [decision 0028](/architecture/decisions/0028-converter-on-npm).
8. It is a tool for development. A backend for the recordings of real users is each app's own.

## Turned down

- **`collector`.** It says what the tool does inside, and not what a developer gets.
- **`replay`.** rrweb's `@rrweb/replay` is its player as a library, so people would expect the same here.
- **`replay-local`.** `local-replay` reads more naturally, and matches the title of the page, "rrmobile local replay".
- **`replay-dev`.** It reads as an unfinished version of a package called `replay`.
- **`cli`.** rrweb's is a tool for its cloud. This is one command, and a later command-line tool can take it in.

## Consequences

- A developer sees their own app replay with one command, and the guide can say so in one page.
- The collector carries the converter of the commit it is built from. A new converter reaches its users with the collector's next version.
- The image is public as soon as the release workflow ends, because GitHub's registry has no step for the owner to approve. Pushing the tag is that approval.
- No SDK depends on the collector.
