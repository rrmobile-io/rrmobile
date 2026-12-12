---
title: Glossary
description: Terms used across the rrmobile specs.
status: draft
order: 3
---

# Glossary

| Term                     | Meaning                                                                                                                                                                                             |
| ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Session**              | One visit of a user to the app. It starts when the app starts, or when the app returns after a long time in the background. The uploader gives each session a recording ID.                         |
| **Wireframe**            | The recorded description of one piece of UI: what kind it is, where it sits and how it looks. It holds no pixels.                                                                                   |
| **Wireframe format**     | The schema of the events every SDK emits. Defined in [Wireframe format](/format/).                                                                                                                  |
| **Converter**            | The program that turns wireframe-format events into rrweb events for replay.                                                                                                                        |
| **Placeholder**          | A labelled box of the right size that stands in for content with no structure to record, such as a map, a video or a camera preview.                                                                |
| **Drawing**              | A picture recorded as paths with their colours: a vector drawing such as an icon, or what a view draws in code. See [Drawings](/format/wireframes#drawings).                                        |
| **Still frame**          | What a progress indicator that moves on its own holds between readings: what it drew when it was last read. See [decision 0018](/architecture/decisions/0018-moving-indicators-hold-a-still-frame). |
| **Masking**              | Replacing recorded content with a neutral stand-in so the real value never leaves the device.                                                                                                       |
| **Callback**             | The function an app gives the SDK to receive events as they are produced. In the SDK API it is the `emit` option.                                                                                   |
| **Uploader plugin**      | A separate module that wraps the recorder, supplies `emit`, creates the recording ID and sends events to a backend. Also called an uploader. It is not a record plugin.                             |
| **Recording ID**         | The random ID an uploader gives a recording. A backend stores a recording's events under it. See [Uploader](/api/uploader#recording-id).                                                            |
| **Conformance scenario** | A shared test: a described screen and interactions, plus the wireframe events an SDK must produce for them.                                                                                         |
| **Example app**          | A small app in `apps/` that installs an SDK from this repo and records itself, for trying and testing that SDK.                                                                                     |
| **Toolkit**              | A UI framework an SDK can record: Jetpack Compose, Android Views, SwiftUI, UIKit, Flutter.                                                                                                          |
| **Recorder**             | The core of an SDK: the part that `record` starts. It watches the UI and hands events to `emit`.                                                                                                    |
| **Recording**            | Everything a recorder emits between one call to `record` and the matching `stop`. One session can hold more than one recording.                                                                     |
| **Full snapshot**        | An event that describes the whole UI at one moment. A replay can start from it.                                                                                                                     |
| **Incremental event**    | An event that describes one change or interaction since the last full snapshot.                                                                                                                     |
| **Checkout**             | A full snapshot taken in the middle of a recording, so a replay can start there without the earlier events.                                                                                         |
| **Custom event**         | An event the developer adds to a recording, with a tag and a payload of their own.                                                                                                                  |
| **Annotation**           | A caption or a timeline marker the developer adds to a recording for the replay to show.                                                                                                            |
| **Marker**               | What a developer attaches to a view to block, ignore, mask or unmask it, or to give the recorder an image's URL. The privacy markers are the mobile form of rrweb's class names.                    |
| **Blocking**             | Recording a view as a placeholder and nothing else. Nothing inside it is recorded.                                                                                                                  |
| **Record plugin**        | An add-on passed to `record` that adds events to a recording or changes events before `emit`. Not an uploader.                                                                                      |
| **rrweb parity**         | The page that lists every part of rrweb's recording interface and what rrmobile does with it.                                                                                                       |
| **Identifier**           | The name a developer gives a view for testing, such as a Compose test tag. Selectors and masking keywords are matched against it.                                                                   |
| **Selector**             | An option that applies block, ignore or mask to every view whose identifier matches.                                                                                                                |
| **Screen**               | What the user sees as one page of the app. Its name is carried by meta events.                                                                                                                      |
| **Point**                | The unit of every position and size in the format: dp on Android, pt on iOS, logical pixels in Flutter.                                                                                             |
| **Root wireframe**       | The wireframe at the top of a full snapshot. It stands for the app's window area, and its children are the app's windows.                                                                           |
| **Scrolling wireframe**  | A view wireframe whose content moves. Its children are positioned in the content, and scroll events report how far the content has moved.                                                           |
