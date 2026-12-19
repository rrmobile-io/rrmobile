---
title: "0027: A page can be internal on its own"
description: "A spec page with `internal: true` in its frontmatter is left out of the published docs, like the decisions; the page on how to read the specs and the principles are internal."
status: draft
date: 2026-12-19
---

# 0027: A page can be internal on its own

This record adds to point 1 of [decision 0022](/architecture/decisions/0022-decisions-internal-docs-open-with-a-guide): besides the decisions, a single page can be internal. The rest of 0022 stands.

## Context

The home page of the docs ended with two sections for the people who work on rrmobile: how to read the specs, with a table of their sections, and what the status of a page means. On the published site they read as out of place after the guide. On 2026-12-19 the project owner asked for them to be internal only.

Decision 0022 makes a page internal by its folder, `specs/architecture/decisions/`. The two sections belong to no such folder.

The same day the project owner asked that the principles never be in the published docs either, like the decisions. The principles page is a draft, so it was not published, but it would have been once accepted.

## Decision

1. A spec page with `internal: true` in its frontmatter is internal, as the decisions are: the published docs leave it out whatever its status, and the local preview shows it, marked internal.
2. The two sections move from the home page to an internal page of their own, [How to read these specs](/reading-the-specs).
3. The principles, `specs/principles.md`, are internal too.
4. An internal page stays in the repo, which is public, like every other page.

## Consequences

- The published home page says what rrmobile is and where to start.
- `pnpm docs:build` leaves out drafts, the decisions and pages marked `internal: true`. The repo check accepts `internal: true` and no other value.
- A link from a published page to an internal one is published as its text ([decision 0029](/architecture/decisions/0029-unpublished-links-as-text)).
