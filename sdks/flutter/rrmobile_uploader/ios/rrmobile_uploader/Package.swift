// swift-tools-version: 5.9
import Foundation
import PackageDescription

// The iOS SDK this package was released with: it records, and this package is its guest
// (specs/feature-specs/012-flutter-on-android-and-ios.md). Inside the rrmobile repository the SDK is
// the package at its root, five folders up, and the plugin builds against it as it is there.
let rrmobileIOSVersion: Version = "0.2.0"
let here = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath().deletingLastPathComponent()
let root = here.appendingPathComponent("../../../../..").standardizedFileURL
let inRepository = FileManager.default.fileExists(atPath: root.appendingPathComponent("Package.swift").path)
    && FileManager.default.fileExists(atPath: root.appendingPathComponent("sdks/ios/Sources/RRMobileRecorder").path)
let sdk: Package.Dependency = inRepository
    ? .package(name: "rrmobile", path: root.path)
    : .package(url: "https://github.com/rrmobile-io/rrmobile", exact: rrmobileIOSVersion)

let package = Package(
    name: "rrmobile_uploader",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .library(name: "rrmobile-uploader", targets: ["rrmobile_uploader"])
    ],
    dependencies: [sdk],
    targets: [
        .target(
            name: "rrmobile_uploader",
            dependencies: [
                .product(name: "RRMobileRecorder", package: "rrmobile"),
                .product(name: "RRMobileUploader", package: "rrmobile"),
            ]
        )
    ]
)
