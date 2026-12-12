---
title: "0010: The SDK API follows rrweb's record API"
description: Every SDK's public API follows rrweb's record API, with mobile names where rrweb's name only fits a mouse or a web page, and the specs track one named rrweb release.
status: draft
date: 2026-12-11
---

# 0010: The SDK API follows rrweb's record API

## Context

Replay uses the rrweb player ([decision 0003](/architecture/decisions/0003-wireframe-format-and-converter)), so the people who use rrmobile already work with rrweb. rrweb's recording interface is small and stable: one `record` call, a set of options and a few methods. rrweb 2.4.0 is the current stable release.

The SDK API could be designed from nothing, or it could follow rrweb's. The project owner wants it to match rrweb's latest release and to stay up to date with it.

## Decision

1. The public API of every SDK follows rrweb's recording interface: the `record` call, its options and its methods, with rrweb's types and defaults wherever the concept exists on mobile.
2. An option or method keeps rrweb's name, unless that name only fits a mouse or a web page. Such a name gets a mobile name: `sampling.mousemove` becomes `sampling.touchMove`.
3. Every part of rrweb's recording interface is listed in [rrweb parity](/api/rrweb-parity), with what rrmobile does with it. That page holds the table that maps each rrweb name to its rrmobile name. A difference from rrweb MUST be recorded there with its reason.
4. The specs track one named rrweb release. A skill in `.agents/skills/rrweb-sync` compares the tracked release with rrweb's latest, and a weekly check in CI runs it and opens an issue when rrweb has moved.
5. Where an accepted decision and rrweb disagree, the decision wins. Today that covers delivery ([0005](/architecture/decisions/0005-callback-and-uploader-plugins)), pixels ([0016](/architecture/decisions/0016-vector-drawings-by-their-paths)) and default masking ([0007](/architecture/decisions/0007-default-masking)).

## Consequences

- A developer who knows rrweb can read an rrmobile setup with the help of one short name table.
- Options that only make sense for a web page, such as `slimDOMOptions`, are listed as not applicable and are not part of the API.
- Every new rrweb release needs its new names checked against the name table by a person or an agent. The script only reports what changed.
- This decision covers the API. The events are covered by [decision 0011](/architecture/decisions/0011-rrweb-event-envelope).
