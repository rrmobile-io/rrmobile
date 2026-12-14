---
title: Getting started
description: What rrmobile records, how a recording goes from the app to a replay, and the steps to add it to an app.
status: accepted
---

# Getting started

rrmobile records what people see and do in a mobile app, and replays it in [rrweb](https://www.rrweb.io/)'s player.

::: warning Not published yet
No SDK is published yet. These pages show how each one is installed and used. Where a step is still pending, they say so.
:::

## How it works

1. **The SDK records structure, not screenshots.** It walks the app's UI and records each view: its position, size, style and text. It never takes a screenshot. An image from the network is recorded by its URL, and an icon by the paths it is drawn with. On iOS, where SwiftUI keeps no path for an icon, a small picture drawn in one color is recorded with its pixels, and no other picture is ([Platforms](/guide/platforms#ios)).
2. **The events go where you send them.** The recorder hands every event to a function in your app. The uploader, a separate module, sends them to a backend for you.
3. **The converter turns them into rrweb events.** Every SDK emits the same wireframe format. The converter turns it into rrweb events, and rrweb's own player replays the session in a browser.

What people type is masked before an event leaves the recorder, and so is text that looks private, such as an email address or a card number. See [Privacy](/guide/android#privacy).

## Steps

1. Check that your platform is covered: [Platforms](/guide/platforms).
2. Add the SDK to the app: [Install](/guide/install).
3. Start recording: [Record on Android](/guide/android).
4. Watch the recordings: [Replay](/guide/replay).

## What a replay shows

Besides views, text and styles, a replay shows:

- Icons and other vector drawings, by their paths: [Vector drawings](/features/001-vector-drawings).
- Checkboxes, switches, sliders and other controls as they looked: [Controls as they look](/features/002-controls-as-they-look).
- What a view draws in code, such as a chart or a divider: [Drawings made in code](/features/003-drawings-made-in-code).
- Web pages inside the app, recorded with rrweb: [Web views](/features/004-web-views).
