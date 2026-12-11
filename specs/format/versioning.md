---
title: Versioning
description: How the wireframe format's version is carried in a recording, what may change without a new version and what may not.
status: draft
order: 3
---

# Versioning

The wireframe format has one version number. The converter and every SDK say which versions they understand.

## The version number

1. The version is a whole number. The first version is 1.
2. Every [meta event](/format/events#meta) carries it in `data.rrmobile.version`. A recording that is cut at a checkout therefore still says which version it is.
3. While these pages are drafts, version 1 can still change. It is fixed when the first SDK is released.

## Changes that keep the version

These add to the format without breaking a reader that does not know them:

- a new optional property on a wireframe or in an event's `data`;
- a new style property;
- a new [placeholder](/format/wireframes#placeholder) label;
- a new reserved plugin name, or a new payload version of one, such as `rrmobile/lifecycle@2`.

## Changes that need a new version

- A new wireframe type, or a new required property.
- A property that is removed or renamed, or whose meaning or unit changes.
- A new event `type` or `source`.
- A change to how coordinates, IDs or scrolling work.

## Rules for a reader

The converter is the main reader of the format.

1. A reader MUST ignore a property it does not know.
2. A reader MUST treat a wireframe type it does not know as a [placeholder](/format/wireframes#placeholder) of the same position and size.
3. A reader MUST pass on a plugin event it does not know without changing it.
4. A reader that meets a version it does not support MUST say so and MUST NOT guess.

## Rules for an SDK

1. An SDK emits exactly one version of the format, and says which in every meta event.
2. A released SDK version never changes the format version it emits.

## rrweb's numbers

The format takes its `type`, `source` and interaction numbers from rrweb ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)). If a new rrweb release changes the meaning of a number that rrmobile uses, the format needs a new version. [rrweb parity](/api/rrweb-parity) is where such a change is noticed.
