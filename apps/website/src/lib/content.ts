// The site's longer texts that more than one page uses.

import type { PlatformSlug } from '../site.config.ts'

export interface PlatformDetails {
  facts: { label: string; value: string }[]
  records: string[]
  doesNot: string[]
  note?: string
}

/** From specs/platforms/<platform>.md, in the site's own words. */
export const platformDetails: Record<PlatformSlug, PlatformDetails> = {
  android: {
    facts: [
      { label: 'Language', value: 'Kotlin' },
      { label: 'Records', value: 'Jetpack Compose and Android Views' },
      { label: 'Runs on', value: 'Android 7 (API 24) and up' },
      { label: 'Compose tested', value: '1.10, 1.12 and 1.13' },
    ],
    records: [
      'Every view on a Compose screen, in draw order: its position, size, background, border and shape.',
      'Screens built with Android Views and XML layouts, AppCompat and Material Components included, alone or mixed with Compose.',
      'Text with its font, size, weight, color and line breaks.',
      'Icons and vector drawings as their paths, and controls such as switches, sliders and progress indicators as they look.',
      'Drawings an app makes in code, as paths.',
      'Web pages inside the web views you choose, recorded with rrweb in the page, for the origins you list.',
      'Taps, scrolling, input values (masked by default), screen names and your own custom events.',
    ],
    doesNot: [
      'Screenshots, bitmaps or video of the screen. Content with no structure to read, such as a map or a video, becomes a labelled placeholder.',
      'What a user types, unless you unmask it.',
    ],
    note: 'Version 0.1.0 is on Maven Central, as io.rrmobile.android:recorder and io.rrmobile.android:uploader. From 0.2.0 the artifacts are named record and upload, and an app with Compose screens adds a third, record-compose. It records Jetpack Compose; Android Views come in the next release. Its API can still change before 1.0.',
  },
  ios: {
    facts: [
      { label: 'Language', value: 'Swift' },
      { label: 'Records', value: 'SwiftUI and UIKit' },
      { label: 'Runs on', value: 'iOS 17 and up' },
      { label: 'Tested on', value: 'Simulators of iOS 17.5, 18.5 and 26.5' },
    ],
    records: [
      'Every text, shape, color and effect a SwiftUI screen draws, in draw order, and the UIKit views among them.',
      'Screens built with UIKit, in code, storyboards or XIBs, with the shape, gradient and text layers you add, alone or mixed with SwiftUI.',
      'Text with its font, size, weight, color and line breaks.',
      'Text fields, switches, sliders and progress indicators as inputs and controls.',
      'A small picture drawn in one color, such as most icons, with its pixels: SwiftUI keeps no path for it.',
      'A picture from the network by its URL, when you mark the view with it. You can change the URL, or keep it out, before it is recorded.',
      'Taps, scrolling, input values (masked by default), the keyboard, screen names and your own custom events.',
      'Web pages inside the web views you choose, recorded with rrweb in the page, for the origins you list.',
    ],
    doesNot: [
      'Screenshots or video of the screen, or the pixels of any picture that is not a small one-color one. A picture with no URL is an empty box of its size.',
      'What an app draws in a Canvas, until the SDK records it. It is a labelled placeholder.',
      'What a user types, unless you unmask it.',
    ],
    note: 'Version 0.1.0 is released as a Swift package from the GitHub repo. An app\'s own UIKit screens come in the next release. It is tested in simulators and has not been checked on a device yet, and its API can still change before 1.0.',
  },
  flutter: {
    facts: [
      { label: 'Language', value: 'Dart, with Kotlin and Swift on Android and iOS' },
      { label: 'Reads', value: 'What Flutter paints, in Dart' },
      { label: 'Runs on', value: 'Flutter 3.44 and up' },
      { label: 'Platforms', value: 'Android, iOS, the web, macOS, Windows and Linux' },
    ],
    records: [
      'Flutter screens, read in Dart from what Flutter paints: Flutter draws its UI itself and uses no native views for it.',
      'Material, Cupertino and an app\'s own widgets alike: texts with their style and line breaks, boxes with their colors, borders, corners and shadows, and what a widget draws in code as shapes and lines.',
      'An icon as the outline of its letter, read from the icon font among the app\'s assets.',
      'On Android and iOS, one recording made by the Android or iOS SDK, so native views inside a Flutter screen and native screens over it are in it too.',
      'On the web, one rrweb recording of the page with the Flutter screens added to it, which plays in rrweb\'s player as it is.',
      'Markers around a widget that block, mask, unmask or leave out what is inside it.',
      'Web pages inside RRWebView on Android and iOS, recorded with rrweb in the page, for the origins you list.',
      'Taps, scrolling, input values (masked by default), screen names and your own custom events.',
    ],
    doesNot: [
      'Screenshots, bitmaps or video of the screen.',
      'A screen under another one, or a row of a list that is not on the screen: only what is painted is recorded.',
      'What a user types, unless you unmask it.',
    ],
    note: 'Not on pub.dev yet. The two packages, rrmobile_record and rrmobile_upload, are built and tried in the repo\'s example app, on all six platforms. Its specs are still drafts, and its API can still change before 1.0.',
  },
  'react-native': {
    facts: [
      { label: 'Language', value: 'TypeScript, with Kotlin and Swift bridges' },
      { label: 'Records through', value: 'The Android and iOS SDKs' },
      { label: 'Runs on', value: 'React Native 0.87 and up, New Architecture' },
      { label: 'Expo', value: 'SDK 58 and up, in a development build' },
    ],
    records: [
      'React Native screens on Android and iOS, read by the Android and iOS SDKs from the native views React Native draws with.',
      'Text, images, inputs and controls as the native SDKs record them, in the same wireframe format as every other SDK.',
      'Screen names from React Navigation or Expo Router, set from JavaScript.',
      'Markers around a component that block, mask, unmask or leave out what is inside it.',
      'Web pages inside RRWebView, recorded with rrweb in the page, for the origins you list.',
      'Taps, scrolling, input values (masked by default) and your own custom events.',
    ],
    doesNot: ['Screenshots, bitmaps or video of the screen.', 'What a user types, unless you unmask it.'],
    note: 'Not on npm yet. The two packages, @rrmobile/react-native-record and @rrmobile/react-native-upload, are built and tried in the repo\'s example apps, a bare app and an Expo app. Its API can still change before 1.0.',
  },
  kmp: {
    facts: [
      { label: 'Language', value: 'Kotlin' },
      { label: 'Records', value: 'Compose Multiplatform, and the native screens around it' },
      { label: 'Targets', value: 'Android, iOS, the desktop and the web' },
      { label: 'Built with', value: 'Kotlin 2.5 and Compose Multiplatform 1.13' },
    ],
    records: [
      'Compose Multiplatform screens on all four targets: texts with their style and line breaks, boxes with their colors, borders, corners and shadows, and what a screen draws in code as shapes and lines.',
      'Text fields, check boxes, switches, sliders and progress indicators as inputs and controls.',
      'On Android and iOS, one recording made by the Android or iOS SDK, so SwiftUI, UIKit and Android Views screens, and native views inside a Compose screen, are in it too.',
      'On the web, one rrweb recording of the page with the Compose canvas added to it, which plays in rrweb\'s player as it is.',
      'On the desktop, a recording the SDK makes and sends itself, with the mouse as a cursor in the replay.',
      'Markers on a composable that block, mask, unmask or leave out what is inside it.',
      'Taps, scrolling, input values (masked by default), screen names and your own custom events, set once in shared code.',
    ],
    doesNot: [
      'Screenshots, bitmaps or video of the screen, on any target.',
      'A Swing component in a desktop window. It is a labelled placeholder.',
      'What a user types, unless you unmask it.',
    ],
    note: 'Not on Maven Central yet. The artifacts, io.rrmobile.kmp:record, record-compose and upload, are built and tried in the repo\'s example app, on all four targets. Its specs are still drafts, and its API can still change before 1.0.',
  },
}

export const kotlinSample = `RRMobileUpload.start(
    application,
    UploadOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
    ),
)

RRMobileUpload.addMeta(mapOf("plan" to "pro"))`

export const wireframeSample = `{
  "id": 162,
  "type": "text",
  "x": 16, "y": 32,
  "width": 145.9, "height": 28.2,
  "style": {
    "color": "#ffffff",
    "fontSize": 22,
    "fontWeight": 700,
    "lineHeight": 28
  },
  "text": "Bags that work"
}`

export const rrwebSample = `{
  "type": 2,
  "tagName": "div",
  "attributes": {
    "class": "rrm rrm-text rrm-lines",
    "style": "left: 16px; top: 32px;
      width: 145.9px; height: 28.2px;
      color: #ffffff; font-size: 22px;
      font-weight: 700; line-height: 28px"
  },
  "childNodes": [
    { "type": 3, "textContent": "Bags that work" }
  ]
}`
