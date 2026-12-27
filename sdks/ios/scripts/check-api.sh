#!/bin/bash
# Compares the public API of the iOS SDK with the files in sdks/ios/api, as CI does, and fails when they
# differ. With --update it writes the files instead, which is for a change to the API that is meant.
#
#   sdks/ios/scripts/check-api.sh [--update]
#
# A file is the Swift interface the compiler writes for the module, as a release's XCFramework has it, with
# what is marked @_spi too: apps do not call that, but rrmobile's other SDKs do, and they are released apart
# from this one. The declarations are sorted, so moving one to another file changes nothing here.
#
# Another Xcode can write some lines in another way, so the script uses CI's if it is installed, unless
# DEVELOPER_DIR names one.
set -euo pipefail

root=$(cd "$(dirname "$0")/../../.." && pwd)
cd "$root"

update=false
case "$#:${1:-}" in
    0:) ;;
    1:--update) update=true ;;
    *)
        echo "Usage: sdks/ios/scripts/check-api.sh [--update]" >&2
        exit 2
        ;;
esac

ci_xcode=$(sed -n 's/^ *DEVELOPER_DIR: *//p' .github/workflows/ios-tests.yml)
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d "$ci_xcode" ]; then
    export DEVELOPER_DIR=$ci_xcode
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)

# Compiles the module's declarations only, for distribution as a release is, and writes its interface,
# without the lines about the compiler and the imports, to $work/<module>.api. The compiler does not read
# the interface back: it would take RRMobileUpload.MetaValue for a part of the type RRMobileUpload, not of
# the module (build-xcframeworks.sh).
interface() {
    local module=$1
    find "sdks/ios/Sources/$module" -name '*.swift' | LC_ALL=C sort > "$work/$module.files"
    xcrun swiftc -emit-module -module-name "$module" -swift-version 5 -enable-library-evolution \
        -sdk "$sdk" -target arm64-apple-ios17.0-simulator -I "$work" -suppress-warnings \
        -no-verify-emitted-module-interface \
        -emit-module-path "$work/$module.swiftmodule" \
        -emit-module-interface-path "$work/$module.swiftinterface" \
        -emit-private-module-interface-path "$work/$module.private.swiftinterface" \
        "@$work/$module.files"
    python3 -I -c '
import re, sys
declarations, lines, conditions, start = [], [], 0, ""
for line in sys.stdin.read().splitlines():
    if re.match(r"//|(@\S+ )*import ", line) or not line.strip():
        continue
    # A default value that is a closure has the line breaks of the code, which are no part of the API.
    line = start + " " + line.strip() if start else line.rstrip()
    start = line if line.count("(") > line.count(")") else ""
    if start:
        continue
    lines.append(line)
    conditions += line.startswith("#if") - line.startswith("#endif")
    # A declaration goes on while its lines are indented, open a body or are attributes only.
    if conditions or line[0] == " " or line.endswith("{") or re.fullmatch(r"@\w+(\(.*\))?", line):
        continue
    declarations.append("\n".join(lines))
    lines = []
if start or lines or not declarations:
    sys.exit("The Swift interface is not as expected: see interface() in check-api.sh.")
print("\n".join(sorted(declarations)))
' < "$work/$module.private.swiftinterface" > "$work/$module.api"
}

# The uploader is compiled against the recorder.
interface RRMobileRecord
interface RRMobileUpload

if $update; then
    mkdir -p sdks/ios/api
    cp "$work/RRMobileRecord.api" "$work/RRMobileUpload.api" sdks/ios/api/
    echo "Wrote sdks/ios/api/RRMobileRecord.api and sdks/ios/api/RRMobileUpload.api."
    exit
fi

same=true
for module in RRMobileRecord RRMobileUpload; do
    file=sdks/ios/api/$module.api
    if [ ! -f "$file" ]; then
        echo "$file is missing."
        same=false
    elif ! diff -u -L "$file" -L "the code" "$file" "$work/$module.api"; then
        same=false
    fi
done
if ! $same; then
    cat >&2 <<TEXT

The public API of the iOS SDK is not what sdks/ios/api says. If the change is meant, run
sdks/ios/scripts/check-api.sh --update and commit the files with it. If not, fix the code.
Read with $(xcodebuild -version | head -1); CI uses $ci_xcode.
TEXT
    exit 1
fi
echo "The public API of the iOS SDK is what sdks/ios/api says."
