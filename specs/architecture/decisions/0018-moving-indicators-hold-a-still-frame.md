---
title: "0018: Moving progress indicators hold a still frame"
description: A progress indicator that moves on its own holds one still frame of what it draws, and the replay turns a round one that shows no amount.
status: accepted
date: 2026-12-13
---

# 0018: Moving progress indicators hold a still frame

This record changes one consequence of [decision 0017](/architecture/decisions/0017-drawings-made-in-code): a progress indicator whose drawing changes on every frame no longer holds nothing. The rest of decision 0017 still holds.

## Context

Under decision 0017 a progress indicator that shows no amount holds nothing, because its drawing changes on every frame and would be sent again at every change. The replay draws an indicator of its own for it. In the Android example app that is a blue spinner on a grey ring and a flat grey bar, where the device shows the app's colours, Material 3's wavy bars and rings, and the morphing shapes of a loading indicator.

A wavy indicator that shows an amount moves as well: its wave travels along the bar while the amount stands still. Its drawing changes on every frame too.

The project owner chose on 2026-12-13 to keep a still frame of such indicators, and to have the replay turn the round ones.

## Decision

1. A progress indicator holds what it draws, also when it shows no amount.
2. What a progress indicator holds is read when it appears, once more one second later, and again whenever its value or its size changes. In between it keeps what it held, while its own animation moves on the device. The reading one second later keeps an animation from being held at its first frame, which can be nearly empty.
3. The replay turns a round progress indicator that shows no amount and holds children, steadily, once every 1.5 seconds. A linear one stands still.

## Consequences

- An endless indicator replays in the app's colours and shapes, but held still: round ones turn, and none changes its length or its shape.
- While its value and its size stay the same, a progress indicator sends a change at most once after it appears, however long it moves.
- A change in what an indicator draws that comes without a change of its value or size, such as a new colour, is recorded only when the value or the size changes next.
- The [rrweb mapping](/format/rrweb-mapping#controls) turns the round ones ([feature 002](/features/002-controls-as-they-look)).
