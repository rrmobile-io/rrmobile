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

# The results, from which the end of the log is made.
results=$(mktemp -d)
trap 'rm -rf "$results"' EXIT

# On GitHub Actions the web view tests that show a page are skipped: there the first web views of a
# run stay blank for minutes (sdks/ios/README.md). xcodebuild passes TEST_RUNNER_ variables to the
# tests without the prefix.
if [ -n "${GITHUB_ACTIONS:-}" ]; then
    export TEST_RUNNER_RRMOBILE_SKIP_WEB_PAGES=1
fi

echo "Testing on: $destination"
cd "$root"
# The log shows each test as it starts and ends, with its time, and each error and warning with its
# line; the rest of xcodebuild's output is left out. A test that runs for three minutes is stopped
# and fails, so one that hangs cannot hold up the others. A Mac of GitHub's can stall for a minute or
# two, so a shorter limit fails tests that have nothing wrong with them.
set +e
xcodebuild test -scheme rrmobile-Package -destination "$destination" \
    -resultBundlePath "$results/Tests.xcresult" \
    -test-timeouts-enabled YES -default-test-execution-time-allowance 180 -maximum-test-execution-time-allowance 180 \
    2>&1 | grep --line-buffered -E '^Test (Case|Suite) |: (error|warning): |^[[:space:]]+Executed |^\*\* '
status=${PIPESTATUS[0]}
set -e
if [ -d "$results/Tests.xcresult" ]; then
    # Each skipped test with its reason, and each test that took more than 10 seconds, which each test
    # should not. On GitHub Actions they are warnings on the run's page too.
    xcrun xcresulttool get test-results tests --path "$results/Tests.xcresult" | python3 -I -c '
import json, os, sys
mark = "::warning::" if os.environ.get("GITHUB_ACTIONS") else ""
def walk(node):
    if node.get("nodeType") == "Test Case":
        name = node.get("nodeIdentifier") or node.get("name", "")
        seconds = node.get("durationInSeconds", 0)
        if node.get("result") == "Skipped":
            reasons = [child.get("name", "") for child in node.get("children", [])]
            print("Skipped:", name + ":", " ".join(reasons))
        if seconds > 10:
            print(mark + "Slow: " + name + " took %.1f seconds, more than 10" % seconds)
    for child in node.get("children", []):
        walk(child)
for node in json.load(sys.stdin).get("testNodes", []):
    walk(node)
' || true
fi
if [ "$status" -ne 0 ] && [ -d "$results/Tests.xcresult" ]; then
    xcrun xcresulttool get test-results summary --path "$results/Tests.xcresult" | python3 -I -c '
import json, sys
for failure in json.load(sys.stdin).get("testFailures", []):
    print("Failed:", failure["testIdentifierString"] + ":", failure["failureText"])
' || true
fi
exit "$status"
