---
title: Open questions
description: Things that are not decided yet. Check here before building.
status: draft
order: 2
---

# Open questions

If a task depends on one of these, stop and ask the project owner. When a question is answered, record the answer as a [decision](/architecture/decisions/) or in the relevant spec, and remove it from this page.

## Blocking

1. **React Native needs Android Views and UIKit.** React Native renders its screens as native Android Views and UIKit views. v1 records only Jetpack Compose and SwiftUI ([decision 0008](/architecture/decisions/0008-v1-scope-and-order)), so the React Native wrapper ([decision 0004](/architecture/decisions/0004-react-native-wraps-native)) has nothing to record until the native SDKs support Views and UIKit. Either those toolkits join v1, or React Native waits.
2. **How does the iOS SDK read a SwiftUI screen?** SwiftUI has no public view tree to walk. This needs a prototype before the iOS platform spec can be accepted.
3. **The wireframe format itself.** See the list in [Wireframe format](/format/).

## Scope and order

4. In what order do iOS, Flutter and React Native follow Android?
5. Minimum OS versions for iOS, Flutter and React Native.
6. Performance budget: how much CPU, memory and data may recording use?

## Privacy

7. Which keywords trigger masking, and what are they matched against: the visible text, the field's hint or label, or its identifier?
8. Are image URLs subject to masking? They can carry tokens or point at private content.

## Images

9. How does an SDK learn an image's URL? Image libraries usually hand the view a decoded bitmap, so this needs per-library hooks or a tag set by the developer.

## Delivery

10. Does the custom uploader for the project owner's backend live in this repo or in a separate one?
11. What is the uploader plugin interface: batching, compression, retry, offline storage?

## Converter and replay

12. What language is the converter written in, and where does it run: in the browser at replay time, or on a server?
13. Does the converted output have to play in the unmodified rrweb player?

## Project

14. Final name and package names for each SDK.
15. Open-source license.
16. Where is the private spec site hosted, and behind what sign-in?
17. Do all SDKs share one version number, or does each have its own? The tag scheme in [decision 0009](/architecture/decisions/0009-repo-tooling-and-releases) allows either.
