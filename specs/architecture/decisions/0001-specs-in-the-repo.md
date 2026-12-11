---
title: "0001: Specs live in the repo and are published from it"
description: One repo holds the specs and all SDK code; the specs folder is also the docs site source.
status: accepted
date: 2026-12-11
---

# 0001: Specs live in the repo and are published from it

## Context

The project needs one description of what is being built that coding agents can read while developing, that people can read as a website, and that other people's LLMs can read too.

## Decision

1. One repo holds the specs and all SDK code.
2. `specs/` is the source of truth. It is plain Markdown and is also the source of the docs site.
3. The site is built with VitePress.
4. The site is private for now and becomes public later.
5. Other LLMs read the specs through `llms.txt` and the Markdown copy of each page. An MCP server comes later, once the specs have settled.
6. A page with `status: draft` appears only in the local preview. It is published once it is `accepted`.
7. Plans, task lists and notes live in `work/` and are never published.

## Consequences

- A code change and its spec change can land in the same commit.
- VitePress has no built-in MCP server, so the MCP server is something this project builds and hosts later.
- A private site needs sign-in protection at the host. The host is not chosen yet.
- Published pages may link to drafts that the published site leaves out.
