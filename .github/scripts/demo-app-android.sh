#!/usr/bin/env bash
# Builds one of the example apps for the live demo of www.rrmobile.io on an Android phone, as an
# APK.
#
#   .github/scripts/demo-app-android.sh native|flutter|kmp|react-native|expo <apk>
#
# `native` is apps/android. Run it from the root of a checkout: it builds that checkout's app. The
# workflow demo-apps.yml runs it the same way.
#
# The demo runs the app in Appetize, an emulator in the browser. This is the release build, signed
# with the machine's debug key as the apps' own build files say, and native code is built only for
# x86_64, the architecture of Appetize's emulators; ANDROID_ABI=arm64-v8a builds it for an emulator
# on a Mac instead. It sends its recordings to the collector of the live demo; for a check against
# another one, set COLLECTOR_URL.
#
# It needs no secret and must not get one: a build runs the code of every package an app uses.
# demo-app-upload.sh, which has the token, builds nothing.
#
# Needs a JDK 21 or newer and the Android SDK. `flutter` also needs FVM or the pinned Flutter on
# the PATH, and `react-native` and `expo` Node and pnpm.

set -euo pipefail

COLLECTOR=${COLLECTOR_URL:-https://collector.rrmobile.io}
ABI=${ANDROID_ABI:-x86_64}
ROOT=$(pwd)

fail() {
  echo "error: $*" >&2
  exit 1
}

[ $# -eq 2 ] || fail "usage: $0 native|flutter|kmp|react-native|expo <apk>"
APP=$1
APK=$2

case "$APP" in
  native) APP_DIR=apps/android ;;
  flutter | kmp | react-native) APP_DIR=apps/$APP ;;
  expo) APP_DIR=apps/react-native-expo ;;
  *) fail "the app is native, flutter, kmp, react-native or expo, not $APP" ;;
esac
[ -d "$APP_DIR" ] || fail "run this from the root of a checkout: $APP_DIR is not here."
case "$ABI" in
  x86_64) flutter_platform=android-x64 ;;
  arm64-v8a) flutter_platform=android-arm64 ;;
  *) fail "ANDROID_ABI is x86_64 or arm64-v8a, not $ABI" ;;
esac

studio="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
if [ -z "${JAVA_HOME:-}" ] && [ -d "$studio" ]; then export JAVA_HOME=$studio; fi

# These win over a local.properties: this collector, and no Google Maps key, whatever this machine
# has.
properties=("-PCOLLECTOR_URL=$COLLECTOR" -PMAPS_API_KEY=)

# How much memory Gradle and the Kotlin compiler may take, each. Flutter's app sets 8 GB, more than
# a CI runner has for both. React Native's two set 2 GB, and 512 MB for Java's classes: Expo's build
# has run out of either one, and out of the second it hangs.
export GRADLE_OPTS="-Dorg.gradle.jvmargs='-Xmx4G -XX:MaxMetaspaceSize=2G'"

build_native() {
  (cd "$APP_DIR" && ./gradlew --no-daemon --quiet :app:assembleRelease "${properties[@]}")
  BUILT=$APP_DIR/app/build/outputs/apk/release/app-release.apk
}

build_flutter() {
  local flutter=(flutter)
  if command -v fvm >/dev/null 2>&1; then flutter=(fvm flutter); fi
  (
    cd "$APP_DIR"
    "${flutter[@]}" pub get --enforce-lockfile
    "${flutter[@]}" build apk --release \
      --target-platform "$flutter_platform" "--dart-define=COLLECTOR_URL=$COLLECTOR"
  )
  BUILT=$APP_DIR/build/app/outputs/flutter-apk/app-release.apk
}

build_kmp() {
  (cd "$APP_DIR" && ./gradlew --no-daemon --quiet :androidApp:assembleRelease "${properties[@]}")
  BUILT=$APP_DIR/androidApp/build/outputs/apk/release/androidApp-release.apk
}

build_react-native() {
  (cd "$APP_DIR" && pnpm install --frozen-lockfile)
  # React Native's Gradle plugin adds the bundle's pictures to what an earlier build left there: a
  # picture renamed since would be a resource twice.
  rm -rf "$APP_DIR/android/app/build/generated/res/react" "$APP_DIR/android/app/build/generated/assets/react"
  build_react_native_apk
}

build_expo() {
  (cd "$APP_DIR" && pnpm install --frozen-lockfile)
  # Makes the native project from app.json. An empty key keeps the one of .env.local out.
  export GOOGLE_MAPS_API_KEY=
  (cd "$APP_DIR" && pnpm exec expo prebuild --platform android --clean --no-install)
  # The app's bundle reads the address from here.
  export EXPO_PUBLIC_COLLECTOR_URL=$COLLECTOR
  build_react_native_apk
}

build_react_native_apk() {
  # Two workers at a time keep the C++ builds of the native libraries within a CI runner's memory.
  (cd "$APP_DIR/android" && ./gradlew --no-daemon --quiet --max-workers=2 --no-parallel \
    :app:assembleRelease "-PreactNativeArchitectures=$ABI" "${properties[@]}")
  BUILT=$APP_DIR/android/app/build/outputs/apk/release/app-release.apk
}

echo "Building $APP_DIR for Android, sending to $COLLECTOR"
"build_$APP"
[ -f "$BUILT" ] || fail "the build made no APK"
mkdir -p "$(dirname "$APK")"
cp "$BUILT" "$APK"
echo "Built $APK ($(du -h "$APK" | cut -f1 | tr -d ' '))"
