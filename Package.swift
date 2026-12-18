// swift-tools-version: 5.9
import PackageDescription

// The iOS SDK (specs/platforms/ios.md). The sources are in sdks/ios. Apps add it from this repo with
// Swift Package Manager, and each release has the same two modules as XCFrameworks (decision 0026).
let package = Package(
    name: "rrmobile",
    platforms: [.iOS(.v17)],
    products: [
        // The recorder.
        .library(name: "RRMobileRecorder", targets: ["RRMobileRecorder"]),
        // The uploader. It brings the recorder with it.
        .library(name: "RRMobileUploader", targets: ["RRMobileUploader"]),
    ],
    targets: [
        .target(
            name: "RRMobileRecorder",
            path: "sdks/ios/Sources/RRMobileRecorder",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .target(
            name: "RRMobileUploader",
            dependencies: ["RRMobileRecorder"],
            path: "sdks/ios/Sources/RRMobileUploader",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .testTarget(
            name: "RRMobileRecorderTests",
            dependencies: ["RRMobileRecorder"],
            path: "sdks/ios/Tests/RRMobileRecorderTests"
        ),
        .testTarget(
            name: "RRMobileUploaderTests",
            dependencies: ["RRMobileUploader"],
            path: "sdks/ios/Tests/RRMobileUploaderTests"
        ),
    ]
)
