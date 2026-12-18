#!/bin/bash
# Builds RRMobileRecorder.xcframework and RRMobileUploader.xcframework from the package at the repo root,
# for iOS devices and the simulator, as each release does (decision 0026). Each is zipped beside it, and
# checksums.txt gives the SHA-256 checksum of each zip.
#
#   sdks/ios/scripts/build-xcframeworks.sh [output folder]
#
# The output folder is .build/xcframeworks at the repo root unless one is given. What the script writes
# there from an earlier run is removed first; nothing else in the folder is touched.
#
# The modules are built for distribution (library evolution), so an app built with a later Swift can use
# them. The uploader is built against the recorder's framework, so it links to it and holds no copy of it.
#
# The module RRMobileUploader holds a type of the same name, so a module interface that wrote
# RRMobileUploader.MetaValue would find the type, not the module. The interfaces name each module by an
# alias instead (-alias-module-names-in-module-interface). Swift 6.2 and 6.3 were checked to read them.
#
# The XCFrameworks are not signed (decision 0026).
set -euo pipefail

root=$(cd "$(dirname "$0")/../../.." && pwd)
out=${1:-"$root/.build/xcframeworks"}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$out"
out=$(cd "$out" && pwd)
for name in RRMobileRecorder RRMobileUploader; do
    rm -rf "$out/$name.xcframework" "$out/$name.xcframework.zip"
done
rm -f "$out/checksums.txt"

# The version the SDK declares, which each framework's Info.plist carries too.
version=$(sed -n 's/.*public static let version = "\(.*\)".*/\1/p' "$root/sdks/ios/Sources/RRMobileRecorder/RRMobile.swift")
if [ -z "$version" ]; then
    echo "No version in RRMobile.swift." >&2
    exit 1
fi

# Archives the module of the package in $1, whose scheme has the module's name, for one platform, and
# puts its framework, with its Swift interface and its privacy manifest, in $work/frameworks/<platform>.
archive() {
    local package=$1 module=$2 platform=$3
    local name=${platform// /-}
    local archive_path="$work/archives/$module-$name.xcarchive"
    local derived="$work/derived/$module-$name"

    (cd "$package" && xcodebuild archive \
        -scheme "$module" \
        -destination "generic/platform=$platform" \
        -archivePath "$archive_path" \
        -derivedDataPath "$derived" \
        SKIP_INSTALL=NO \
        BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
        OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -alias-module-names-in-module-interface' \
        MARKETING_VERSION="$version" \
        CURRENT_PROJECT_VERSION="$version" \
        -quiet)

    local framework
    framework=$(find "$archive_path/Products" -type d -name "$module.framework" -print -quit)
    if [ -z "$framework" ]; then
        echo "No $module.framework in the $platform archive." >&2
        exit 1
    fi

    local target="$work/frameworks/$name/$module.framework"
    mkdir -p "$(dirname "$target")"
    cp -R "$framework" "$target"

    # Swift Package Manager leaves the module's interface beside the framework, not in it.
    local module_dir
    module_dir=$(find "$derived/Build/Intermediates.noindex/ArchiveIntermediates/$module/BuildProductsPath" \
        -type d -name "$module.swiftmodule" -print -quit)
    if [ -z "$module_dir" ] || ! ls "$module_dir"/*.swiftinterface > /dev/null 2>&1; then
        echo "No Swift interface for $module ($platform)." >&2
        exit 1
    fi
    mkdir -p "$target/Modules"
    rm -rf "$target/Modules/$module.swiftmodule"
    cp -R "$module_dir" "$target/Modules/$module.swiftmodule"
    # Only the interfaces and the documentation: a compiled module only fits the compiler that made it.
    find "$target/Modules/$module.swiftmodule" -type f ! -name "*.swiftinterface" ! -name "*.swiftdoc" -delete
    rm -rf "$target/Modules/$module.swiftmodule/Project"

    # The privacy manifest goes in the framework itself, where App Store Connect reads it. In the package
    # it is the target's only resource, and the SDK never loads it, so the copies here build no bundle.
    cp "$package/sdks/ios/Sources/$module/PrivacyInfo.xcprivacy" "$target/PrivacyInfo.xcprivacy"

    # The simulator's framework comes signed for this machine only (ad hoc), and the files added above
    # break that signature, so it is signed again the same way. The device's framework comes unsigned.
    if [ -d "$target/_CodeSignature" ]; then
        codesign --force --sign - --timestamp=none "$target"
    fi

    local dsym
    dsym=$(find "$archive_path/dSYMs" -type d -name "$module.framework.dSYM" -print -quit)
    if [ -n "$dsym" ]; then
        cp -R "$dsym" "$work/frameworks/$name/"
    fi
}

# Makes the XCFramework of a module from its two frameworks, and zips it.
assemble() {
    local module=$1
    local args=()
    for name in iOS iOS-Simulator; do
        args+=(-framework "$work/frameworks/$name/$module.framework")
        if [ -d "$work/frameworks/$name/$module.framework.dSYM" ]; then
            args+=(-debug-symbols "$work/frameworks/$name/$module.framework.dSYM")
        fi
    done
    xcodebuild -create-xcframework "${args[@]}" -output "$out/$module.xcframework"
    (cd "$out" && ditto -c -k --sequesterRsrc --keepParent "$module.xcframework" "$module.xcframework.zip")
}

# 1. The recorder, from a copy of the package whose recorder product is a dynamic framework.
recorder_package="$work/recorder"
mkdir -p "$recorder_package/sdks/ios/Sources"
cp -R "$root/sdks/ios/Sources/RRMobileRecorder" "$recorder_package/sdks/ios/Sources/"
cat > "$recorder_package/Package.swift" <<'SWIFT'
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RRMobileRecorder",
    platforms: [.iOS(.v17)],
    products: [.library(name: "RRMobileRecorder", type: .dynamic, targets: ["RRMobileRecorder"])],
    targets: [
        .target(
            name: "RRMobileRecorder",
            path: "sdks/ios/Sources/RRMobileRecorder",
            exclude: ["PrivacyInfo.xcprivacy"]
        ),
    ]
)
SWIFT
archive "$recorder_package" RRMobileRecorder "iOS"
archive "$recorder_package" RRMobileRecorder "iOS Simulator"
assemble RRMobileRecorder

# 2. The uploader, built against the recorder's XCFramework rather than its sources.
uploader_package="$work/uploader"
mkdir -p "$uploader_package/sdks/ios/Sources"
cp -R "$root/sdks/ios/Sources/RRMobileUploader" "$uploader_package/sdks/ios/Sources/"
cp -R "$out/RRMobileRecorder.xcframework" "$uploader_package/"
cat > "$uploader_package/Package.swift" <<'SWIFT'
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RRMobileUploader",
    platforms: [.iOS(.v17)],
    products: [.library(name: "RRMobileUploader", type: .dynamic, targets: ["RRMobileUploader"])],
    targets: [
        .binaryTarget(name: "RRMobileRecorder", path: "RRMobileRecorder.xcframework"),
        .target(
            name: "RRMobileUploader",
            dependencies: ["RRMobileRecorder"],
            path: "sdks/ios/Sources/RRMobileUploader",
            exclude: ["PrivacyInfo.xcprivacy"]
        ),
    ]
)
SWIFT
archive "$uploader_package" RRMobileUploader "iOS"
archive "$uploader_package" RRMobileUploader "iOS Simulator"
assemble RRMobileUploader

(cd "$out" && shasum -a 256 RRMobileRecorder.xcframework.zip RRMobileUploader.xcframework.zip > checksums.txt)
echo "Built version $version in $out:"
cat "$out/checksums.txt"
