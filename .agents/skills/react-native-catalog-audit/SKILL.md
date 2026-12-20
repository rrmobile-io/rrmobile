---
name: react-native-catalog-audit
description: Audits how faithfully recordings of the React Native example app replay, on Android and on iOS. Opens every catalog row and row screen of apps/react-native in light, dark and right-to-left, one condition on each device, puts the phone beside the recording's replay, and lists every difference as an issue flagged to be fixed. Use when asked to audit, check or compare the React Native catalog or its replay, and after a change to the React Native SDK, the Android or iOS SDK, or the converter that changes what a replay shows.
---

# react-native-catalog-audit

The React Native example app in `apps/react-native` has a catalog of the elements of React Native and of the libraries apps use with it, one row each, and screens that some rows open. This skill opens each row and each screen on Android emulators and iOS simulators, records it with the SDK, replays the recording as the collector service does, and compares the two. What differs becomes a list of issues, each flagged to be fixed.

A run has two parts: a script that captures the phone and the replay of every row and puts each pair side by side, and a review that needs judgment: which differences are issues, how bad each one is, and where it comes from.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Get ready

1. Start the collector service, and leave it running: `pnpm --filter collector-service dev`. It listens at `http://localhost:4100`. The script uses its rrweb player, so `pnpm install` must have run.
2. Start Metro for the app, from `apps/react-native`, and leave it running. `apps/react-native/README.md` has the command. The app loads its JavaScript from Metro, so a run audits the JavaScript of this checkout.
3. Get the devices. A run gives each device one condition: light, dark or rtl. Three devices of each platform, one a condition, take a third of the time one device takes for all three.
   - Android: emulators of the same image and screen. Build the app's debug build and install it on each, as `apps/react-native/README.md` says, and run `adb -s <serial> reverse tcp:8081 tcp:8081` and `adb -s <serial> reverse tcp:4100 tcp:4100` on each. On a new emulator, open the app once and grant it local network access when Android asks, or with `adb -s <serial> shell pm grant io.rrmobile.demo.reactnative android.permission.ACCESS_LOCAL_NETWORK`: without it the app cannot reach Metro and sends nothing.
   - iOS: simulators of the same model and iOS version. Build the app once with a `-derivedDataPath` of your own and install the same build on each with `xcrun simctl install <udid> <derivedDataPath>/Build/Products/Debug-iphonesimulator/RRMobileDemo.app`. The first time a link opens the app, iOS asks whether to open it. Answer Open once on each simulator, or approve the app's own link before the run with `xcrun simctl spawn <udid> defaults write com.apple.launchservices.schemeapproval "com.apple.CoreSimulator.CoreSimulatorBridge-->rrmobiledemo" -string io.rrmobile.demo.reactnative` and restart the simulator.
   - Preferred languages and region must be the same on every device of a platform: a second language such as Arabic makes every line of text taller, and the pairs of one device then differ from those of another. On iOS compare `xcrun simctl spawn <udid> defaults read -g AppleLanguages`.
   - Use only devices the owner has agreed to. Ask before you create one or change its settings.
4. Google Chrome must be installed. The script runs it without a window. Pass `--chrome` or set `CHROME_PATH` for another Chrome or Chromium.
5. Note what you audit: the commit (`git rev-parse --short HEAD`), whether the working tree has changes, and each device with its OS version.

## Step 2: Capture

From the repo root, one run a platform:

```
node .agents/skills/react-native-catalog-audit/scripts/capture.mjs --platform android --devices <serial>=light,<serial>=dark,<serial>=rtl --out <folder>
node .agents/skills/react-native-catalog-audit/scripts/capture.mjs --platform ios --devices <udid>=light,<udid>=dark,<udid>=rtl --out <folder>
```

The script needs Node 22 or newer, and nothing else; set `ADB` when `adb` is not on the path. `--help` lists its options. The useful ones:

- `--devices` gives each device its condition. Light is the light theme, dark the system's dark mode, and rtl right-to-left layout in the light theme, which the script sets with React Native's own forced direction, stored in the app's preferences. Every device captures the whole catalog in its condition.
- `--sections TXT,INP` and `--rows TXT-12,PRG-02` narrow the run. A row named in `--rows` brings the screens it opens with it. `--no-screens` leaves the screens out.
- `--list` prints what would be captured and stops. Run it first.
- `--out` is the folder for the captures. Keep it outside this repo, for example in the system's temp folder, which is where the script makes one when you leave `--out` out. Running again with the same folder carries on where it stopped; `--again` captures again what it holds. An Android run and an iOS run may share a folder and run at the same time: each keeps its own manifest and summary.
- `--reset` puts the devices back in light, left to right, and captures nothing. A run does this itself when it ends.

A full run is about 260 captures a device. With three devices a platform it takes under an hour, so run it in the background. While it runs, the devices are busy. Do not use them for anything else. Make one run a platform at a time against a collector: a second run could take the first one's recordings.

For each capture the script:

1. opens the app afresh on the row's link, `rrmobiledemo://catalog/<section>/<row>`, which scrolls the row to the top, or on a screen's link, `rrmobiledemo://demo/<screen>`, and finds the recording that the app's start made;
2. waits until the recording settles: no new event for 1.5 seconds, or 12 seconds at most;
3. takes a screenshot of the device (`<row>.phone.png`);
4. converts the recording with the converter in this checkout, so a run audits that converter and not the collector's, then draws its last frame with the rrweb player the collector uses, at the size of the phone's screen, and takes a screenshot of it (`<row>.replay.png`);
5. puts the two side by side with what differs marked (`<row>.pair.png`).

A pair shows the phone, the replay, and the phone again with red squares where the average color of an 8-point square differs between the two. The status bar is not counted: the replay has none. The percentage in the pair's title is the share of squares that differ. It orders the review and proves nothing by itself: text drawn in the browser's fonts differs a little everywhere, while a wrong icon may differ by less than one percent.

`summary-<platform>.md` in the folder lists every capture, the highest percentage first, with these flags:

- **no recording**: the app sent no recording for the row. The app may have crashed, or a system prompt may cover it.
- **the link did not open its screen**: the recording never reached the row's screen.
- **kept changing**: the recording did not settle in 12 seconds. An animated row does this; anything else may record without end.
- **converter refused** and **converter warnings**: what the converter made of the recording.
- **no replay**: the player drew nothing.

## Step 3: Review every pair

Look at every pair, not only those with a high percentage. Open the pair picture. Open the phone and the replay pictures when you need more detail.

A full run is many pictures. Split the review by platform, condition and section among helpers that can read pictures, if you have them. Give each one its pairs, this step and the format of Step 4. Check every issue a helper reports against its pair yourself before you list it.

### What is not an issue

- The status bar, the home indicator and Android's navigation bar.
- Fonts. The replay draws text in the browser's fonts, so letters differ a little in shape and width. A line that breaks in another place is an issue only when text is cut, overlaps something or is missing.
- Masking that the privacy rules ask for. Every input's value is masked by default, so `*` in the replay is right. So are passwords, and texts that match a keyword or a pattern. Check what is masked against the privacy rules in `specs/platforms/react-native.md`, `specs/platforms/android.md` and `specs/platforms/ios.md`, and the row's own markers.
- What changes by itself: a clock, a timer, a counter, an animation, a spinner, a cursor, and the SDK section's live readout of events.
- What the specs list as a limit: the Limits of each page in `specs/features/` and what the platform pages say the SDKs do not record. Note these under "Limits seen", not under "To fix". A difference that an open question in `specs/open-questions.md` covers is listed with that question.

### What is an issue

- **Missing**: the phone shows something the replay does not.
- **Extra**: the replay shows something the phone does not, such as an empty picture box with an X, or a placeholder where the phone shows content.
- **Look**: a color, the corners, a border, a shadow, blur, opacity, a gradient or an icon differs.
- **Place**: a position, a size, the scroll position, an overlap, a clip or the order of what overlaps differs.
- **Text**: text is missing, cut, or in another style: weight, size, letter or line spacing, decoration, alignment, or direction in right-to-left.
- **Privacy**: the replay shows a text or value that the rules mask, or masks one that a marker unmasks.
- **Recording**: any flag in the summary.

### Where an issue comes from

For each issue, find the layer that is wrong:

- **App**: the phone itself looks wrong, such as two views on top of each other. The fix is in `apps/react-native`.
- **React Native SDK**: what `sdks/react-native` adds is wrong, such as a nativeID or a web view.
- **Android or iOS SDK**: the wireframe is wrong. Read it at `http://localhost:4100/api/recordings/<recording>/events` and find the view by its place and its text. React Native's views are recorded by the native SDKs, so most wireframe issues are theirs.
- **Converter**: the wireframe is right and the rrweb events are wrong. Read them with `?format=rrweb` added.
- **Player**: both are right and the replay still differs.

Say which spec rule the wireframe breaks, when one does. A difference that no rule covers is still an issue: say so.

### How bad it is

| Severity | Meaning                                                                                                                                                       |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| P1       | A privacy leak, or a recording that fails: no recording, a refused one, or no replay.                                                                         |
| P2       | Content missing or wrong: an element missing, a box with an X or a placeholder where the phone shows content, text missing or cut, the wrong scroll position. |
| P3       | The look differs: color, corners, shadow, spacing, text style.                                                                                                |
| P4       | Small: a few points off, an icon a little different.                                                                                                          |

One issue per cause. When the same difference shows on several rows, conditions or platforms, list it once with all of them.

## Step 4: Write the list

Write the list in the folder the project owner keeps audit results in, outside this repo. If you do not know which folder that is, ask. Never put the list in this repo: `AGENTS.md` keeps task lists out of it. Name it `react-native-catalog-audit-<date>.md`, with the date as `YYYY-MM-DD`. A second list on the same day ends in `-2`, a third in `-3`, so that each list stays as it was written.

Compare it with the latest earlier list in the same folder, if there is one:

- An issue seen again keeps its number and is flagged **still open**.
- An issue that was on the earlier list and whose rows were captured again and now match moves to "Fixed since the last run". An issue whose rows were not captured this time stays as it was.
- A new issue takes the next number and is flagged **to fix**.

Use this form:

```markdown
# React Native catalog audit, <date>

- Commit: <commit>, <clean or with changes>
- Android: <device>, Android <version>, <condition> on each of <n> emulators
- iOS: <device>, iOS <version>, <condition> on each of <n> simulators
- Captured: <n> of <m> on Android, <n> of <m> on iOS
- Compared with: <earlier list>, or none
- Totals: <n> to fix, <n> still open, <n> fixed

## To fix

### <number>. <row>: <what is wrong, in one line>

- Flag: to fix | still open
- Severity: P1 | P2 | P3 | P4
- Kind: Missing | Extra | Look | Place | Text | Privacy | Recording
- Seen in: <platforms>, <conditions>; also <other rows>
- Open with: `rrmobiledemo://<route>` in <condition>
- Phone: <what the phone shows>
- Replay: <what the replay shows>
- Layer: App | React Native SDK | Android SDK | iOS SDK | Converter | Player, and why
- Rule: <the spec rule it breaks, or "no rule covers it">
- Recording: <recording id>

## Fixed since the last run

## Limits seen

## Not checked
```

Order the issues by severity, then by section. Put no pictures in the list: the link and the recording are enough to see an issue again. Under "Not checked", name what the script did not open, such as sheets, menus and states a row reaches only by a tap, and what you did not review.

## Step 5: Report and tidy up

Tell the project owner how many issues there are of each severity, the worst few, and where the list is. Do not fix issues during the audit: each fix is a change of its own, with the spec rules it touches. Fix only what keeps the audit itself from running, in this skill or in the app's links.

The collector keeps every recording the run made. Once the list is written, delete those it does not name:

```
node .agents/skills/react-native-catalog-audit/scripts/capture.mjs --out <folder> --clean <list>
```

The capture folder can go too, once nobody needs its pictures.
