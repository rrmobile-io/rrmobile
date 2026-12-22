// react-native-pager-view draws its pages with Jetpack Compose, 1.7.8 unless the app says
// otherwise. The Android recorder reads Compose from 1.10, so this plugin of the app's own gives
// the root build.gradle the Compose release the recorder is built against, which pager-view reads
// as `composeVersion`. The bare app sets the same in its android/build.gradle.
const { withProjectBuildGradle } = require('expo/config-plugins');

const COMPOSE = '1.13.1';
const MARK = '// rrmobile: the Compose release of react-native-pager-view';

module.exports = function withComposeVersion(config) {
  return withProjectBuildGradle(config, gradle => {
    if (gradle.modResults.contents.includes(MARK)) return gradle;
    gradle.modResults.contents += `\n${MARK}\nrootProject.ext.composeVersion = "${COMPOSE}"\n`;
    return gradle;
  });
};
