---
title: rrweb parity
description: Every part of rrweb's recording interface (options, methods, plugins and event types) with what rrmobile does with it, the rrweb release the specs track and how to follow a new release.
status: draft
order: 7
---

# rrweb parity

The SDK API follows rrweb's recording interface ([decision 0010](/architecture/decisions/0010-api-follows-rrweb-record)). This page lists every part of that interface and says what rrmobile does with it. If something in rrweb is missing from this page, the page is out of date.

## Tracked release

|               |                                   |
| ------------- | --------------------------------- |
| rrweb release | 2.4.2                             |
| Git tag       | `rrweb@2.4.2` in `rrweb-io/rrweb` |
| Published     | 2026-12-23                        |
| Page checked  | 2026-12-27                        |

The converter reads this release's events. A recorded web page loads the record build that [Web views](/api/web-views#options) names, which can be of an earlier release: it follows once rrweb's CDN has the newer one.

The interface is defined by these files in the rrweb repository:

| File                                   | What it defines                                                                                             |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| `packages/rrweb/src/types.ts`          | `recordOptions`                                                                                             |
| `packages/rrweb/src/record/index.ts`   | `record`, its methods and its defaults                                                                      |
| `packages/types/src/index.ts`          | `EventType`, `IncrementalSource`, `MouseInteractions`, `SamplingStrategy`, `RecordPlugin`, `annotationData` |
| `packages/rrweb-snapshot/src/types.ts` | `MaskInputOptions`, `MaskInputFn`, `MaskTextFn`, `SlimDOMOptions`                                           |
| `packages/browser-client/src/index.ts` | The cloud client that wraps `record`                                                                        |

## Status words

| Status         | Meaning                                                              |
| -------------- | -------------------------------------------------------------------- |
| Same           | Same name, type, default and behavior as rrweb                       |
| Adapted        | Same purpose, changed to fit mobile. The change is stated            |
| Later          | Makes sense on mobile, and is not part of v1                         |
| Not applicable | A web-only concept, or ruled out by a decision. The reason is stated |
| Added          | rrmobile's own. rrweb has nothing like it                            |

## Name map

An option or method keeps rrweb's name unless that name only fits a mouse or a web page ([decision 0010](/architecture/decisions/0010-api-follows-rrweb-record)). These are all the names that differ. Every name that is not in this table is the same in rrmobile and rrweb.

| rrweb name                   | rrmobile name                | Why                                                                                                                    |
| ---------------------------- | ---------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `sampling.mousemove`         | `sampling.touchMove`         | A phone has no mouse                                                                                                   |
| `sampling.mousemoveCallback` | `sampling.touchMoveCallback` | A phone has no mouse                                                                                                   |
| `sampling.mouseInteraction`  | `sampling.touchInteraction`  | A phone has no mouse                                                                                                   |
| `blockClass`                 | the block marker             | A SwiftUI or Compose view has no class names. A UIKit view takes `rr-block` in its `rrClass`. [Privacy](/api/privacy)  |
| `ignoreClass`                | the ignore marker            | A SwiftUI or Compose view has no class names. A UIKit view takes `rr-ignore` in its `rrClass`. [Privacy](/api/privacy) |
| `maskTextClass`              | the mask marker              | A SwiftUI or Compose view has no class names. A UIKit view takes `rr-mask` in its `rrClass`. [Privacy](/api/privacy)   |

The mobile names apply to the API. The events keep rrweb's field names and numbers ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)).

## Record options

All 31 keys of `recordOptions`.

| rrweb option               | rrweb default        | Status                                                                                                                                                                                                                                                    | rrmobile                                                                                                                                                                                                                                                                                                                                            |
| -------------------------- | -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `emit`                     | Adapted              | A required parameter of `record`, beside the options. A recording with a Dart `emit` is made in Dart and holds Flutter's own UI only; on Android and iOS the native SDK's recording hands no event to Dart. [Flutter](/platforms/flutter#android-and-ios) |
| `eventProcessor`           | Adapted              | Called for a recording made in Dart. Not called on Android and iOS in the native SDK's recording, where the events are not made in Dart. [Flutter](/platforms/flutter#options-in-dart)                                                                    |
| `checkoutEveryNth`         | not set              | Same                                                                                                                                                                                                                                                      | [Recorder](/api/recorder#checkout)                                                                                                                                                                                                                                                                                                                  |
| `checkoutEveryNms`         | not set              | Same                                                                                                                                                                                                                                                      | [Recorder](/api/recorder#checkout)                                                                                                                                                                                                                                                                                                                  |
| `blockClass`               | `'rr-block'`         | Adapted                                                                                                                                                                                                                                                   | A block marker on the view. A SwiftUI or Compose view has no class names. A UIKit view takes `rr-block` in its `rrClass`, the field Rr Class in Interface Builder. [Privacy](/api/privacy)                                                                                                                                                          |
| `blockSelector`            | none                 | Adapted                                                                                                                                                                                                                                                   | Matches a view's identifier, not a CSS selector. [Privacy](/api/privacy#selectors)                                                                                                                                                                                                                                                                  |
| `ignoreClass`              | `'rr-ignore'`        | Adapted                                                                                                                                                                                                                                                   | An ignore marker on the input. A UIKit view takes `rr-ignore` in its `rrClass`, the field Rr Class in Interface Builder. [Privacy](/api/privacy)                                                                                                                                                                                                    |
| `ignoreSelector`           | none                 | Adapted                                                                                                                                                                                                                                                   | Matches a view's identifier, not a CSS selector. [Privacy](/api/privacy#selectors)                                                                                                                                                                                                                                                                  |
| `maskTextClass`            | `'rr-mask'`          | Adapted                                                                                                                                                                                                                                                   | A mask marker on the view. A UIKit view takes `rr-mask` in its `rrClass`, the field Rr Class in Interface Builder. [Privacy](/api/privacy)                                                                                                                                                                                                          |
| `maskTextSelector`         | none                 | Adapted                                                                                                                                                                                                                                                   | Matches a view's identifier, not a CSS selector. [Privacy](/api/privacy#selectors)                                                                                                                                                                                                                                                                  |
| `maskAllInputs`            | `false`              | Adapted                                                                                                                                                                                                                                                   | Default is `true` ([decision 0007](/architecture/decisions/0007-default-masking))                                                                                                                                                                                                                                                                   |
| `maskInputOptions`         | `{ password: true }` | Adapted                                                                                                                                                                                                                                                   | The keys are the input kinds a mobile input can be. There is no `password` key: a password input is always masked. [Options](/api/options#input-kinds)                                                                                                                                                                                              |
| `maskInputFn`              | none                 | Adapted                                                                                                                                                                                                                                                   | Receives a description of the view, not a DOM element. [Privacy](/api/privacy)                                                                                                                                                                                                                                                                      |
| `maskTextFn`               | none                 | Adapted                                                                                                                                                                                                                                                   | Receives a description of the view, not a DOM element. [Privacy](/api/privacy)                                                                                                                                                                                                                                                                      |
| `slimDOMOptions`           | `{}`                 | Not applicable                                                                                                                                                                                                                                            | Removes scripts, comments and `<head>` tags. A mobile UI has none                                                                                                                                                                                                                                                                                   |
| `ignoreCSSAttributes`      | empty                | Not applicable                                                                                                                                                                                                                                            | There is no CSS                                                                                                                                                                                                                                                                                                                                     |
| `inlineStylesheet`         | `true`               | Not applicable                                                                                                                                                                                                                                            | There are no style sheets. Deprecated in rrweb                                                                                                                                                                                                                                                                                                      |
| `hooks`                    | none                 | Later                                                                                                                                                                                                                                                     | A callback per kind of event, next to `emit`                                                                                                                                                                                                                                                                                                        |
| `packFn`                   | none                 | Later                                                                                                                                                                                                                                                     | Compresses each event before `emit`. The uploader leaves the events as they are, offers the backend to compress them over the WebSocket, and compresses its requests with `compressRequests` ([Uploader](/api/uploader#compressed-requests))                                                                                                        |
| `sampling`                 | `{}`                 | Adapted                                                                                                                                                                                                                                                   | Three keys are renamed. See the next table                                                                                                                                                                                                                                                                                                          |
| `dataURLOptions`           | `{}`                 | Not applicable                                                                                                                                                                                                                                            | Sets image quality for captured pixels. The one picture rrmobile records with pixels is always a PNG ([decision 0023](/architecture/decisions/0023-small-one-color-pictures-on-ios), [decision 0031](/architecture/decisions/0031-small-one-color-pictures-in-android-views))                                                                       |
| `recordDOM`                | `true`               | Later                                                                                                                                                                                                                                                     | `false` records events without the UI tree                                                                                                                                                                                                                                                                                                          |
| `recordCanvas`             | `false`              | Not applicable                                                                                                                                                                                                                                            | What a view draws in code is recorded as paths ([decision 0017](/architecture/decisions/0017-drawings-made-in-code))                                                                                                                                                                                                                                |
| `recordCrossOriginIframes` | `false`              | Not applicable                                                                                                                                                                                                                                            | Not an option. The SDK's script turns it on in a recorded web page ([Web views](/api/web-views#rrweb-options-in-the-page))                                                                                                                                                                                                                          |
| `recordAfter`              | `'load'`             | Not applicable                                                                                                                                                                                                                                            | There is no page load. Recording starts when `record` is called                                                                                                                                                                                                                                                                                     |
| `userTriggeredOnInput`     | `false`              | Later                                                                                                                                                                                                                                                     | Marks whether the user or the app changed an input                                                                                                                                                                                                                                                                                                  |
| `collectFonts`             | `false`              | Later                                                                                                                                                                                                                                                     | Custom fonts                                                                                                                                                                                                                                                                                                                                        |
| `inlineImages`             | `false`              | Not applicable                                                                                                                                                                                                                                            | Copies image pixels into the recording ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths)). Deprecated in rrweb. The iOS SDK, and the Android SDK for Android Views, record small one-color pictures by an option of their own, `inlineIconSize` ([iOS](/platforms/ios#images), [Android](/platforms/android#drawables)) |
| `plugins`                  | none                 | Adapted                                                                                                                                                                                                                                                   | [Plugins](/api/plugins)                                                                                                                                                                                                                                                                                                                             |
| `mousemoveWait`            | none                 | Not applicable                                                                                                                                                                                                                                            | Replaced by `sampling.mousemove` in rrweb itself                                                                                                                                                                                                                                                                                                    |
| `keepIframeSrcFn`          | always `false`       | Not applicable                                                                                                                                                                                                                                            | Not an option. In a recorded web page the SDK's script leaves rrweb's default                                                                                                                                                                                                                                                                       |
| `errorHandler`             | none                 | Adapted                                                                                                                                                                                                                                                   | rrmobile never throws the error again, so the handler returns nothing. [Recorder](/api/recorder#errors)                                                                                                                                                                                                                                             |

### Sampling

All seven keys of `SamplingStrategy`.

| rrweb key           | rrweb default | Status         | rrmobile                                                                                |
| ------------------- | ------------- | -------------- | --------------------------------------------------------------------------------------- |
| `mousemove`         | `50`          | Adapted        | Renamed `touchMove`                                                                     |
| `mousemoveCallback` | `500`         | Adapted        | Renamed `touchMoveCallback`                                                             |
| `mouseInteraction`  | all recorded  | Adapted        | Renamed `touchInteraction`. The map names the interactions the wireframe format records |
| `scroll`            | `100`         | Same           |                                                                                         |
| `media`             | `500`         | Later          | Video and audio are placeholders in v1                                                  |
| `input`             | `'all'`       | Same           |                                                                                         |
| `canvas`            | none          | Not applicable | See `recordCanvas`                                                                      |

### Input kinds

All 16 keys of `MaskInputOptions`.

| rrweb keys                                                              | Status  | rrmobile                                                                              |
| ----------------------------------------------------------------------- | ------- | ------------------------------------------------------------------------------------- |
| `text`, `textarea`, `email`, `number`, `tel`, `url`, `search`, `select` | Same    | [Options](/api/options#input-kinds)                                                   |
| `password`                                                              | Adapted | Not a key. A password input is always masked. [Privacy](/api/privacy#password-inputs) |
| `color`, `date`, `datetime-local`, `month`, `range`, `time`, `week`     | Later   | Pickers and sliders are not text inputs on mobile                                     |

## Methods

| rrweb                                     | Status  | rrmobile                                                                                           |
| ----------------------------------------- | ------- | -------------------------------------------------------------------------------------------------- |
| `record(options)` returns a stop function | Same    | [Recorder](/api/recorder#starting)                                                                 |
| `record.addCustomEvent(tag, payload)`     | Adapted | Does nothing when no recording is active; rrweb throws. [Recorder](/api/recorder#addcustomevent)   |
| `record.addAnnotation(annotation)`        | Adapted | Does nothing when no recording is active; rrweb throws. [Recorder](/api/recorder#addannotation)    |
| `record.takeFullSnapshot(isCheckout)`     | Adapted | Does nothing when no recording is active; rrweb throws. [Recorder](/api/recorder#takefullsnapshot) |
| `record.freezePage()`                     | Later   | Holds back UI changes until the next interaction                                                   |
| `record.mirror`                           | Later   | Looks up a recorded node by ID                                                                     |

## Record plugin

All five fields of `RecordPlugin`.

| rrweb field      | Status  | rrmobile                                                |
| ---------------- | ------- | ------------------------------------------------------- |
| `name`           | Same    | [Plugins](/api/plugins)                                 |
| `observer`       | Adapted | Receives a platform context where rrweb passes `window` |
| `eventProcessor` | Same    |                                                         |
| `getMirror`      | Later   | See `record.mirror`                                     |
| `options`        | Same    |                                                         |

## In the React Native SDK

The React Native SDK wraps the native SDKs, and leaves out what would make the native SDK wait for JavaScript while it reads the screen ([decision 0032](/architecture/decisions/0032-react-native-packages-and-bridges)). These differ there from the rows above.

| rrweb or rrmobile     | Status in React Native | Why                                                                                                                                                                                               |
| --------------------- | ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `maskInputFn`         | Not applicable         | Called for each input as the screen is read, on the main thread. Masked values are the native default. [React Native](/platforms/react-native#options-in-typescript)                              |
| `maskTextFn`          | Not applicable         | The same, for each masked text                                                                                                                                                                    |
| `transformImageUrlFn` | Not applicable         | The same, for each image URL. `imageUrlParamsToRemove` takes query parameters out in its place, and `<RRImageUrl>` gives an image another URL. [React Native](/platforms/react-native#image-urls) |
| `eventProcessor`      | Not applicable         | Called for each event before `emit`. A record plugin has an observer only. [React Native](/platforms/react-native#record-plugins)                                                                 |
| `errorHandler`        | Adapted                | Called in JavaScript after the error, so it cannot stop anything the native SDK does next                                                                                                         |
| `recordWebView`       | Adapted                | A component, `RRWebView`, in place of the call: a React Native web view loads its first page before the app can hand it over. [React Native](/platforms/react-native#web-views)                   |

## In the Flutter SDK

The Flutter SDK reads Flutter's own UI in Dart. On Android and iOS the native SDK owns the recording and the Flutter SDK hands it what changed ([decision 0034](/architecture/decisions/0034-the-native-sdks-record-a-flutter-app)). These differ there from the rows above.

| rrweb or rrmobile                                  | Status in Flutter | Why                                                                                                                                                                           |
| -------------------------------------------------- | ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `emit`                                             | Adapted           | A required parameter of `record`, beside the options. [Flutter](/platforms/flutter#recording)                                                                                 |
| `maskInputFn`, `maskTextFn`, `transformImageUrlFn` | Adapted           | Called for Flutter's own UI. Not called for native content, which the native SDK reads. [Flutter](/platforms/flutter#options-in-dart)                                         |
| `recordWebView`                                    | Adapted           | A widget, `RRWebView`, in place of the call: Flutter has no one type for a web view. Its `onReady` says when the first page may load. [Flutter](/platforms/flutter#web-views) |
| A plugin's `observer`                              | Adapted           | It gets no `context`: Flutter has no object like a browser's window or Android's application to hand it. [Flutter](/platforms/flutter#options-in-dart)                        |
| Input kind `select`                                | Not applicable    | Flutter has no select input: a dropdown is a button that opens a menu. [Flutter](/platforms/flutter#inputs)                                                                   |

Drafted and partly built: on the web rrweb itself records a Flutter app, and every option that reaches it is rrweb's own ([feature spec 016](/feature-specs/016-flutter-on-the-web)). `RRMobile.attach` joins a page's rrweb recording there, and `RRMobileUpload.start` starts rrweb with the record options that mean the same for a page. One option is added for both, `webScripts`, which names rrweb's record build and the converter where the page does not provide them. This table changes when the rest is built.

## In the Kotlin Multiplatform SDK

The Kotlin Multiplatform SDK is drafted, and built for Android, iOS, the desktop and the web ([Kotlin Multiplatform](/platforms/kmp)). On Android every row above holds as in the Android SDK, which records there. On the web rrweb itself records, so every option that reaches it is rrweb's own. These differ.

| rrweb or rrmobile                                               | Status in Kotlin Multiplatform | Why                                                                                                                                                                                                                                                                                                                                     |
| --------------------------------------------------------------- | ------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `record(options)`                                               | Adapted                        | Declared for each target and not in common code. On Android it takes the `Application` first. On iOS it starts the iOS SDK's recorder, which the Compose screens join. On the web it starts rrweb with the SDK's plugin, and takes rrweb's own options for the page as a `WebOptions`. [Kotlin Multiplatform](/platforms/kmp#recording) |
| `maskInputFn`, `maskTextFn`, `transformImageUrlFn`, iOS and web | Adapted                        | Given in Kotlin, they are called for Compose screens only. Native screens use the functions given to the iOS SDK in Swift, and the HTML of a page those given to rrweb. [Kotlin Multiplatform](/platforms/kmp#ios)                                                                                                                      |
| `eventProcessor`, iOS                                           | Adapted                        | Called for a recording that Kotlin started: the iOS SDK hands each event to Kotlin and takes a changed one back. Not called for a recording that Swift started, whose plugins are set in Swift. [Kotlin Multiplatform](/platforms/kmp#ios)                                                                                              |
| `eventProcessor`, web                                           | Adapted                        | `WebOptions.eventProcessor` takes and returns rrweb's own event, typed, for `record` and `start`. A Kotlin plugin's `eventProcessor`, which takes an event of the wireframe format, is not called there. A page that starts rrweb itself gives rrweb an `eventProcessor` in JavaScript. [Kotlin Multiplatform](/platforms/kmp#web)      |
| `observer`                                                      | Adapted                        | Receives the `Application` on Android and nothing on the other targets, which have no such object. On the web it runs while rrweb records, and what it reports is a plugin event of rrweb's                                                                                                                                             |
| `sampling.touchMove`, desktop                                   | Adapted                        | Also sets how often the place of a mouse is recorded, with a button down or not, as rrweb's `mousemove` does. A phone has no mouse; the desktop has one. [Kotlin Multiplatform](/platforms/kmp#touches-and-the-mouse)                                                                                                                   |
| `recordWebView`                                                 | Adapted                        | Declared for Android and iOS, with the web view of each. The desktop has no web view, and a frame on the web is rrweb's to record. A composable, `RRWebView`, makes the call for a web view of any library, as Flutter's widget does. [Kotlin Multiplatform](/platforms/kmp#web-views)                                                  |
| `emit`, web                                                     | Adapted                        | Receives rrweb's own event object under a Kotlin type, `RRWebEvent`, and not a copy. [Kotlin Multiplatform](/platforms/kmp#web)                                                                                                                                                                                                         |
| rrweb's own options, web                                        | Adapted                        | Those that are plain data and record no pixel are properties of `WebOptions`. A function, a plugin of rrweb's, `recordCanvas` and `inlineImages` are not: a page gives them to rrweb in JavaScript. [Kotlin Multiplatform](/platforms/kmp#web)                                                                                          |
| `inlineIconSize`                                                | Not applicable                 | The SDK's own reader records no pixels. The option holds for what the native SDKs read on Android and iOS                                                                                                                                                                                                                               |
| `takeFullSnapshot`, web                                         | Adapted                        | rrweb's own call where `RRMobile.record` started rrweb. Where the page or rrweb's browser client started it, the Kotlin call reports once and the page calls rrweb's own. [Kotlin Multiplatform](/platforms/kmp#web)                                                                                                                    |
| `blockClass`, web                                               | Adapted                        | Also the class the SDK's plugin puts on the HTML Compose keeps beside its canvas, so that rrweb blocks it. A name there, not a pattern. [Kotlin Multiplatform](/platforms/kmp#web)                                                                                                                                                      |
| The uploader, web                                               | Adapted                        | rrmobile has no uploader of its own there: `RRMobileUpload.start` starts rrweb's browser client, which sends by its own rules. The SDK adds `eventFormat: rrweb` to the metadata it hands the client. [Kotlin Multiplatform](/platforms/kmp#uploader)                                                                                   |
| The uploader's `emit`, web                                      | Adapted                        | `UploadOptions.emit` has events of the wireframe format and is not called. `RRMobileUpload.start(options, web, emit)` takes the browser client's own `emit`, with rrweb's event and the client's number. [Kotlin Multiplatform](/platforms/kmp#uploader)                                                                                |

## Added by rrmobile

Things in the rrmobile API that rrweb does not have.

| rrmobile                                                                                         | Why                                                                                                                                                                                                    |
| ------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| The unmask marker                                                                                | [Decision 0007](/architecture/decisions/0007-default-masking) lets a developer turn masking off for a view                                                                                             |
| `maskTextKeywords`, `maskTextPatterns`                                                           | The keyword masking of [decision 0007](/architecture/decisions/0007-default-masking). [Privacy](/api/privacy#keywords-and-patterns)                                                                    |
| `transformImageUrlFn`                                                                            | An image URL can carry a token. [Privacy](/api/privacy#image-urls)                                                                                                                                     |
| `imageUrlParamsToRemove`, React Native                                                           | `transformImageUrlFn` cannot run in React Native, and a token is most often a query parameter. [React Native](/platforms/react-native#options-in-typescript)                                           |
| `inlineIconSize`                                                                                 | An icon in one color often has no paths to read. rrweb's `inlineImages` records any image. [Options](/api/options#images)                                                                              |
| The image URL marker                                                                             | An image library hides the URL from the recorder. [Privacy](/api/privacy#where-the-url-comes-from)                                                                                                     |
| The identifier marker of Android Views                                                           | A view's identifier is the name of its `android:id`, which an app may not be free to choose. [Android](/platforms/android#identifier-of-a-view)                                                        |
| `RRIdentifier`, `appVersion`, `appBuild`, `domain`, `visitor`, Flutter                           | A Flutter widget has no identifier of its own, and Dart cannot ask the platform for the app's version, its ID or a place to keep a visitor without a plugin. [Flutter](/platforms/flutter#identifiers) |
| `RRScreenObserver`, Flutter                                                                      | Names each screen by its route, in place of a call on every navigation. [Flutter](/platforms/flutter#screen-names)                                                                                     |
| `attach()`, Flutter                                                                              | Joins a recording that native code started: on Android and iOS the native SDK owns the recording, and cannot read what Flutter draws. [Flutter](/platforms/flutter#android-and-ios)                    |
| `attach(options)`, Kotlin Multiplatform on iOS and the web                                       | Joins the Compose screens to a recording the app started in Swift, or that a page started in JavaScript with the SDK's plugin. [Kotlin Multiplatform](/platforms/kmp#web)                              |
| `composePlugin()`, the converter, for Kotlin Multiplatform on the web                            | A record plugin of rrweb's that adds the Compose canvas to rrweb's recording of the page. [Kotlin Multiplatform](/platforms/kmp#web)                                                                   |
| `keyboard`, the converter                                                                        | Turns off the simple keyboard a replay shows while the phone's keyboard was open. rrweb records no keyboard. [The keyboard in the replay](/features/017-keyboard-in-the-replay)                        |
| `appVersion`, `appBuild`, Kotlin Multiplatform                                                   | The desktop does not know an app's version. [Kotlin Multiplatform](/platforms/kmp#meta-event)                                                                                                          |
| `DesktopOptions.background`, Kotlin Multiplatform                                                | A desktop window stays on screen without the focus, so an app chooses when it counts as in the background. [Kotlin Multiplatform](/platforms/kmp#lifecycle-and-keyboard)                               |
| `RRScreenName`, and `RRScreenNames` of the artifact `record-navigation`, Kotlin Multiplatform    | Name a screen from inside its content, or each screen of Navigation Compose by its route, in place of a call on every navigation. [Kotlin Multiplatform](/platforms/kmp#screen-names)                  |
| `RRMobileCoil.install()`, of the artifact `record-coil`, Kotlin Multiplatform                    | Reads an image's address from Coil 3 by itself, in place of the marker on every image, on iOS, the desktop and the web. [Kotlin Multiplatform](/platforms/kmp#image-urls)                              |
| `VisitorStore`, Kotlin Multiplatform on the desktop                                              | A desktop app has no store of its own for the visitor ID. [Kotlin Multiplatform](/platforms/kmp#uploader)                                                                                              |
| `UploadOptions.domain`, Kotlin Multiplatform on the desktop                                      | A desktop app has no ID of its own for `domain` in the metadata, so the app gives one. [Kotlin Multiplatform](/platforms/kmp#uploader)                                                                 |
| The `os` field in meta events, Kotlin Multiplatform                                              | One SDK runs on five systems. [Kotlin Multiplatform](/platforms/kmp#meta-event)                                                                                                                        |
| `setScreenName(name)`                                                                            | An app has screens, not page addresses. [Recorder](/api/recorder#screens)                                                                                                                              |
| `recordWebView(webView, options)`                                                                | On the web the recorder already runs in the page. In an app it has to be put in. [Web views](/api/web-views)                                                                                           |
| The `rrm-unmask` class in a web page                                                             | The unmask marker of [decision 0007](/architecture/decisions/0007-default-masking) in a web page. [Web views](/api/web-views#privacy-in-a-page)                                                        |
| `sampling.mutation`                                                                              | An app can change a view on every frame. [Options](/api/options#sampling)                                                                                                                              |
| `includePii`                                                                                     | The device model is personal data. rrweb has this option in `@rrweb/browser-client`, not in `record`. [Options](/api/options#metadata)                                                                 |
| The `pointerId` field in touch events                                                            | A phone has more than one finger. [Events](/format/events#touch-interaction)                                                                                                                           |
| The `rrmobile` field in meta events                                                              | Where the recording was made. [Events](/format/events#meta)                                                                                                                                            |
| `sessionTimeout`, `maxQueueBytes`                                                                | Uploader options. An app stays in the background for hours and can be without a network. [Uploader](/api/uploader#options)                                                                             |
| `sendInterval`, `maxRetryInterval`, `requestTimeout`, `maxRequestBytes`, `maxSocketMessageBytes` | Uploader options. rrweb's client has these numbers fixed; an app can fit them to its backend and network. [Uploader](/api/uploader#options)                                                            |
| `compressRequests`                                                                               | Uploader option. rrweb's client sends its requests as they are. [Compressed requests](/api/uploader#compressed-requests)                                                                               |
| `inlineIconSize`, `maxInlineIconLength`, `maxDrawingLength`                                      | How much is recorded of an app's icons and drawings, which on the web are part of the page. [Options](/api/options#images)                                                                             |
| `allowedRedirects`                                                                               | An uploader option. A browser decides about redirects itself; an app's uploader has to. [Uploader](/api/uploader#redirects-and-cookies)                                                                |

A platform may add what its language needs. Those additions are on the [platform pages](/platforms/android).

## Other rrweb packages

| Package                                    | What it does                                              | Status         | rrmobile                                                                                                                                  |
| ------------------------------------------ | --------------------------------------------------------- | -------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `@rrweb/browser-client`                    | Wraps `record`, gives the recording an ID, uploads events | Adapted        | The model for the uploader ([decision 0012](/architecture/decisions/0012-uploader-wraps-recorder)). See [Browser client](#browser-client) |
| `@rrweb/rrweb-plugin-console-record`       | Records console logs                                      | Later          | Logs are not in v1 ([decision 0008](/architecture/decisions/0008-v1-scope-and-order))                                                     |
| `@rrweb/rrweb-plugin-network-record`       | Records network requests                                  | Later          | Network requests are not in v1 ([decision 0008](/architecture/decisions/0008-v1-scope-and-order))                                         |
| `@rrweb/rrweb-plugin-sequential-id-record` | Numbers every event                                       | Later          | Possible with `eventProcessor`                                                                                                            |
| `@rrweb/rrweb-plugin-canvas-webrtc-record` | Streams a canvas as video                                 | Not applicable | Pixels ([decision 0016](/architecture/decisions/0016-vector-drawings-by-their-paths))                                                     |
| `@rrweb/packer`                            | Compresses events                                         | Later          | See `packFn`                                                                                                                              |

## Browser client

`@rrweb/browser-client` is the model for the [uploader](/api/uploader). Its options are `clientConfig`; a `start` call also takes every record option.

| rrweb                          | Status         | rrmobile                                                                                                      |
| ------------------------------ | -------------- | ------------------------------------------------------------------------------------------------------------- |
| `start(options)`               | Same           | [Uploader](/api/uploader#start)                                                                               |
| `stop(resetRecordingId)`       | Same           | [Uploader](/api/uploader#stop)                                                                                |
| `getRecordingId()`             | Adapted        | The ID lives as long as the process, not as long as a browser tab. [Uploader](/api/uploader#recording-id)     |
| `addCustomEvent(tag, payload)` | Same           | Kept until the recording starts. [Uploader](/api/uploader#before-the-recording-starts)                        |
| `addAnnotation(annotation)`    | Same           | Kept until the recording starts                                                                               |
| `addMeta(payload)`             | Same           | [Uploader](/api/uploader#addmeta-and-addpageviewmeta)                                                         |
| `addPageviewMeta(payload)`     | Adapted        | Describes the current screen                                                                                  |
| `serverUrl`                    | Adapted        | Required. rrweb defaults to rrweb Cloud, which does not replay the wireframe format                           |
| `publicApiKey`                 | Same           | [Uploader](/api/uploader#options)                                                                             |
| `includePii`                   | Adapted        | One option for the recorder and the uploader. [Uploader](/api/uploader#recording-metadata)                    |
| `meta`                         | Same           | [Uploader](/api/uploader#recording-metadata)                                                                  |
| `autostart`                    | Not applicable | Belongs to a script tag                                                                                       |
| `jsSource`                     | Not applicable | Belongs to a script tag                                                                                       |
| `jsEntrypoint`                 | Not applicable | Belongs to a script tag                                                                                       |
| WebSocket with POST fallback   | Same           | [Decision 0015](/architecture/decisions/0015-uploader-transport-and-queue). [Uploader](/api/uploader#sending) |
| `sequenceId` on every event    | Same           | [Uploader](/api/uploader#numbering)                                                                           |

The other differences are listed on the [uploader page](/api/uploader#differences-from-rrweb).

## Events

Events use rrweb's envelope and rrweb's numbers ([decision 0011](/architecture/decisions/0011-rrweb-event-envelope)). The tables below say which rrweb events rrmobile emits. What each event's `data` holds is defined in [Events](/format/events).

### Event types

All nine members of `EventType`.

| No. | rrweb type            | Mobile counterpart                                                                                       |
| --- | --------------------- | -------------------------------------------------------------------------------------------------------- |
| 0   | `DomContentLoaded`    | None. There is no page load                                                                              |
| 1   | `Load`                | None. There is no page load                                                                              |
| 2   | `FullSnapshot`        | The whole UI at one moment, as wireframes. Needed in v1                                                  |
| 3   | `IncrementalSnapshot` | A change or an interaction. Needed in v1. See the next table                                             |
| 4   | `Meta`                | The current screen's name, where rrweb puts the page address, and the size of the viewport. Needed in v1 |
| 5   | `Custom`              | A custom event from the developer. Needed in v1                                                          |
| 6   | `Plugin`              | An event from a record plugin. Needed in v1                                                              |
| 7   | `Asset`               | None in v1. It carries the content of a file, such as an image                                           |
| 8   | `Annotation`          | A caption or a timeline marker. Needed in v1                                                             |

### Incremental sources

All 17 members of `IncrementalSource`.

| No. | rrweb source        | Mobile counterpart                                                                                                                                                          |
| --- | ------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0   | `Mutation`          | Views added, removed or changed. Needed in v1                                                                                                                               |
| 1   | `MouseMove`         | A mouse that moves, with a button down or not, on a platform that has a mouse: so far the desktop of the Kotlin Multiplatform SDK ([Mouse move](/format/events#mouse-move)) |
| 2   | `MouseInteraction`  | Touch down, touch up, touch cancelled, focus. Needed in v1                                                                                                                  |
| 3   | `Scroll`            | Needed in v1                                                                                                                                                                |
| 4   | `ViewportResize`    | Rotation, split screen, folding. Needed in v1                                                                                                                               |
| 5   | `Input`             | A change to an input's value. Needed in v1                                                                                                                                  |
| 6   | `TouchMove`         | Needed in v1                                                                                                                                                                |
| 7   | `MediaInteraction`  | Later                                                                                                                                                                       |
| 8   | `StyleSheetRule`    | None. There is no CSS                                                                                                                                                       |
| 9   | `CanvasMutation`    | None. Pixels                                                                                                                                                                |
| 10  | `Font`              | Later                                                                                                                                                                       |
| 11  | `Log`               | Later, as a plugin                                                                                                                                                          |
| 12  | `Drag`              | None. Touch movement covers it                                                                                                                                              |
| 13  | `StyleDeclaration`  | None. There is no CSS                                                                                                                                                       |
| 14  | `Selection`         | Later. Text selection                                                                                                                                                       |
| 15  | `AdoptedStyleSheet` | None. There is no CSS                                                                                                                                                       |
| 16  | `CustomElement`     | None                                                                                                                                                                        |

### Interactions

All 11 members of `MouseInteractions`. They are the keys of a `sampling.touchInteraction` map.

| No. | rrweb interaction    | Mobile counterpart                                                                                                                                                              |
| --- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0   | `MouseUp`            | Not emitted by an SDK: a mouse button that comes up is a touch end with `pointerType` 0, and the converter writes it as `MouseUp` ([rrweb mapping](/format/rrweb-mapping#taps)) |
| 1   | `MouseDown`          | Not emitted by an SDK: a mouse button that goes down is a touch start with `pointerType` 0, and the converter writes it as `MouseDown`                                          |
| 2   | `Click`              | A tap. The SDK does not emit it; the converter works it out ([rrweb mapping](/format/rrweb-mapping#taps))                                                                       |
| 3   | `ContextMenu`        | A long press. Not emitted in v1                                                                                                                                                 |
| 4   | `DblClick`           | A double tap. Not emitted in v1                                                                                                                                                 |
| 5   | `Focus`              | An input gains focus. Needed in v1                                                                                                                                              |
| 6   | `Blur`               | An input loses focus. Needed in v1                                                                                                                                              |
| 7   | `TouchStart`         | A finger touches the screen. Needed in v1                                                                                                                                       |
| 8   | `TouchMove_Departed` | None. rrweb retired it for `TouchMove`                                                                                                                                          |
| 9   | `TouchEnd`           | A finger leaves the screen. Needed in v1                                                                                                                                        |
| 10  | `TouchCancel`        | The system takes the touch away. Needed in v1                                                                                                                                   |

[Events](/format/events#touch-interaction) has the rules.

### Annotation types

Both types of `annotationData`.

| rrweb type       | Status | rrmobile                                |
| ---------------- | ------ | --------------------------------------- |
| `caption`        | Same   | [Recorder](/api/recorder#addannotation) |
| `timelineMarker` | Same   | [Recorder](/api/recorder#addannotation) |

### Mobile events rrweb does not have

These are plugin events, `type` 6, with a reserved plugin name.

| Event                           | Plugin name            | Note                                    |
| ------------------------------- | ---------------------- | --------------------------------------- |
| App to background or foreground | `rrmobile/lifecycle@1` | [Recorder](/api/recorder#app-lifecycle) |
| Keyboard shown or hidden        | `rrmobile/keyboard@1`  | [Events](/format/events#plugin)         |
| An event of a recorded web page | `rrmobile/web@1`       | [Events](/format/events#web-pages)      |

A screen change needs no event of its own. It is a meta event followed by a full snapshot ([Recorder](/api/recorder#screens)).

### Calls rrweb does not have

| Call                                                                                 | What it does                                                                                                                         |
| ------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------ |
| `RecordOptions.from(settings, base)`, and the same of the uploader's `UploadOptions` | Reads options from JSON text or a map: [Options](/api/options#options-from-data). rrweb's options are an object an app writes itself |

## Following a new rrweb release

A script compares the tracked release with rrweb's latest. The skill in `.agents/skills/rrweb-sync` says how to run it and what to do with its report. A weekly check in CI runs the same script and opens an issue when rrweb has a newer release.

The script does two things:

- it checks that every option, sampling key, input kind, plugin field, method, event type and source of the tracked release is named on this page;
- when rrweb has a newer release, it lists what was added to or removed from those lists.

The script cannot judge a change. After it reports one:

1. For every name that was added, removed or renamed, add or update its row on this page and give it a status.
2. If the new name only fits a mouse or a web page, give it a mobile name and add it to the [name map](#name-map).
3. A row with the status Same or Adapted also changes [Recorder](/api/recorder), [Options](/api/options), [Privacy](/api/privacy) or [Plugins](/api/plugins). Change that page in the same commit.
4. Read the release notes for changes the lists cannot show, such as a changed default or changed behavior.
5. Change the default `scriptUrl` and `scriptIntegrity` on [Web views](/api/web-views#options) to the new release's record build, and check that the converter reads that release's events.
6. Update the tracked release at the top of this page.
