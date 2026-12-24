/* global __dirname */
// The app uses the React Native SDK, and through it the Android and iOS SDKs, from this repo's
// sources (apps/README.md). This plugin of the app's own points the native builds there, as the
// bare app's settings.gradle and Podfile do by hand:
// - Android: settings.gradle includes sdks/android as a build, in place of the published
//   io.rrmobile.android artifacts. Gradle allows one version of the Android Gradle plugin in a
//   build, so the app takes the SDK's, and the Gradle that plugin needs. The SDK is compiled
//   against Android 37.1, and asks the same of the app.
// - iOS: the Podfile sets RRMOBILE_IOS_SDK_PATH to the repo's root, where the SDK's pods find the
//   Swift package.
const fs = require('fs');
const path = require('path');
const {
  withAppBuildGradle,
  withDangerousMod,
  withPodfile,
  withProjectBuildGradle,
  withSettingsGradle,
} = require('expo/config-plugins');

const SDK_ANDROID = path.resolve(__dirname, '../../../sdks/android');

/** The Android SDK's versions of the Android Gradle plugin and of Gradle. */
function sdkVersions() {
  const toml = fs.readFileSync(path.join(SDK_ANDROID, 'gradle/libs.versions.toml'), 'utf8');
  const wrapper = fs.readFileSync(path.join(SDK_ANDROID, 'gradle/wrapper/gradle-wrapper.properties'), 'utf8');
  return {
    agp: /^agp\s*=\s*"([^"]+)"/m.exec(toml)[1],
    distributionUrl: /^distributionUrl=(.*)$/m.exec(wrapper)[1],
  };
}

const MARK = '// rrmobile: the Android SDK from this repo';

function withAndroidSdk(config) {
  return withSettingsGradle(config, settings => {
    if (settings.modResults.contents.includes(MARK)) return settings;
    const sdk = path.relative(
      path.join(settings.modRequest.projectRoot, 'android'),
      path.resolve(settings.modRequest.projectRoot, '../../sdks/android'),
    );
    settings.modResults.contents += `
${MARK}
includeBuild('${sdk}') {
  dependencySubstitution {
    substitute(module('io.rrmobile.android:record')).using(project(':record'))
    substitute(module('io.rrmobile.android:record-compose')).using(project(':record-compose'))
    substitute(module('io.rrmobile.android:upload')).using(project(':upload'))
  }
}
`;
    return settings;
  });
}

function withAndroidToolchain(config) {
  const { agp, distributionUrl } = sdkVersions();
  config = withProjectBuildGradle(config, gradle => {
    gradle.modResults.contents = gradle.modResults.contents.replace(
      /classpath\(['"]com\.android\.tools\.build:gradle(:[^'"]*)?['"]\)/,
      `classpath('com.android.tools.build:gradle:${agp}')`,
    );
    return gradle;
  });
  config = withAppBuildGradle(config, gradle => {
    gradle.modResults.contents = gradle.modResults.contents.replace(
      /^(\s*)compileSdk rootProject\.ext\.compileSdkVersion$/m,
      '$1compileSdk {\n$1    version = release(rootProject.ext.compileSdkVersion) {\n$1        minorApiLevel = 1\n$1    }\n$1}',
    );
    return gradle;
  });
  return withDangerousMod(config, [
    'android',
    async mod => {
      const file = path.join(mod.modRequest.platformProjectRoot, 'gradle/wrapper/gradle-wrapper.properties');
      const text = fs.readFileSync(file, 'utf8');
      fs.writeFileSync(file, text.replace(/^distributionUrl=.*$/m, `distributionUrl=${distributionUrl}`));
      return mod;
    },
  ]);
}

function withIosSdk(config) {
  return withPodfile(config, podfile => {
    const line = "ENV['RRMOBILE_IOS_SDK_PATH'] ||= File.expand_path('../../..', __dir__)";
    if (!podfile.modResults.contents.includes(line)) {
      podfile.modResults.contents = `# rrmobile: the iOS SDK from this repo's root, which holds its Package.swift.\n${line}\n${podfile.modResults.contents}`;
    }
    return podfile;
  });
}

module.exports = function withLocalRRMobileSdk(config) {
  return withIosSdk(withAndroidToolchain(withAndroidSdk(config)));
};
