// react-native-pager-view draws its pages with Jetpack Compose, 1.7.8 unless the app says
// otherwise. The Android recorder reads Compose from 1.10, so this plugin of the app's own gives
// the root build.gradle the Compose release the recorder is built against, which pager-view reads
// as `composeVersion`. The bare app sets the same in its android/build.gradle.
//
// Compose 1.13.1 asks every library that uses it to be compiled against Android 37.1, and
// pager-view reads only `compileSdkVersion`, which means 37.0. So the plugin also has every
// library of the app compiled against 37.1, as the app itself is.
const { withProjectBuildGradle } = require('expo/config-plugins');

const COMPOSE = '1.13.1';
const MARK = '// rrmobile: the Compose release of react-native-pager-view';
const LIBRARIES = `subprojects { library ->
    library.plugins.withId("com.android.library") {
        library.extensions.getByName("androidComponents").finalizeDsl { android ->
            android.compileSdk { sdk ->
                sdk.version = sdk.release(rootProject.ext.compileSdkVersion) { release ->
                    release.minorApiLevel = 1
                }
            }
        }
    }
}`;

module.exports = function withComposeVersion(config) {
  return withProjectBuildGradle(config, gradle => {
    if (gradle.modResults.contents.includes(MARK)) return gradle;
    gradle.modResults.contents += `\n${MARK}\nrootProject.ext.composeVersion = "${COMPOSE}"\n${LIBRARIES}\n`;
    return gradle;
  });
};
