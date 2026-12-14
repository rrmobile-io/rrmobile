// swift-tools-version: 5.9
import PackageDescription

// The iOS SDK (specs/platforms/ios.md). The sources are in sdks/ios.
let package = Package(
    name: "rrmobile",
    platforms: [.iOS(.v17)],
    products: [
        // The recorder.
        .library(name: "RRMobile", targets: ["RRMobile"]),
        // The uploader. It brings the recorder with it.
        .library(name: "RRMobileUploader", targets: ["RRMobileUploader"]),
    ],
    targets: [
        .target(
            name: "RRMobile",
            path: "sdks/ios/Sources/RRMobile",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .target(
            name: "RRMobileUploader",
            dependencies: ["RRMobile"],
            path: "sdks/ios/Sources/RRMobileUploader",
            resources: [.copy("PrivacyInfo.xcprivacy")]
        ),
        .testTarget(
            name: "RRMobileTests",
            dependencies: ["RRMobile"],
            path: "sdks/ios/Tests/RRMobileTests"
        ),
        .testTarget(
            name: "RRMobileUploaderTests",
            dependencies: ["RRMobileUploader"],
            path: "sdks/ios/Tests/RRMobileUploaderTests"
        ),
    ]
)
