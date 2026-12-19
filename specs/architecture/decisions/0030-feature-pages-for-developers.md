---
title: "0030: Feature pages are for developers, and each feature's spec is internal"
description: Each feature has a page for the people who use rrmobile, in plain words, and an internal spec with the same number and name that holds its rules and acceptance checks.
status: draft
date: 2026-12-19
---

# 0030: Feature pages are for developers, and each feature's spec is internal

## Context

A feature page was the feature's spec: numbered rules with MUST, SHOULD and MAY, the format and API it uses, its edge cases, what is out of scope and its acceptance checks. The published docs showed it as it was. A developer who wanted to know what a replay shows of a web view read the checklist that tests the SDKs. Code and tests cite the rules by number, such as "feature 004, rule 19".

On 2026-12-19 the project owner asked that the feature pages be public and readable for developers, and that the specs move to pages of their own: in `specs/feature-specs/`, internal, for every feature at once.

## Decision

1. Each feature has two pages with the same number and name: a feature page in `specs/features/` and a spec in `specs/feature-specs/`.
2. The feature page is for the people who use rrmobile. It says what the feature shows in a replay, how it works, what the app has to do, what privacy does to it, and its limits, in plain words, with code and a diagram where they help. It has no MUST, SHOULD or MAY and no rule numbers. It is published once it is accepted.
3. The spec holds the feature's purpose, its numbered rules, the format and API it uses, its errors and edge cases, what is out of scope and its acceptance checks. It is internal: the published docs leave it out whatever its status, and the repo and the local preview show it.
4. Code, tests and other specs cite a rule as "feature spec 004, rule 19", and link to the spec. A rule keeps its number.
5. A new feature starts with both pages, from their templates, in draft. It is built once its spec is accepted. When its behavior changes, the spec changes, and so does the feature page where a developer would see the difference.
6. The repo check fails when a feature has no spec or a spec has no feature page, and when a feature page uses MUST, SHOULD or MAY.

## Consequences

- The six features were split on 2026-12-19. Each spec holds its feature's former page word for word, with its status, and its links to other features lead to their specs. Each feature page was written new, from its spec.
- The acceptance checks leave the published docs with the specs.
- A published page that cites a rule, such as a platform page, shows the spec's name as plain text ([decision 0029](/architecture/decisions/0029-unpublished-links-as-text)).
- The feature page on web views has a diagram of the app, the bridge and the page, drawn by the docs theme.
- `AGENTS.md` says where a feature's spec is and how a new feature starts, and both templates follow this decision.
