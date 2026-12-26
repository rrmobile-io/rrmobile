# Security policy

rrmobile records what happens in an app, so a problem that exposes private data matters as much as one that lets an attacker in. Please report both privately.

## Report a problem

[Open a private report](https://github.com/rrmobile-io/rrmobile/security/advisories/new) on GitHub. Only you and the maintainers can see it. Do not open an issue or a pull request for it: those are public.

Please include:

- the platform, the version of the SDK and, for a problem in a replay, the version of `@rrmobile/convert`
- what is exposed, or what an attacker could do
- the steps or the code that show it, with made-up data only

Leave out real users' data, API keys and recordings of real people, even in a private report.

## What to report here

- Text, an image or a view that the app's settings mask or block, and that a recording still shows.
- A recording that goes anywhere the app did not send it.
- A recording or web page that can run code in the player or in the app.
- A way to read or change someone else's recordings in the live demo on [www.rrmobile.io](https://www.rrmobile.io).
- A secret in this repo or in a published package.

This covers the Android, iOS, React Native, Flutter and Kotlin Multiplatform SDKs, the converter, `local-replay` and the website. For a problem in rrweb itself, see [rrweb's repository](https://github.com/rrweb-io/rrweb).

A replay that looks wrong but exposes nothing is a bug: use the [bug report](https://github.com/rrmobile-io/rrmobile/issues/new/choose).

Please do not load-test the live demo or try to take it down, and stop as soon as you see data that is not yours.

## What happens next

A maintainer answers in the report, and may ask you for more. When the problem is confirmed, it is fixed in a new version, and the advisory is published with that version. It credits you, unless you prefer to stay unnamed.

## Supported versions

Fixes go into the newest version of each package. Before you report, please check that the problem is still there in that version.
