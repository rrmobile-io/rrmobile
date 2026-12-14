---
title: "0022: Decisions are internal, and the docs open with a guide"
description: The published docs leave out the decision records and open with a getting started guide of platforms, install and integration; the decisions stay in the repo and in the local preview.
status: accepted
date: 2026-12-14
---

# 0022: Decisions are internal, and the docs open with a guide

## Context

The docs at www.rrmobile.io/docs publish every accepted page ([decision 0001](/architecture/decisions/0001-specs-in-the-repo), point 6). Most accepted pages were decision records, so the docs read as the project's record of its choices, not as a way to use it. Someone who comes from the website wants to know which platforms rrmobile covers, how to install an SDK and how to add it to an app.

On 2026-12-14 the project owner asked for the decisions to be internal, and for the docs to show a platform overview, getting started and install instead, with pending where an SDK is not published yet. The owner accepted the first guide pages the same day.

## Decision

1. The pages in `specs/architecture/decisions/` are internal. The published docs leave them out, whatever their status. The local preview shows them, in a group marked internal. They stay in the repo, which is public, and remain the record that agents and contributors read.
2. `specs/guide/` holds the pages for people who use rrmobile: getting started, platforms, install, recording on each platform, and replay. In the docs they come right after the overview, followed by the features.
3. A guide page says only what the specs define. Where something is not decided or not published, such as the package names and the first release, it says pending and does not guess.
4. The guide does not link to internal pages or to drafts. The website links into the guide and the features, not to decisions.
5. This adds to point 6 of decision 0001: a page is published when it is accepted and not internal.

## Consequences

- The guide follows the [SDK API](/api/) and the platform pages. A change to either changes the guide in the same change.
- A link from a published page to a decision, such as in a feature spec, leads nowhere on the public site. The build ignores such links, as it does links to drafts.
- When an SDK is published, its section of the install page replaces pending with the real package and version.
