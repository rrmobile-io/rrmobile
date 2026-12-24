// swift-tools-version: 5.9
import PackageDescription

// The iOS SDK (specs/platforms/ios.md). The sources are in sdks/ios. Apps add it from this repo with
// Swift Package Manager, and each release has the same two modules as XCFrameworks (decision 0026).
let package = Package(
    name: "rrmobile",
    platforms: [.iOS(.v17)],
    products: [
        // The recorder.
        .library(name: "RRMobileRecord", targets: ["RRMobileRecord"]),
        // The uploader. It brings the recorder with it.
        .library(name: "RRMobileUpload", targets: ["RRMobileUpload"]),
    ],
    targets: [
        .target(
            name: "RRMobileRecord",
            path: "sdks/ios/Sources/RRMobileRecord",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .target(
            name: "RRMobileUpload",
            dependencies: ["RRMobileRecord"],
            path: "sdks/ios/Sources/RRMobileUpload",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .testTarget(
            name: "RRMobileRecordTests",
            dependencies: ["RRMobileRecord"],
            path: "sdks/ios/Tests/RRMobileRecordTests"
        ),
        .testTarget(
            name: "RRMobileUploadTests",
            dependencies: ["RRMobileUpload"],
            path: "sdks/ios/Tests/RRMobileUploadTests"
        ),
    ]
)
