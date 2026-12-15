---
title: Android Views
description: How the Android recorder reads View hierarchies, recognizes widgets and joins them to Compose and web views.
status: draft
platforms: [android]
---

# Android Views

## Purpose

A checkout can have a list built with Views, a Compose summary and a native payment button inside that summary. [Decision 0021](/architecture/decisions/0021-android-views-and-uikit-in-v1) puts both toolkits in one recorder. It must record each widget once and keep the same privacy rules on either side of a toolkit boundary.

## Behavior

### One tree

1. The recorder MUST start at each app window in [draw order](/format/wireframes#root). Read the window's content once, even when it contains no Compose root. A `ViewGroup` owns its children until a rule below delegates the subtree or stops traversal.
2. At a Compose root the View reader MUST hand the subtree to the Compose reader. At an `AndroidView` the Compose reader MUST hand the hosted View back. Neither reader walks the other toolkit's hosting internals. Carry the parent, coordinate transform, clip and inherited privacy across each boundary. Keep a wrapper's own box when it has a style, clip, identifier or touch target.
3. Read laid-out Views on the main thread. The recorder MUST skip detached, invisible and fully transparent branches. An empty wrapper MUST NOT hide a visible child that it does not clip. Keep laid-out children outside the viewport of an ordinary scrolling container. Never ask an adapter to create or bind a row.
4. Use [parent-relative coordinates](/format/wireframes#coordinates) in dp. Apply translation once and keep the full child box under a clip. Respect Z and child drawing order, falling back to child index for ties when the custom order is unavailable. For [touches](/platforms/android#touches), search the last complete tree front to back with the same clips and transforms. A touch inside a blocked box targets that box.
5. Follow the two [scrolling rules](/format/wireframes#scrolling). A `ScrollView` or `HorizontalScrollView` keeps children in content coordinates and emits scroll offsets through the final position. A `RecyclerView` or `ListView` clips its rows and emits UI changes for their positions and membership. It has no scroll offsets.
6. Both readers MUST share one [ID registry](/format/wireframes#ids) for the recording. Keep the same ID for the lifetime of a View. Separate instances get distinct IDs even if they compare equal. Resource IDs and adapter positions cannot identify a wireframe. Give a widget's synthetic children, such as a button label, their own stable IDs.
7. On reuse, read the current markers and content again. Remove stale properties using the [UI change rules](/format/events#ui-change). If the wireframe type changes, remove and add it with the same ID. A late image result from an earlier binding MUST NOT update the current one.
8. The main thread MUST NOT wait for a worker or dispatch a second draw. Compare complete readings on the [recorder thread](/platforms/android#threads). Discard an interrupted walk and keep the previous complete tree as the baseline. Retry on the next eligible reading even if no further draw occurs.

### Markers and privacy

1. A developer applies a marker with `View.setTag(key, true)` and clears it with `View.setTag(key, null)`. The proposed keys in the recorder's `R.id` are `rrmobile_block`, `rrmobile_ignore`, `rrmobile_mask` and `rrmobile_unmask`. The recorder MUST leave the unkeyed tag alone. If both mask and unmask are set on one View, mask wins.
2. Use the static test name in the String tag `rrmobile_identifier`. Otherwise use the entry name of the View's app resource ID if available. Omit the identifier if neither exists. Never derive it from a label, accessibility description, input value, row key or URL. The app MUST clear or replace binding-specific tags on reuse.
3. Resolve blocking before reading content or delegating a subtree. A blocked group MUST yield a single `blocked` placeholder without an identifier or children. Do not invoke content callbacks for that group. A registered web view inside it MUST stop recording the page even when outside the viewport. Discard any queued page content for that binding. Only [feature 004](/features/004-web-views) can supply page events.
4. Apply the [privacy rules](/api/privacy#which-control-wins) to the original View before splitting it into wireframes. A generated label must still match its View's keyword and selector rules. Mask text and input values before plugins or `emit`. Ignore suppresses input changes. The value in a snapshot still follows the masking rules.

### Inputs

1. Read the class and variation separately from Android's [`InputType`](https://developer.android.com/reference/android/text/InputType). A text password, visible password, web password, number password or field with `PasswordTransformationMethod` MUST be a `password` input. Showing the password on screen does not unmask it. Only an unmask marker on the field itself can do that.
2. For other editable fields, choose the first applicable [input kind](/api/options#input-kinds): email or web email → `email`, number → `number`, phone → `tel`, URI → `url`, search action → `search`, multiline → `textarea`, otherwise `text`. A single-choice `Spinner` uses `select`.
3. Record an input's displayed hint separately from its value. Never copy a value into a text child. For a `Spinner`, use the displayed label as the value and skip the selected item's internal Views. Apply both the label's privacy rules and the input's, keeping the stricter result. If the label is blocked or cannot be read safely, leave the value empty.

### Widget classification

Use the first matching row after blocking. Include subclasses. Recognize hosts by their fully qualified class or a superclass without linking the provider library. Never infer a role from a label or accessibility description. Only the group and toolkit rows delegate traversal. A widget's appearance can still produce child wireframes.

| View, in order                                                      | Representation                                                                                                                                       |
| ------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| `WebView`                                                           | One `web` leaf if registered for recording under [feature 004](/features/004-web-views), otherwise a `web` placeholder. Never walk its children.     |
| `com.google.android.gms.maps.MapView` or `com.mapbox.maps.MapView`  | A `map` placeholder.                                                                                                                                 |
| `androidx.camera.view.PreviewView`                                  | A `camera` placeholder.                                                                                                                              |
| `VideoView` or `androidx.media3.ui.PlayerView`                      | A `video` placeholder.                                                                                                                               |
| `SurfaceView` or `TextureView` without a known role                 | A `drawing` placeholder. A surface alone does not identify a video.                                                                                  |
| Compose root                                                        | Delegate once as above.                                                                                                                              |
| `EditText`, editable `TextView`, password field or `Spinner`        | `input` with the kind and value defined above.                                                                                                       |
| `RadioButton`, `Switch` or `androidx.appcompat.widget.SwitchCompat` | `radio` or `switch` with `checked`.                                                                                                                  |
| `CheckBox`, `ToggleButton`, other `CompoundButton`                  | `checkbox` with `checked`.                                                                                                                           |
| `SeekBar`                                                           | `slider` with its current value, `min` and `max`.                                                                                                    |
| `RatingBar`                                                         | Record its supported appearance, otherwise a `drawing` placeholder. It is not a progress indicator.                                                  |
| Other `ProgressBar`                                                 | `progress` with shape and normalized value. Omit the value for indeterminate progress.                                                               |
| `Button`, then other `TextView`                                     | A styled `view` with a `text` child for a button; `text` for a plain label. Keep a wrapper when needed for padding, decoration or a distinct target. |
| `ImageButton` or `ImageView`                                        | `image` with the displayed fit. Keep the surrounding button box when it is a separate target.                                                        |
| Remaining `ViewGroup`                                               | `view` and its children, following the scrolling rules above.                                                                                        |
| Remaining `View`                                                    | Record its supported style or drawing. A known custom drawing with no recordable content becomes a `drawing` placeholder. Otherwise use a `view`.    |

1. Apply [feature 002](/features/002-controls-as-they-look) to control appearance. Preserve state and the disabled flag. If only the label is readable, place it beside a childless control so the replay draws the control. Changes to `checked` and slider values are input events. Changes to progress and appearance are UI changes.
2. Use the widget's [range](https://developer.android.com/reference/android/widget/ProgressBar) with a minimum of zero before API 26. For determinate progress, clamp `(progress - min) / (max - min)` to [0, 1]. Use zero for an empty range. Use `circular` for a round indicator and `linear` otherwise.
3. An image MAY carry a network address in the keyed String tag `rrmobile_image_url`. Follow [image URL privacy](/api/privacy#image-urls). Clear the marker when loading starts or fails and set it only for the current picture. A transform returning null gives a placeholder. Never look for addresses in arbitrary tags, files or drawable internals. Use `cover` for `CENTER_CROP`, `fill` for `FIT_XY` and `contain` otherwise as an approximation. An image without a known address or a supported vector stays an empty image box.
4. Supported vectors and drawings MUST use [feature 001](/features/001-vector-drawings) and [feature 003](/features/003-drawings-made-in-code). The recorder MUST NOT call an arbitrary View's `draw` or `onDraw`, read surface pixels or capture a bitmap. It MUST NOT depend on a map SDK or image loader.

## Format and API

Use existing [wireframes](/format/wireframes), [events](/format/events), [privacy controls](/api/privacy) and [WebView registration](/api/web-views). At each meta event use `android` as the platform and `views`, `compose` or `mixed` for the content toolkits in that snapshot. Window wrappers and toolkit hosts alone do not count as app content.

The [Android recorder](/platforms/android) keeps its current Compose dependency in one artifact for this proposal. A Views-only app therefore gets Compose too. There is no new record option, event type or player extension.

### Example: one checkout update

A customer turns on a switch (ID 8) and the progress bar (ID 12) moves from 25% to 75%. The next complete reading produces these two changes. The example shows just the `data` of each incremental event.

```json
{ "source": 5, "id": 8, "text": "", "isChecked": true }
```

```json
{
  "source": 0,
  "removes": [],
  "adds": [],
  "texts": [],
  "attributes": [{ "id": 12, "attributes": { "value": 0.75 } }]
}
```

The progress value stays numeric in the wireframe. The [converter](/format/rrweb-mapping#controls) handles the HTML representation.

## Errors and edge cases

- A missing resource name does not prevent capture. If privacy cannot be established, block the affected branch. If a widget's appearance cannot be read, keep safe geometry and state only.
- An unrecognized provider wrapper follows the group rule. An app that needs to suppress the whole group marks it blocked. UI outside a known map host, such as a sibling recenter button, is still recorded.
- Dropping a walk MUST NOT allow stale web events, image results or unmasked text into a later binding.

## Out of scope

- Capturing map tiles, decoding photos, replaying arbitrary Canvas commands or interpolating on the device.
- Changing the sampling defaults, setting device budgets or deciding whether a native mask reaches the page. See [open questions](/open-questions).

## Acceptance checks

- [ ] AV01. Given a Views-only screen with a native button, the snapshot contains the button and its label. Put it inside Compose inside a View. The label still appears once and one press produces a single down/up pair.
- [ ] AV02. Scroll a container by 100 dp. A child at content `y: 125` stays at 125 in the tree and appears 25 dp below the viewport's top. It is not added again. When two translated children overlap, the topmost one inside the clip wins the hit test.
- [ ] AV03. Rebind a visible product row to a masked item and clear the product tags. The same View keeps its ID. Its old text, identifier and URL disappear even if the previous image finishes loading later. The recorder creates no rows and emits no list scroll event.
- [ ] AV04. Given an ancestor unmask, a password, an ignored field and a blocked group, the password stays masked, the ignored field produces no input changes and the group exposes only its placeholder.
- [ ] AV05. Toggle a switch beside a radio button, a checkbox and a slider. Verify the [checkout update](#example-one-checkout-update) for controls with no recorded children. The slider emits an input event with its new value as text. The radio and checkbox retain distinct types.
- [ ] AV06. Given a marked picture, a rejected URL and an unmarked bitmap, only the approved transformed address is recorded. No bitmap is read.
- [ ] AV07. Given a map, a custom chart without paths and a sibling button, the recorder emits two labelled placeholders and a working touch target, without executing drawing code.
- [ ] AV08. Load the same allowed page in a registered web view and an unregistered one. Only the registered one produces page events. Move it under a blocked ancestor outside the viewport. No pending page content passes the block.
- [ ] AV09. Cancel a walk halfway through a fling. No false removals appear. After the fling, replay reaches the observed final position even if the last reading was interrupted.
- [ ] AV10. Give two fields the same resource ID. Each has a distinct wireframe ID. An unmask on their parent never reveals a visible or numeric password in a snapshot or input event.
- [ ] AV11. Put an ordinary label inside a Compose mask and a Compose label inside a masked View. Both are masked at `emit`. Blocking either host leaves one placeholder for that subtree.
- [ ] AV12. Select an item in a `Spinner`. The snapshot contains one `select` input. With default options, the selection is masked in both the snapshot and the subsequent input event. No child repeats it.
