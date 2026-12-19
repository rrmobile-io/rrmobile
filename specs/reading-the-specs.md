---
title: How to read these specs
description: What each section of the specs holds, which pages are published, and what the status of a page means. Internal.
status: accepted
internal: true
order: 4
---

# How to read these specs

These pages are the specs, the source of truth that the code is built from. They live in `specs/` in the repo, and the docs site is built from them.

Not every page is published. A page in draft is published once it is accepted. An internal page, such as this one, a decision or a feature spec, is in the repo and in the local preview, never on the published site.

## Sections

| Section                                | What it holds                                                                                                    |
| -------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| [Guide](/guide/)                       | Getting started, install and recording on each platform, and replay                                              |
| [Principles](/principles)              | Rules that never bend                                                                                            |
| [Architecture](/architecture/overview) | How the parts fit together                                                                                       |
| [Decisions](/architecture/decisions/)  | What was decided, and why. Internal: in `specs/architecture/decisions/`                                          |
| [Wireframe format](/format/)           | The events every SDK emits                                                                                       |
| [SDK API](/api/)                       | The public API each SDK exposes                                                                                  |
| [Platforms](/platforms/android)        | Scope and rules per platform                                                                                     |
| [Features](/features/)                 | One page per feature, for the people who use rrmobile                                                            |
| [Feature specs](/feature-specs/)       | The rules and acceptance checks of each feature, written before it is built. Internal: in `specs/feature-specs/` |
| [Conformance](/conformance/)           | Shared test scenarios every SDK must pass                                                                        |
| [Open questions](/open-questions)      | What is not decided yet                                                                                          |
| [Glossary](/glossary)                  | Terms used across the specs                                                                                      |

## Page status

Every page carries a `status` in its frontmatter.

| Status        | Meaning                                                            |
| ------------- | ------------------------------------------------------------------ |
| `draft`       | Being written. Not published. Do not build from it without asking. |
| `accepted`    | Approved by the project owner. Code must match it.                 |
| `implemented` | Accepted, and at least one SDK ships it.                           |
| `deprecated`  | Kept for history. Do not build from it.                            |

## Internal pages

The pages in `specs/architecture/decisions/` are internal ([decision 0022](/architecture/decisions/0022-decisions-internal-docs-open-with-a-guide)). A page anywhere else is internal when its frontmatter has `internal: true` ([decision 0027](/architecture/decisions/0027-a-page-can-be-internal)). Either way the published site leaves it out, whatever its status, and the local preview marks it internal.
