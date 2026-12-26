---
title: Install on iOS
sidebarTitle: Install
description: What the iOS SDK needs, how its Swift package or XCFrameworks are added to an app, and how to use it from a copy of the repo.
status: accepted
order: 1
---

# Install on iOS

The iOS SDK is a Swift package. The [changelog](https://github.com/rrmobile-io/rrmobile/blob/main/sdks/ios/CHANGELOG.md) says what each version changes, and what to rename in an app that comes from 0.1.0.

A coding assistant can add it for you, with [this prompt](/guide/assistant).

## Requirements

| Requires  | iOS 17 and later                                                                                 |
| --------- | ------------------------------------------------------------------------------------------------ |
| SwiftUI   | Tested on simulators of iOS 17.5, 18.5 and 26.5                                                  |
| UIKit     | An app's own screens, and the UIKit views SwiftUI puts on the screen ([UIKit](/guide/ios/uikit)) |
| Web pages | Pages inside a `WKWebView` are recorded with rrweb ([Web views](/features/004-web-views))        |

SwiftUI has no public tree of views. The SDK reads what each SwiftUI screen last drew, and the UIKit views among it. A UIKit screen is read from its views and the layers the app adds to them, and a screen that mixes the two is one screen. It records the screen, what changes on it, touches, scrolling, typing and the keyboard.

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

- `.upToNextMinor` takes the fixes of that minor version and no later one, because below 1.0 a new minor version may change the API. In Xcode, choose Up to Next Minor Version.
- An app that sends its events itself needs only `RRMobileRecord`. See [Record without the uploader](/guide/ios/record#record-without-the-uploader).
- An app that has a type with the name of one of the SDK's names the SDK's by its module, such as `RRMobileRecord.Event`.
- The SDK depends on no library that is not Apple's, and each product carries a privacy manifest.
- The SDK reads SwiftUI's own structure, by reflection and without calling private API.

### In the project file

Xcode writes the package into the app's `project.pbxproj`. To add it there without Xcode's window, as a script or a coding assistant does, add these objects, with IDs of 24 hexadecimal digits that the file does not use yet:

```text
AA0000000000000000000001 /* XCRemoteSwiftPackageReference "rrmobile" */ = {
	isa = XCRemoteSwiftPackageReference;
	repositoryURL = "https://github.com/rrmobile-io/rrmobile";
	requirement = {
		kind = upToNextMinorVersion;
		minimumVersion = 0.2.0;
	};
};
AA0000000000000000000002 /* RRMobileRecord */ = {
	isa = XCSwiftPackageProductDependency;
	package = AA0000000000000000000001 /* XCRemoteSwiftPackageReference "rrmobile" */;
	productName = RRMobileRecord;
};
AA0000000000000000000003 /* RRMobileUpload */ = {
	isa = XCSwiftPackageProductDependency;
	package = AA0000000000000000000001 /* XCRemoteSwiftPackageReference "rrmobile" */;
	productName = RRMobileUpload;
};
AA0000000000000000000004 /* RRMobileRecord in Frameworks */ = {isa = PBXBuildFile; productRef = AA0000000000000000000002 /* RRMobileRecord */; };
AA0000000000000000000005 /* RRMobileUpload in Frameworks */ = {isa = PBXBuildFile; productRef = AA0000000000000000000003 /* RRMobileUpload */; };
```

Then name them in three lists, and add a list that is not there yet:

| List                                                        | What it gets                 |
| ----------------------------------------------------------- | ---------------------------- |
| `packageReferences` of the `PBXProject`                     | The package                  |
| `packageProductDependencies` of the app's `PBXNativeTarget` | The two products             |
| `files` of that target's `PBXFrameworksBuildPhase`          | The two `PBXBuildFile` lines |

The next build writes a `Package.resolved` inside the project or the workspace. Keep it with the app's code.

## Without Swift Package Manager

Each release also has two XCFrameworks on its [GitHub release](https://github.com/rrmobile-io/rrmobile/releases), `RRMobileRecord.xcframework.zip` and `RRMobileUpload.xcframework.zip`, with the SHA-256 checksum of each in the release's notes. They are not signed, so Xcode shows them as not signed: compare each zip with its checksum before adding it.

- Add both to the app's target with Embed & Sign, which signs them with the app. The uploader's framework links to the recorder's.
- They are built with the Xcode the release names. The app needs that Xcode or a later one.
- They are built for distribution, so an enum of the SDK's may gain cases in a later version. A `switch` over one, such as `Annotation`, needs an `@unknown default` case.

## From a copy of the repo

The SDK can be used from a copy of the repo, as the example app in `apps/ios` does, for example to try a change before it is released. In Xcode, choose File, Add Package Dependencies, Add Local, and pick the repo's root folder, which holds the `Package.swift`. Then add `RRMobileRecord` and `RRMobileUpload` to the app's target.

Next: [Record on iOS](/guide/ios/record).
