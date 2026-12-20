---
name: catalog-audit
description: Audits the catalog of the Android example app against its replay. Opens every section of the Compose or the Views catalog on a device, scrolls through it, compares what the screen shows with what the recorder sent, and lists what differs so it can be fixed. Use when asked to audit, check or compare the catalog with its recording, after a change to the Android recorder, and before a release of the Android SDK.
---

# catalog-audit

The catalog in `apps/android` shows every kind of UI the Android SDK has to record, once in Compose and once in Android Views. This skill walks through it on a device and finds where the replay differs from the screen.

Read `AGENTS.md` at the repo root first if you have not already.

The audit finds problems. It fixes none. Its findings are notes, so they are never written into this repo: give them to the project owner in your report.

## Step 1: Get ready

1. Start the collector service: `pnpm --filter collector-service dev`. It answers at `http://localhost:4100`.
2. Start an emulator, or connect a device. Nothing else should be using it.
3. Build and install the app's debug build, from `apps/android`: `./gradlew :app:assembleDebug`, then `adb install -r app/build/outputs/apk/debug/app-debug.apk`.
4. Recording must be on in the app's settings, and the collector's address must be `http://localhost:4100`, which is how the app starts. The script runs `adb reverse` itself.

## Step 2: Run the script

```sh
node .agents/skills/catalog-audit/scripts/audit.mjs run --toolkit views
node .agents/skills/catalog-audit/scripts/audit.mjs run --toolkit compose
```

Add `--serial <device>` when more than one device is connected, `--sections TXT,SEL` to audit some sections, and `--out <folder>` to choose where the files go. The folder must be outside this repo. With no `--out` it is a new folder in the system's temporary folder, and the script prints its path.

For each section the script opens it from a fresh start of the app, so each section has a recording of its own. It then scrolls to the end one page at a time. On each page it saves a screenshot and the wireframes as they stand, and compares the two. It writes `report-<toolkit>.md`, a list of findings by section with a link to each replay.

A section takes about a minute. The whole catalog of one toolkit takes about twenty.

What the script finds:

| Finding                  | Means                                                                                 |
| ------------------------ | ------------------------------------------------------------------------------------- |
| `text-missing`           | A text the device shows is in no wireframe                                            |
| `text-missing-or-masked` | The same, in a tree that holds masked text. The text may have been masked on purpose  |
| `empty-image`            | An image with no address, no paths and no pixels. The replay draws an empty box       |
| `placeholder`            | A placeholder, with its label. Right for a map or a blocked view, wrong for most else |
| `no-snapshot`            | The recording has no full snapshot                                                    |
| `log-error`              | The app crashed, or the recorder reported an error, while the section was open        |

The script reads text and structure. It cannot see color, size, place or shape. Step 3 is for those.

## Step 3: Compare by eye

The script cannot tell that a gradient became one color, that a mark sits in the wrong corner, or that a paragraph lost its indent. Look at each section yourself, with a browser tool for the replay.

For each section:

1. `node .agents/skills/catalog-audit/scripts/audit.mjs open --toolkit views --section TXT`. It prints the address of the replay. Open it in the browser and choose **Live**.
2. `node .agents/skills/catalog-audit/scripts/audit.mjs capture --name txt-1`. It saves a screenshot of the device and prints its path, with the script's findings for this page.
3. Look at the screenshot and at the replay side by side, row by row. Each row has its ID on a black label, such as `TXT-04`: name findings by it.
4. `node .agents/skills/catalog-audit/scripts/audit.mjs scroll`, wait for the replay to follow, and repeat from 2 until the page stops moving.

Look for:

- something on the screen that the replay lacks, or the other way round
- a different color, size, weight, alignment, corner, border or shadow
- a thing in a different place, or cut off differently
- a control in a different state: checked, selected, disabled, its value
- an empty box or a placeholder where the screen shows a picture or a drawing
- text that is masked and should not be, or is not masked and should be

A row that says what it expects, such as a row of the SDK section that masks or blocks something, is right when the replay does what the row says.

Rows that move, such as the animations, cannot be compared from one screenshot. Compare what stays still, and say that the motion was not checked.

## Step 4: Sort the findings

Check each finding against the specs before you call it a bug:

1. Read the limits of the feature: `specs/platforms/android.md`, and the "Limits" and "Errors and edge cases" of the feature's pages in `specs/features/` and `specs/feature-specs/`.
2. A difference the specs name as a limit is a **known limit**. List it apart, once, with the page that names it.
3. A difference the specs do not name is a **bug**: the recorder, the converter or the spec is wrong.
4. A finding of the script that is right as it is, such as a text masked on purpose, is **expected**. Leave it out, and count how many there were.

## Step 5: Report

Give the project owner one list. Do not fix anything in this step, and do not write the list into the repo.

For each bug:

- the row ID and the toolkit, such as `TXT-12 (Views)`
- what the screen shows and what the replay shows, in one sentence each
- the Android version of the device
- which part looks wrong, if you can tell: the recorder, the converter, the spec or the app
- the address of the replay

Then the known limits, one line each, and what you could not check: sections skipped, rows that move, other Android versions.

End by asking the owner which bugs to fix. Fix a bug only when asked, and as a change of its own: the spec first when the behavior changes, then the code and a test.
