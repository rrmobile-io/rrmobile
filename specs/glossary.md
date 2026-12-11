---
title: Glossary
description: Terms used across the rrmobile specs.
status: draft
order: 3
---

# Glossary

| Term                     | Meaning                                                                                                                              |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------ |
| **Session**              | One continuous recording of a user in an app.                                                                                        |
| **Wireframe**            | The recorded description of one piece of UI: what kind it is, where it sits and how it looks. It holds no pixels.                    |
| **Wireframe format**     | The schema of the events every SDK emits. Defined in [Wireframe format](/format/).                                                   |
| **Converter**            | The program that turns wireframe-format events into rrweb events for replay.                                                         |
| **Placeholder**          | A labelled box of the right size that stands in for content with no structure to record, such as a map, a video or a camera preview. |
| **Masking**              | Replacing recorded content with a neutral stand-in so the real value never leaves the device.                                        |
| **Callback**             | The function an app gives the SDK to receive events as they are produced.                                                            |
| **Uploader plugin**      | An optional add-on that takes events from the callback and sends them to a backend.                                                  |
| **Conformance scenario** | A shared test: a described screen and interactions, plus the wireframe events an SDK must produce for them.                          |
| **Example app**          | A small app in `apps/` that installs an SDK from this repo and records itself, for trying and testing that SDK.                      |
| **Toolkit**              | A UI framework an SDK can record: Jetpack Compose, Android Views, SwiftUI, UIKit, Flutter.                                           |
