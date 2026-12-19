---
title: "0029: A published page names no decision, and shows a link to an unpublished page as its text"
description: A published page never names a decision; in the published docs, a link to a draft or an internal page keeps its text and loses the link, and the website's link check fails on any link of the spec site that leads nowhere.
status: draft
date: 2026-12-19
---

# 0029: A published page names no decision, and shows a link to an unpublished page as its text

## Context

[Decision 0001](/architecture/decisions/0001-specs-in-the-repo) publishes a page once it is accepted, and [decision 0022](/architecture/decisions/0022-decisions-internal-docs-open-with-a-guide) leaves out the decisions and other internal pages. Both accept that a published page may still link to a page the site leaves out: the build ignores those links.

On 2026-12-19, 66 links on 8 published pages led to a page that was not found. One of them is the link to decision 0019 in the Purpose of [Web pages in web views](/features/004-web-views). The website's link check counted those links and did not fail.

The same day the project owner asked that no published page mention a decision at all, by a link or by its name: the decisions are internal. Nine published pages named one, 22 times.

## Decision

1. In the published docs, a link to a page the site leaves out keeps its text and loses the link. Such a page is a draft, an internal page such as a decision, or a template. The docs build does this as it renders each page (`specs/.vitepress/pages.mjs`).
2. The page's Markdown keeps the link. The repo and the local preview, which shows drafts and internal pages, show it as a link. When the page it leads to is published, the link is published too, with no change to the page that holds it.
3. The docs build fails on any other link of a page that leads nowhere. The website's link check fails on such a link too, in the spec site under `/docs` as in the website's own pages.
4. A published page names no decision, by a link or by its number, such as "decision 0019". It says what it needs from the decision in its own words. A draft may name decisions; they come out before it is accepted. The repo check fails on a published page that names one.
5. This replaces the last consequence of decision 0001 and the second consequence of decision 0022. [Decision 0027](/architecture/decisions/0027-a-page-can-be-internal), a draft, says the same for internal pages.

## Consequences

- No link in the published docs leads to a page that is not found, and no published page names a decision. A link to a draft shows the draft's name as plain text.
- A draft can link to a decision, and any page can link to the principles or another internal page. A link to a draft appears once the draft is published; a link to an internal page never does.
- When the project owner accepts a draft that names a decision, the repo check stops the commit until the names come out.
- A link written in HTML in a page, or in a Vue component of the docs theme, is not changed. The link check fails on it when it leads nowhere.
- The Markdown copy of each page and `llms-full.txt`, written for LLMs, hold the page's Markdown as it is, links to unpublished pages included.
