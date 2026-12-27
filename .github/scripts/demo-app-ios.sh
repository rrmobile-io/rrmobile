#!/usr/bin/env bash
# Builds one of the example apps for the live demo of www.rrmobile.io on an iPhone, as a zip.
#
#   .github/scripts/demo-app-ios.sh native|flutter|kmp|react-native|expo <zip>
#
# `native` is apps/ios. Run it from the root of a checkout: it builds that checkout's app. The
# workflow demo-apps.yml runs it the same way.
#
# The demo runs the app in Appetize, a simulator in the browser, so this is a build for the
# simulator, zipped as Appetize asks. It is a Release build, but for Flutter, which builds only a
# debug app for a simulator. It sends its recordings to the collector of the live demo; for a check
# against one on this Mac, set COLLECTOR_URL, such as http://localhost:4100.
#
# It needs no secret and must not get one: a build runs the code of every package an app uses.
# demo-app-upload.sh, which has the token, builds nothing.
#
# Needs Xcode 26, and 26.6 or newer for the React Native apps. The app `native` also needs Xcode's
# Metal Toolchain, which is downloaded on CI, `flutter` needs FVM or the pinned Flutter on the
# PATH, and `kmp` a JDK.

set -euo pipefail

COLLECTOR=${COLLECTOR_URL:-https://collector.rrmobile.io}
ROOT=$(pwd)

fail() {
  echo "error: $*" >&2
  exit 1
}

[ $# -eq 2 ] || fail "usage: $0 native|flutter|kmp|react-native|expo <zip>"
APP=$1
ZIP=$2

case "$APP" in
  native) APP_DIR=apps/ios ;;
  flutter | kmp | react-native) APP_DIR=apps/$APP ;;
  expo) APP_DIR=apps/react-native-expo ;;
  *) fail "the app is native, flutter, kmp, react-native or expo, not $APP" ;;
esac
[ -d "$APP_DIR" ] || fail "run this from the root of a checkout: $APP_DIR is not here."

# React Native's apps need a newer Xcode 26 than the others.
case "$APP" in react-native | expo) needed=26.6 ;; *) needed=26.0 ;; esac
version=$(xcodebuild -version | sed -n 's/^Xcode //p')
printf '%s\n%s\n' "$needed" "$version" | sort -C -V ||
  fail "the app needs Xcode $needed or newer, and this is Xcode $version. Choose another with DEVELOPER_DIR."

export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
OUT_DIR=$ROOT/$APP_DIR/build/demo/ios
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

# Builds the app with Xcode. Its arguments are the ones that differ between the apps.
xcode_build() {
  xcodebuild \
    -configuration Release \
    -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$OUT_DIR/DerivedData" \
    -quiet \
    COLLECTOR_URL="$COLLECTOR" \
    "$@" \
    build
  BUILT=$(ls -d "$OUT_DIR"/DerivedData/Build/Products/Release-iphonesimulator/*.app | head -1)
}

build_native() {
  if ! xcodebuild -showComponent MetalToolchain 2>/dev/null | grep -q "Status: installed"; then
    [ -n "${CI:-}" ] || fail "Xcode's Metal Toolchain is missing. Install it with: xcodebuild -downloadComponent MetalToolchain"
    xcodebuild -downloadComponent MetalToolchain
  fi
  # No Google Maps key, whatever this Mac's Secrets.xcconfig holds.
  xcode_build -project "$APP_DIR/RRMobileDemo.xcodeproj" -scheme RRMobileDemo GOOGLE_MAPS_API_KEY=
}

build_flutter() {
  local flutter=(flutter)
  if command -v fvm >/dev/null 2>&1; then flutter=(fvm flutter); fi
  (
    cd "$APP_DIR"
    "${flutter[@]}" pub get --enforce-lockfile
    "${flutter[@]}" build ios --simulator --debug "--dart-define=COLLECTOR_URL=$COLLECTOR"
  )
  BUILT=$APP_DIR/build/ios/iphonesimulator/Runner.app
}

build_kmp() {
  # Xcode's first build phase runs Gradle, with the JDK of Android Studio when none is named.
  local studio="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
  if [ -z "${JAVA_HOME:-}" ] && [ -d "$studio" ]; then export JAVA_HOME=$studio; fi
  xcode_build -project "$APP_DIR/iosApp/iosApp.xcodeproj" -scheme iosApp ARCHS=arm64 ONLY_ACTIVE_ARCH=NO
}

build_react-native() {
  (cd "$APP_DIR" && pnpm install --frozen-lockfile)
  (cd "$APP_DIR/ios" && pod install)
  build_workspace
}

build_expo() {
  (cd "$APP_DIR" && pnpm install --frozen-lockfile)
  # Makes the native project from app.json and installs its pods.
  (cd "$APP_DIR" && GOOGLE_MAPS_API_KEY='' pnpm exec expo prebuild --platform ios --clean)
  # The app's bundle reads the address from here: its build phase passes it on to Metro.
  export EXPO_PUBLIC_COLLECTOR_URL=$COLLECTOR
  build_workspace
}

build_workspace() {
  local workspace
  workspace=$(ls -d "$APP_DIR"/ios/*.xcworkspace | head -1)
  xcode_build -workspace "$workspace" -scheme "$(basename "$workspace" .xcworkspace)" \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=NO
}

echo "Building $APP_DIR for the simulator with Xcode $version, sending to $COLLECTOR"
"build_$APP"
[ -d "$BUILT" ] || fail "the build made no app"
mkdir -p "$(dirname "$ZIP")"
rm -f "$ZIP"
ditto -c -k --sequesterRsrc --keepParent "$BUILT" "$ZIP"
echo "Built $ZIP ($(du -h "$ZIP" | cut -f1 | tr -d ' '))"
