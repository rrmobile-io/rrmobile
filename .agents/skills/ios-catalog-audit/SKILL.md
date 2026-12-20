---
name: ios-catalog-audit
description: Audits how faithfully recordings of the iOS example app replay. Opens every catalog row on the SwiftUI side and the UIKit side, in light, dark and right-to-left, puts the phone beside the recording's replay, and lists every difference as an issue flagged to be fixed. Use when asked to audit, check or compare the iOS catalog or the replay, and after a change to the iOS SDK or the converter that changes what a replay shows.
---

# ios-catalog-audit

The iOS example app in `apps/ios` has a catalog of every element of SwiftUI and of UIKit, one row each. This skill opens each row on a simulator, records it with the SDK, replays the recording as the collector service does, and compares the two. What differs becomes a list of issues, each flagged to be fixed.

A run has two parts: a script that captures the phone and the replay of every row and puts each pair side by side, and a review that needs judgment: which differences are issues, how bad each one is, and where it comes from.

Read `AGENTS.md` at the repo root first if you have not already.

## Step 1: Get ready

1. Boot one or more iPhone simulators of the same model and iOS version, and note their UDIDs (`xcrun simctl list devices booted`). Three take about a third of the time one takes. Their preferred languages and region must be the same: a second language such as Arabic makes every line of text taller, and the pairs of one simulator then differ from those of another. Compare `xcrun simctl spawn <udid> defaults read -g AppleLanguages` on each. Use only simulators the owner has agreed to; ask before you create one or change its settings. The script opens the app on each row with the app's `-startRoute` argument. It taps nothing and types nothing.
2. Start the collector service, and leave it running: `pnpm --filter collector-service dev`. It listens at `http://localhost:4100`. The script uses its rrweb player, so `pnpm install` must have run.
3. Build the app from this checkout and install the same build on every simulator. `apps/ios/README.md` has the build command. Build with a `-derivedDataPath` of your own, then install the app it built on each:

   ```
   xcrun simctl install <udid> <derivedDataPath>/Build/Products/Debug-iphonesimulator/RRMobileDemo.app
   ```

   The app records itself and sends to the collector at `localhost:4100` unless it is told otherwise.

4. Google Chrome must be installed. The script runs it without a window. Pass `--chrome` or set `CHROME_PATH` for another Chrome or Chromium.
5. Note what you audit: the commit (`git rev-parse --short HEAD`), whether the working tree has changes, the device and its iOS version.

## Step 2: Capture

From the repo root:

```
node .agents/skills/ios-catalog-audit/scripts/capture.mjs --devices <udid>,<udid>,<udid> --conditions light,dark,rtl --out <folder>
```

The script needs Node 22 or newer, and nothing else. `--help` lists its options. The useful ones:

- `--devices` takes the simulators, which share the captures: each takes the next one, whatever its condition. The app opens on one simulator at a time, until its recording has begun, so every recording belongs to the capture that waits for it. `--device` takes a single one.
- `--sides swiftui,uikit`, `--sections TXT,INP` and `--rows TXT-12,INP-U01` narrow the run. A row named in `--rows` brings the screens it opens with it.
- `--conditions light,dark,rtl`: light is the light theme, dark the dark theme, rtl right-to-left layout in the light theme.
- `--list` prints what would be captured and stops. Run it first.
- `--out` is the folder for the captures. Keep it outside this repo, for example in the system's temp folder, which is where the script makes one when you leave `--out` out. Running again with the same folder carries on where it stopped; `--again` captures again what it holds.

A full run is about 1,460 captures. It takes about two hours on one simulator and under an hour on three, so run it in the background. While it runs, the simulators are busy. Do not use them for anything else. Make one run at a time against a collector: a second run could take the first one's recordings.

For each capture the script:

1. opens the app on the row, in the condition, and finds the recording that the app's start made;
2. waits until the recording settles: no new event for 1.5 seconds, or 10 seconds at most;
3. takes a screenshot of the simulator (`<row>.phone.png`);
4. converts the recording with the converter in this checkout, so a run audits that converter and not the collector's, then draws its last frame with the rrweb player the collector uses, at the size of the phone's screen, and takes a screenshot of it (`<row>.replay.png`);
5. puts the two side by side with what differs marked (`<row>.pair.png`).

A pair shows the phone, the replay, and the phone again with red squares where the average color of an 8-point square differs between the two. The status bar is not counted: the replay has none. The percentage in the pair's title is the share of squares that differ. It orders the review and proves nothing by itself: text drawn in the browser's fonts differs a little everywhere, while a wrong icon may differ by less than one percent.

`summary.md` in the folder lists every capture, the highest percentage first, with these flags:

- **no recording**: the app sent no recording for the row. The app may have crashed.
- **kept changing**: the recording did not settle in 10 seconds. An animated row does this; anything else may record without end.
- **converter refused** and **converter warnings**: what the converter made of the recording.
- **no replay**: the player drew nothing.

It also lists the rows the script cannot open: those whose screen opens with a tap, such as a full-screen cover.

## Step 3: Review every pair

Look at every pair, not only those with a high percentage. Open the pair picture. Open the phone and the replay pictures when you need more detail.

A full run is many pictures. Split the review by condition, side and section among helpers that can read pictures, if you have them. Give each one its pairs, this step and the format of Step 4. Check every issue a helper reports against its pair yourself before you list it.

### What is not an issue

- The status bar and the home indicator.
- Fonts. The replay draws text in the browser's fonts, so letters differ a little in shape and width. A line that breaks in another place is an issue only when text is cut, overlaps something or is missing.
- Masking that the privacy rules ask for. Every input's value is masked by default, so `*` in the replay is right. So are passwords, and texts that match a keyword or a pattern. Check what is masked against the privacy rules in `specs/platforms/ios.md` and the row's own markers.
- What changes by itself: a clock, a timer, a counter, an animation, a spinner, a cursor, and the SDK section's live readout of events.
- What the specs list as a limit: the Limits of each page in `specs/features/` and what `specs/platforms/ios.md` says the SDK does not record. Note these under "Limits seen", not under "To fix". A difference that an open question in `specs/open-questions.md` covers is listed with that question.

### What is an issue

- **Missing**: the phone shows something the replay does not.
- **Extra**: the replay shows something the phone does not, such as an empty picture box with an X, or a placeholder where the phone shows content.
- **Look**: a color, the corners, a border, a shadow, blur or glass, opacity, a gradient or an icon differs.
- **Place**: a position, a size, the scroll position, an overlap, a clip or the order of what overlaps differs.
- **Text**: text is missing, cut, or in another style: weight, size, letter or line spacing, decoration, alignment, or direction in right-to-left.
- **Privacy**: the replay shows a text or value that the rules mask, or masks one that a marker unmasks.
- **Recording**: any flag in the summary.

### Where an issue comes from

For each issue, find the layer that is wrong:

- **App**: the phone itself looks wrong, such as two views on top of each other. The fix is in `apps/ios`.
- **SDK**: the wireframe is wrong. Read it at `http://localhost:4100/api/recordings/<recording>/events` and find the view by its place and its text.
- **Converter**: the wireframe is right and the rrweb events are wrong. Read them with `?format=rrweb` added.
- **Player**: both are right and the replay still differs.

Say which spec rule the wireframe breaks, when one does. A difference that no rule covers is still an issue: say so.

### How bad it is

| Severity | Meaning                                                                                                                                                       |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| P1       | A privacy leak, or a recording that fails: no recording, a refused one, or no replay.                                                                         |
| P2       | Content missing or wrong: an element missing, a box with an X or a placeholder where the phone shows content, text missing or cut, the wrong scroll position. |
| P3       | The look differs: color, corners, shadow, glass, spacing, text style.                                                                                         |
| P4       | Small: a few points off, an icon a little different.                                                                                                          |

One issue per cause. When the same difference shows on several rows or in several conditions, list it once with all of them.

## Step 4: Write the list

Write the list in the folder the project owner keeps audit results in, outside this repo. If you do not know which folder that is, ask. Never put the list in this repo: `AGENTS.md` keeps task lists out of it. Name it `ios-catalog-audit-<date>.md`, with the date as `YYYY-MM-DD`. A second list on the same day ends in `-2`, a third in `-3`, so that each list stays as it was written.

Compare it with the latest earlier list in the same folder, if there is one:

- An issue seen again keeps its number and is flagged **still open**.
- An issue that was on the earlier list and whose rows were captured again and now match moves to "Fixed since the last run". An issue whose rows were not captured this time stays as it was.
- A new issue takes the next number and is flagged **to fix**.

Use this form:

```markdown
# iOS catalog audit, <date>

- Commit: <commit>, <clean or with changes>
- Devices: <model>, iOS <version>, on <n> simulators
- Conditions: <conditions>
- Captured: <n> of <m> on the SwiftUI side, <n> of <m> on the UIKit side
- Compared with: <earlier list>, or none
- Totals: <n> to fix, <n> still open, <n> fixed

## To fix

### <number>. <row>: <what is wrong, in one line>

- Flag: to fix | still open
- Severity: P1 | P2 | P3 | P4
- Kind: Missing | Extra | Look | Place | Text | Privacy | Recording
- Seen in: <side>, <conditions>; also <other rows>
- Open with: `-startRoute <route>` and <condition arguments>
- Phone: <what the phone shows>
- Replay: <what the replay shows>
- Layer: App | SDK | Converter | Player, and why
- Rule: <the spec rule it breaks, or "no rule covers it">
- Recording: <recording id>

## Fixed since the last run

## Limits seen

## Not checked
```

Order the issues by severity, then by section. Put no pictures in the list: the route and the recording are enough to see an issue again. Under "Not checked", name what the script did not open and what you did not review.

## Step 5: Report and tidy up

Tell the project owner how many issues there are of each severity, the worst few, and where the list is. Do not fix issues during the audit: each fix is a change of its own, with the spec rules it touches.

The collector keeps every recording the run made. Once the list is written, delete those it does not name:

```
node .agents/skills/ios-catalog-audit/scripts/capture.mjs --out <folder> --clean <list>
```

The capture folder can go too, once nobody needs its pictures.
