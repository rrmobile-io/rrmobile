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
      { label: 'Records', value: 'Jetpack Compose' },
      { label: 'Also in v1', value: 'Android Views' },
      { label: 'Runs on', value: 'Android 7 (API 24) and up' },
      { label: 'Compose tested', value: '1.10, 1.12 and 1.13' },
    ],
    records: [
      'Every view on a Compose screen, in draw order: its position, size, background, border and shape.',
      'Text with its font, size, weight, color and line breaks.',
      'Icons and vector drawings as their paths, and controls such as switches, sliders and progress indicators as they look.',
      'Drawings an app makes in code, as paths.',
      'Web pages inside the web views you choose, recorded with rrweb in the page, for the origins you list.',
      'Taps, scrolling, input values (masked by default), screen names and your own custom events.',
    ],
    doesNot: [
      'Screenshots, bitmaps or video of the screen. Content with no structure to read, such as a map or a video, becomes a labelled placeholder.',
      'Screens built with Android Views, until the SDK records them. They are part of v1, in the same SDK.',
      'What a user types, unless you unmask it.',
    ],
    note: 'The SDK is being built, and its example app records with it today. Nothing is published yet.',
  },
  ios: {
    facts: [
      { label: 'Language', value: 'Swift' },
      { label: 'Will record', value: 'SwiftUI and UIKit' },
      { label: 'Build order', value: 'After Android' },
    ],
    records: [
      'SwiftUI and UIKit screens, in the same wireframe format as every other SDK, so the same converter and player replay them.',
      'The same privacy rules: typed input masked by default, never a screenshot.',
    ],
    doesNot: ['Screenshots, bitmaps or video of the screen.'],
    note: 'Planned. SwiftUI has no public view tree to walk, so how the SDK reads a screen is being worked out first.',
  },
  flutter: {
    facts: [
      { label: 'Language', value: 'Dart' },
      { label: 'Will record', value: "Flutter's own widget tree" },
      { label: 'Depends on', value: 'Nothing native' },
      { label: 'Build order', value: 'After Android' },
    ],
    records: [
      'Flutter screens, read from Flutter\'s own tree: Flutter draws its UI itself and uses no native views for it.',
      'The same wireframe format and privacy rules as every other SDK.',
    ],
    doesNot: ['Screenshots, bitmaps or video of the screen.'],
    note: 'Planned. The Flutter SDK stands on its own and does not use the Android or iOS SDKs.',
  },
  'react-native': {
    facts: [
      { label: 'Language', value: 'TypeScript, with thin native bridges' },
      { label: 'Records through', value: 'The Android and iOS SDKs' },
      { label: 'Build order', value: 'After Android and iOS' },
    ],
    records: [
      'React Native screens, through the native SDKs, with a JavaScript API on top.',
      'The same wireframe format and privacy rules as every other SDK.',
    ],
    doesNot: ['Screenshots, bitmaps or video of the screen.'],
    note: 'Planned. React Native draws its screens with Android Views and UIKit, so this SDK comes after the native SDKs record those, both of which are part of v1.',
  },
}

export const kotlinSample = `RRMobileUploader.start(
    application,
    UploaderOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_...",
    ),
)

RRMobileUploader.addMeta(mapOf("plan" to "pro"))`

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
