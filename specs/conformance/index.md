---
title: Conformance
description: Shared test scenarios that every rrmobile SDK must pass. Not specified yet.
status: draft
---

# Conformance

The SDKs share no code, so shared tests are what prove they behave the same. **The scenario format is not specified yet.**

## The idea

A conformance scenario has three parts:

1. **A screen**, described without reference to any toolkit: what is on it and how it is laid out.
2. **Interactions**: what the user does, in order.
3. **Expected output**: the wireframe events an SDK must emit.

Each SDK builds the screen in its own toolkit, replays the interactions and compares what it emitted with the expected output. The converter has its own scenarios: wireframe events in, rrweb events out.

## To be designed

- The file format for scenarios, and where the files live.
- How a screen is described so that each toolkit can build it.
- How strict the comparison is. Positions and fonts differ slightly between platforms, so some values need a tolerance.
- Which scenarios are required for each release.

## First scenarios to write

- A screen with text, a button and an image.
- A text input, to check default masking.
- A per-view masking override, both on and off.
- A scrolling list.
- Navigation from one screen to another.
- A custom event.
- Content that becomes a placeholder, such as a map or a video.
- A web view showing a recorded page, with an input and a frame ([feature 004](/features/004-web-views)).

## Options from data

`specs/conformance/options-from-data.md` lists settings and the options they become ([Options](/api/options#options-from-data)). The tests of every SDK read it.

## Example apps

The example apps in `apps/` grow toward the same set of screens, so these scenarios can be tried by hand on every platform.
