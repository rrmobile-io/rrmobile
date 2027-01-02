# Android SDK

Records Jetpack Compose screens and Android Views as wireframe events, in one SDK and one tree ([decision 0021](../../specs/architecture/decisions/0021-android-views-and-uikit-in-v1.md)). Specs: [`specs/platforms/android.md`](../../specs/platforms/android.md) and, for Views, [`specs/feature-specs/007-android-views.md`](../../specs/feature-specs/007-android-views.md).

The artifacts are `io.rrmobile.android:record`, `io.rrmobile.android:record-compose` and `io.rrmobile.android:upload`, on Maven Central ([decision 0025](../../specs/architecture/decisions/0025-android-names-and-maven-central.md)). The first version, 0.1.0, was released on 2026-12-19, with the artifacts `recorder` and `uploader`; from 0.2.0 they are `record` and `upload`, and what reads Compose is `record-compose` ([decision 0040](../../specs/architecture/decisions/0040-the-android-compose-reader-is-its-own-artifact.md)).

## Modules

| Module              | What it is                                                                                                                                                                                                                  |
| ------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `record`            | The recorder: reads the UI and hands events to the app's callback. It reads Android Views itself, and nothing in it reads Compose.                                                                                          |
| `record-compose`    | The recorder's part for Jetpack Compose: the reader of a Compose tree, the Compose markers and `RecordedWebView`. It depends on `record` and on Compose UI 1.10, and an app with Compose screens adds it.                   |
| `upload`            | The uploader: wraps the recorder and sends its events to a backend with the rrweb Cloud protocol. Spec: [`specs/api/uploader.md`](../../specs/api/uploader.md).                                                             |
| `bom`               | No code. The BOM `io.rrmobile.android:bom`: one version for the three above ([decision 0041](../../specs/architecture/decisions/0041-a-bom-for-android-and-kotlin-multiplatform.md)). A new released module is added to it. |
| `views-only`        | Not released. Instrumented tests that run the recorder and the uploader in an APK with no Compose, no AppCompat and no Material Components.                                                                                 |
| `compose-no-reader` | Not released. An instrumented test that runs the recorder in an APK that has Compose and not `record-compose`: a Compose screen is a placeholder there.                                                                     |

## What it records and sends

The whole recorder API of [`specs/api/`](../../specs/api/recorder.md):

- `RRMobile.record` and `recordAsFlow`, the stop handle, `takeFullSnapshot`, `setScreenName`, `addCustomEvent` and `addAnnotation`.
- A meta event and a full snapshot of every window, then UI change, scroll, input, touch, touch move and viewport resize events, and the lifecycle and keyboard plugin events.
- Every wireframe type: `view`, `text`, `input`, `checkbox`, `radio`, `switch`, `slider`, `progress`, `image`, `web` and `placeholder`.
- Style: background color, linear and radial gradients, border, corner radius, clip, opacity, elevation, rotation and scale. A clip drawn as a rounded rectangle path, such as the mask of a Material carousel item, keeps its corners and the part of the box it leaves.
- Vector drawings, such as icons, as their paths, colors and tint ([feature 001](../../specs/features/001-vector-drawings.md)), also when they sit among the letters of a text.
- What a view draws in code, such as a divider, a chart or the track of a slider, as paths ([feature 003](../../specs/features/003-drawings-made-in-code.md)).
- Controls as they look: a checkbox, switch, slider or other control keeps its state and holds what it shows ([feature 002](../../specs/features/002-controls-as-they-look.md)).
- Text: color, size, weight, italic, generic font family, alignment, line height, letter spacing, decoration, shadow, gradient fill, line breaks, spans and links. A text that is sized to fit its box has the size it was drawn at, and a text that was cut short is recorded as the screen showed it, ellipsis included. The meta event names the font the device draws each family with.
- Web views ([feature 004](../../specs/features/004-web-views.md)): `RRMobile.recordWebView`, `RRWebView` and the `RecordedWebView` composable, which is in `record-compose`, record the page with rrweb, which the SDK's script loads into each page of a listed origin. The page needs JavaScript. Any other WebView is a `web` placeholder.
- Privacy: the `rrBlock`, `rrIgnore`, `rrMask` and `rrUnmask` modifiers, which are in `record-compose`, and the same markers for a view, selectors, keywords, patterns, password inputs, the mask functions and `rrImageUrl` with `transformImageUrlFn`.
- Every option: checkouts, sampling, record plugins, `errorHandler`, `emitExecutor`, `includePii` and `inlineIconSize`.

The whole uploader API of [`specs/api/uploader.md`](../../specs/api/uploader.md): `RRMobileUpload.start`, `stop`, `getRecordingId`, `addCustomEvent`, `addAnnotation`, `addMeta` and `addPageviewMeta`. It sends over a WebSocket and falls back to POST, from a queue in memory. `allowedRedirects` says which redirects it follows, and it stores and sends no cookie.

An entry for a guest, the package `io.rrmobile.android.guest`: another recorder puts its own UI into a recording of this SDK's, and names the native views inside it, which this SDK reads and places there, web views included. The Flutter SDK uses it for Flutter's screens ([feature spec 012](../../specs/feature-specs/012-flutter-on-android-and-ios.md), and the section "A guest" of the platform page). It is not part of the public API.

What Compose cannot supply is listed in the spec.

## Android Views

The recorder walks every window the user can see from its root view, so not the window of an activity that another one covers ([feature 007](../../specs/features/007-android-views.md)). A screen that mixes Views and Compose is one tree: a `ComposeView` is recorded in its place by the Compose rules, an `AndroidView` composable by the rules for Views, and a marker on either holds for what is inside it.

What is recorded of a view:

- Its box, where it is drawn (`translationX` and `translationY` included), its rotation and scale, `alpha`, elevation where its outline casts a shadow, and what it cuts off: `clipToOutline`, children that reach outside it, and `clipToPadding`. Children are listed in the order they are drawn.
- Its background and foreground, without pixels. A drawable draws into a canvas that writes each call down: a plain box becomes style, a `GradientDrawable`'s gradient a `backgroundGradient`, any other drawing an image with its paths, and a layer list, an inset, a state list or a ripple is read part by part. A picture, such as a bitmap or a vector drawable, is never drawn into that canvas: as a background it is left out, and in an `ImageView` or beside a text it is an empty image box.
- Small one-color pictures ([feature 005](../../specs/features/005-small-one-color-pictures.md)): a vector drawable that is drawn in one color and no larger than `inlineIconSize` points (36 by default; `0` turns it off) is an image with a PNG `data:` URL as its `src`, wherever a view shows it: in an `ImageView`, beside a text, in an `ImageSpan`, as a background or a foreground, or as the mark of a check box or a radio button, which then holds it. To find out whether it is one color, the recorder draws a copy of that one drawable into a bitmap of its own, as large as it is drawn, and throws the bitmap away when it is not. It never draws the app's drawable, a view or the screen, and never reads a bitmap, a PNG or any other picture, whatever its size. Nothing of this is done in a masked or a blocked view. Each drawable is drawn once for each size, state and tint, and icons that look the same share one PNG.
- A `TextView` as a text: what the screen shows, its box, line breaks, style and spans, the drawables beside it and its hint. A span that draws in place of letters, such as an `ImageSpan`, is an inline box.
- An `EditText` as an input with its kind and its value, a password input whatever else it says, and a `Spinner` as a `select`.
- An `ImageView` as an image, in the box the scale type puts the picture in.
- A control, told by its class, with its state: a `Switch` or `SwitchCompat` (Material's two included) as a switch, a `RadioButton` as a radio button, any other `CompoundButton` such as a `CheckBox`, a `ToggleButton` and a checkable `Chip` as a checkbox, a `SeekBar` and Material's `Slider` as a slider, and a `ProgressBar`, Material's progress indicators and a `RatingBar` that only shows a rating as a progress indicator. A control holds what it shows: its button, track and thumb drawables, or what it draws in code. When one of them cannot be read, such as a thumb that is a vector drawable in two colors, it holds nothing and the replay draws a control of its own. A control with a text is a view that holds the text and the control. A progress indicator keeps a still frame, as in Compose, and a view that is not enabled has `disabled`. A `RangeSlider` is recorded as what it draws.
- What a view draws in its own `onDraw`, as a drawing behind the views inside it. The code runs into the canvas that writes each call down, for a view of the app's own or of a library, such as Material's `Slider` and the dividers of a `RecyclerView`. A text and a picture drawn in code are left out.
- The label of Material's `TextInputLayout` and the title of its `CollapsingToolbarLayout` as texts, where and as large as the library draws them, with the line under a filled text field and the scrim of the collapsing toolbar.
- `ScrollView`, `HorizontalScrollView`, `NestedScrollView` and any view that has scrolled as scrolling wireframes. `RecyclerView`, `ListView` and `GridView` as clipped views whose items come and go.
- `SurfaceView`, `TextureView`, a `MapView`, CameraX's `PreviewView` and a `WebView` whose page is not recorded as placeholders.

The markers of a view, each in three ways that mean the same:

```kotlin
view.rrBlock()      // rrIgnore(), rrMask(), rrUnmask(); pass false to take one off
image.rrImageUrl("https://example.com/a.png")
view.rrIdentifier("total")
```

```xml
<TextView android:tag="rr-mask" ... />

<LinearLayout ...>
    <tag android:id="@id/rr_block" android:value="true" />
</LinearLayout>
```

From Java the functions are the static methods of `RRViews`, such as `RRViews.rrBlock(view)`.

A view's identifier, which selectors and keywords are matched against, is the name of its `android:id`, such as `account_number` for `@+id/account_number`. `rrIdentifier`, or the keyed tag `@id/rr_identifier`, gives it another one. A view that Android marks as sensitive (`setContentSensitivity`, Android 15 and newer) is masked.

The recorder and the uploader bring no Compose into an app: they depend on neither Compose, AppCompat nor Material Components, and the recorder reads the last two only in an app that has them. `./gradlew :views-only:connectedDebugAndroidTest` runs both in an APK with none of them.

Compose comes only with `record-compose`, which depends on Compose UI 1.10.0, the lowest Compose it reads. The recorder does not depend on it: when a recording starts it looks for the class `io.rrmobile.android.compose.internal.Reader` by name, and uses it when it is there in the recorder's own version. In an app that has Compose and not that artifact, a view that hosts a Compose tree is a placeholder labelled `compose`, and one warning in the log, under the tag `rrmobile`, names the artifact to add. `./gradlew :compose-no-reader:connectedDebugAndroidTest` checks that in such an APK.

What the reader needs of the recorder is public in bytecode and is not API: it is in `io.rrmobile.android.internal`, marked `@RRMobileInternalApi`, which a Kotlin caller must opt in to. `Reader` carries the same mark. The recorder's artifact carries a version constraint on `record-compose`, so a build never pairs it with an older reader.

The meta event's `toolkit` says what the reading beside it recorded: `views` when no window holds a Compose tree, `compose` when one does and no view around it shows anything of its own but a background, and `compose+views` when both show something.

Not recorded for Views: the drawing code of Android's own views is not run, so the dividers of a `LinearLayout` are left out; a `CheckedTextView` is the text it is; the gap an outlined `TextInputLayout` leaves in its border for the label is not cut out; and a progress bar or a seek bar in a right-to-left layout, or one with tick marks, holds nothing.

How the code is laid out, in `record/src/main/java/io/rrmobile/android/internal/`: `recorder/Recorder.kt` is one recording. On the main thread it has `TreeWalker.kt` walk the views, and on its background thread `events/Pipeline.kt` turns what was read into events. The rest is in the folders beside them:

- `views/`: what every view has, such as its look, its shape, the views inside it, and its markers and identifier (`ViewMarks.kt`).
- `widgets/`: what a view of some class shows of its own. Each is read by a `Widget`, and a new class is recorded in its own way by adding a widget to `TreeWalker.widgets`.
- `text/`: texts, their spans, their paragraphs and what stands in place of letters.
- `react/`: the views of React Native, by the names of their classes.
- `drawing/`: drawables (`DrawableReader.kt`), a view's own drawing code (`ViewDrawingReader.kt`) and the canvas they draw on, which writes shapes down in place of drawing them. `RecordingCanvas.kt`, beside the folders, is that canvas; the classes it is built from are in the folder.
- `recorder/`: what a recording is made of: its queue and background thread, the windows, touches, the keyboard, the app's activities, the plugins, and what guests and web pages send.
- `events/`: the difference between two readings, what sampling holds back, and what guests show.
- `web/`: recorded web views. The script that runs in a page is one function in four parts, which `WebPageScript.kt` puts together.

Everything that reads Compose is behind `ComposeDoor.kt`, in the module `record-compose`.

In `record-compose/src/main/java/io/rrmobile/android/compose/internal/`, `Reader.kt` hands `ComposeWalker.kt` to the recorder, and `NodeReader.kt` is the walk of layout nodes: what a node is, which of its boxes stands for it, and what is inside it. It asks the readers in the folders beside it:

- `boxes/`: the boxes of a node that draw something, and where each is.
- `style/`: backgrounds, borders, corners, gradients and graphics layers.
- `text/`: texts, their spans, and inputs with what was typed in them.
- `drawing/`: drawings made in code, vector drawings and pictures.
- `controls/`: a control from what its node shows, and the still frame of a progress indicator.

## Build and test

Use Android Studio's JDK:

```sh
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
./gradlew :record:assembleDebug
./gradlew :record:testDebugUnitTest
./gradlew :record-compose:testDebugUnitTest
./gradlew :record:connectedDebugAndroidTest
./gradlew :upload:testDebugUnitTest
./gradlew :upload:connectedDebugAndroidTest
./gradlew :views-only:connectedDebugAndroidTest
./gradlew :compose-no-reader:connectedDebugAndroidTest
```

The instrumented tests of both toolkits are in `record`: they share one base class and read the recorder's internal classes. That module takes `record-compose` and Compose for its tests alone.

The `connected` commands need a running emulator or a connected device, and run on all of them. Set `ANDROID_SERIAL` to run on one. The tests send real touches and turn the screen off and on, so nothing else should be using the device.

The uploader's unit tests run it against a backend on this machine, with a made-up recorder. Its device tests use the real recorder. One of them sends a recording to the [collector service](../../apps/collector-service/README.md) when it is given the address:

```sh
adb reverse tcp:4100 tcp:4100
./gradlew :upload:connectedDebugAndroidTest -Pandroid.testInstrumentationRunnerArguments.collectorUrl=http://localhost:4100
```

`adb reverse` makes the service reachable as `localhost` on the device. The emulator's usual address for the development machine, `10.0.2.2`, did not work from an app on Android 17: the connection timed out, though it worked from the device's shell and on Android 10.

`MeasureTest` writes what recording costs on a busy screen to logcat under the tag `rrmobile-measure`. `ViewsMeasureTest` does the same for Android Views. Its loops take about nine minutes on an emulator, so it is skipped unless it is asked for:

```sh
./gradlew :record:connectedDebugAndroidTest -Pandroid.testInstrumentationRunnerArguments.measure=true -Pandroid.testInstrumentationRunnerArguments.class=io.rrmobile.android.ViewsMeasureTest
```

## Lint and format

Two tools check the code of every module, and CI runs them:

- [ktlint](https://ktlint.github.io) says how the code and the build scripts are laid out. `./gradlew ktlintFormat` lays it out, and prints the few places it cannot fix itself.
- [detekt](https://detekt.dev) finds what is known to go wrong in Kotlin code, such as a function that is too complex. It reads the Kotlin code only, not the build scripts.

```sh
./gradlew ktlintFormat
./gradlew ktlintCheck detekt
```

What is not a default is in `.editorconfig` and `detekt.yml`, which says why beside each rule. The main ones: a composable function may have a name like a class, numbers may stand in the code, and an error may be caught whole, because recording must not crash the app.

What detekt found in the code when it was added is listed in each module's `detekt-baseline.xml`, and does not fail. Do not add to those lists: fix what a change brings, or suppress it in the code with `@Suppress("RuleName")` and a reason. After fixing something that is listed, take it out with `./gradlew detektBaseline`, and check that the list only got shorter.

A function on the list may not grow either: `.agents/skills/repo-check/complex-functions.json` has its complexity and its length, and CI compares them. A change that needs more room in one moves a part of it to a function of its own. After making one smaller, run `node .agents/skills/repo-check/scripts/complex-functions.mjs --lower` from the repo root.

## The public API

The three artifacts are compiled in Kotlin's explicit API mode: a declaration says `public`, `internal` or `private`, and one that is public says its type.

What an app can call is written in `api/` in each module, such as `record/api/record.api`. `./gradlew checkKotlinAbi` fails when the code no longer matches, and CI runs it. After a change that is meant, write the files again and commit them with it:

```sh
./gradlew updateKotlinAbi
```

What is marked `@RRMobileInternalApi` is left out of the files. The package `io.rrmobile.android.guest` is in them, although it is not API for apps: the Flutter and Kotlin Multiplatform SDKs call it and are released apart from this one, so a change there can break them.

## Release

A release is published to Maven Central by [`android-release.yml`](../../.github/workflows/android-release.yml) when a tag `android-v<version>` is pushed. The version is `VERSION_NAME` in `gradle.properties`, which Gradle also writes into the code. Change it first, with `pnpm release:version android <version>` from the repo root, which also closes the [changelog](CHANGELOG.md), then tag a commit on `main`. The workflow stops when the tag names another version or a commit that is not on `main`. It runs the unit tests, then signs the three artifacts and uploads them to the Central Portal, where the upload is published by hand under Deployments. Maven Central never replaces a published version.

The workflow runs in the GitHub environment `maven-central`, which holds its secrets and which the Kotlin Multiplatform SDK's release shares:

| Secret                   | What it is                                       |
| ------------------------ | ------------------------------------------------ |
| `MAVEN_CENTRAL_USERNAME` | The name of a user token from the Central Portal |
| `MAVEN_CENTRAL_PASSWORD` | That token's password                            |
| `SIGNING_KEY`            | The GPG private key, ASCII-armored               |
| `SIGNING_KEY_PASSWORD`   | The key's passphrase                             |

To see what a release holds, publish into a folder of your own, unsigned:

```sh
./gradlew publishToMavenLocal -PsignAllPublications=false -Dmaven.repo.local=/tmp/rrmobile-maven
```

## AppCompat and Material Components

The recorder is built against both and brings neither into an app. A view of theirs is told by the name of its class, and the few public methods the recorder calls on one are in `record/src/main/java/io/rrmobile/android/internal/widgets/LibraryViews.kt`, in small objects that load only when such a view is on the screen. It is checked against AppCompat 1.8.0 and Material Components 1.14.0.

Three things have no public API. The helper that draws the label of a `TextInputLayout` and the title of a `CollapsingToolbarLayout`, the two lines under a filled text field, and how much of a collapsing toolbar's scrim shows and whether its title is drawn, are private fields that `MaterialLayoutWidget.kt` reads by name. `record/consumer-rules.pro` keeps those names when an app is shrunk with R8. A field that is not there, in another release of the library, leaves that one detail out of the recording.

A view's `onDraw` is a protected method of Android's public API. The recorder calls it by reflection, with its own canvas, and never calls `draw`, which would change when Android draws the view next.

## Compose internals

Compose's public API reaches only the views that have semantics. The reader reads every layout node through Compose's internal `LayoutNode`, from one file: `record-compose/src/main/java/io/rrmobile/android/compose/internal/ComposeInternals.java`. It is compiled against Compose UI 1.10.0, the release `record-compose` depends on, and the instrumented tests run it with Compose UI 1.13.1.

Style is not in any public API either. `background`, `border`, `graphicsLayer` and `shadow` keep their values in private fields of internal classes, which the readers in `style/` read by class name and field name. The scrolling box, a painter, a drawing modifier, a text field's keyboard type, the graphics layer a layout modifier places its content in, and the list of a view's modifier nodes, where a progress indicator's own drawing node is found, are read the same way. `record-compose/consumer-rules.pro` keeps those names when an app is shrunk with R8.

Before the reader was an artifact of its own, the tests passed with Compose 1.10, 1.12 and 1.13, each compiled against the release it ran with. The reader does not compile against Compose 1.9 or older.
