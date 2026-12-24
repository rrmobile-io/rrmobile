---
title: Install on iOS
sidebarTitle: Install
description: What the iOS SDK needs, how its Swift package or XCFrameworks are added to an app, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on iOS

The iOS SDK is released: its first version is 0.1.0.

This guide uses the names of 0.2.0, the next version, which is not released yet. In 0.1.0 the products are `RRMobileRecorder` and `RRMobileUploader`, and the uploader's types are `RRMobileUploader`, `UploaderOptions` and `RRMobileUploaderError`.

## Requirements

| Requires  | iOS 17 and later                                                                                                                |
| --------- | ------------------------------------------------------------------------------------------------------------------------------- |
| SwiftUI   | Tested on simulators of iOS 17.5, 18.5 and 26.5. Not checked on a device yet                                                    |
| UIKit     | The UIKit views SwiftUI puts on the screen. An app's own UIKit screens from the version after 0.1.0 ([UIKit](/guide/ios/uikit)) |
| Web pages | Pages inside a `WKWebView` are recorded with rrweb ([Web views](/features/004-web-views))                                       |

SwiftUI has no public tree of views. The SDK reads what each SwiftUI screen last drew, and the UIKit views among it ([iOS](/platforms/ios#how-a-screen-is-read)). A UIKit screen is read from its views and the layers the app adds to them, and a screen that mixes the two is one screen. It records the screen, what changes on it, touches, scrolling, typing and the keyboard.

## Add the package

The SDK is one Swift package with two library products and one version, released together:

| Product          | What it is                                                                                |
| ---------------- | ----------------------------------------------------------------------------------------- |
| `RRMobileRecord` | Records the UI and hands its events to the app                                            |
| `RRMobileUpload` | Starts the recorder and sends its events to a backend. It brings `RRMobileRecord` with it |

An app adds the package in Xcode, with File, Add Package Dependencies and the address `https://github.com/rrmobile-io/rrmobile`, or in its own `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/rrmobile-io/rrmobile", .upToNextMinor(from: "0.2.0")),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [
            .product(name: "RRMobileRecord", package: "rrmobile"),
            .product(name: "RRMobileUpload", package: "rrmobile"),
        ]
    ),
]
```

- `.upToNextMinor` takes the fixes of 0.2 and no later 0.x version, because below 1.0 a new minor version may change the API. In Xcode, choose Up to Next Minor Version.
- An app that sends its events itself needs only `RRMobileRecord`. See [Record without the uploader](/guide/ios/record#record-without-the-uploader).
- An app that has a type with the name of one of the SDK's names the SDK's by its module, such as `RRMobileRecord.Event`.
- The SDK depends on no library that is not Apple's, and each product carries a privacy manifest.
- The SDK reads SwiftUI's own structure, by reflection and without calling private API ([iOS](/platforms/ios#private-structure-and-the-app-store)). Whether App Review accepts it is not known until an app with it has been reviewed.

## Without Swift Package Manager

Each release also has two XCFrameworks on its [GitHub release](https://github.com/rrmobile-io/rrmobile/releases), `RRMobileRecord.xcframework.zip` and `RRMobileUpload.xcframework.zip`, with the SHA-256 checksum of each in the release's notes. They are not signed, so Xcode shows them as not signed: compare each zip with its checksum before adding it.

- Add both to the app's target with Embed & Sign, which signs them with the app. The uploader's framework links to the recorder's.
- They are built with the Xcode the release names. The app needs that Xcode or a later one.
- They are built for distribution, so an enum of the SDK's may gain cases in a later version. A `switch` over one, such as `Annotation`, needs an `@unknown default` case.

## From a copy of the repo

The SDK can be used from a copy of the repo, as the example app in `apps/ios` does, for example to try a change before it is released. In Xcode, choose File, Add Package Dependencies, Add Local, and pick the repo's root folder, which holds the `Package.swift`. Then add `RRMobileRecord` and `RRMobileUpload` to the app's target.

Next: [Record on iOS](/guide/ios/record).
