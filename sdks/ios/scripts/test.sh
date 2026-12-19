#!/bin/bash
# Builds the iOS SDK and runs the unit tests of both products on an iPhone simulator, as CI does
# (decision 0026). It picks the first available iPhone on the newest iOS runtime unless a simulator's
# name or ID is given.
#
#   sdks/ios/scripts/test.sh ["iPhone 17 Pro" | <simulator ID>]
set -euo pipefail

root=$(cd "$(dirname "$0")/../../.." && pwd)

if [ $# -gt 0 ]; then
    choice=$1
else
    choice=$(xcrun simctl list devices available --json | python3 -I -c '
import json, sys
runtimes = json.load(sys.stdin)["devices"]
def version(runtime):
    tail = runtime.rsplit(".", 1)[-1]  # com.apple.CoreSimulator.SimRuntime.iOS-26-5
    if not tail.startswith("iOS-"):
        return None
    return tuple(int(part) for part in tail[4:].split("-"))
ios = sorted((v, r) for r in runtimes if (v := version(r)) is not None)
for _, runtime in reversed(ios):
    phones = [d for d in runtimes[runtime] if d["name"].startswith("iPhone")]
    if phones:
        print(phones[0]["udid"])
        break
')
    if [ -z "$choice" ]; then
        echo "No iPhone simulator is available." >&2
        exit 1
    fi
fi

case $choice in
    *-*-*-*-*) destination="platform=iOS Simulator,id=$choice" ;;
    *) destination="platform=iOS Simulator,name=$choice" ;;
esac

# The results, from which the message of each failure is printed again at the end.
results=$(mktemp -d)
trap 'rm -rf "$results"' EXIT

echo "Testing on: $destination"
cd "$root"
# The log shows each test as it starts and ends, with its time, and each error and warning with its
# line; the rest of xcodebuild's output is left out. A test that runs for 5 minutes is stopped and
# fails, so one that hangs cannot hold up the others.
set +e
xcodebuild test -scheme rrmobile-Package -destination "$destination" \
    -resultBundlePath "$results/Tests.xcresult" \
    -test-timeouts-enabled YES -default-test-execution-time-allowance 300 -maximum-test-execution-time-allowance 300 \
    2>&1 | grep --line-buffered -E '^Test (Case|Suite) |: (error|warning): |^[[:space:]]+Executed |^\*\* '
status=${PIPESTATUS[0]}
set -e
if [ "$status" -ne 0 ] && [ -d "$results/Tests.xcresult" ]; then
    xcrun xcresulttool get test-results summary --path "$results/Tests.xcresult" | python3 -I -c '
import json, sys
for failure in json.load(sys.stdin).get("testFailures", []):
    print("Failed:", failure["testIdentifierString"] + ":", failure["failureText"])
' || true
fi
exit "$status"
