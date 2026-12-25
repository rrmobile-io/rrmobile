// The Expo config plugin of @rrmobile/react-native-record (specs/platforms/react-native.md,
// "Expo"). It raises the iOS deployment target to 17, the iOS SDK's minimum, in the Podfile's
// properties. With the option `compose: true`, for an app with screens drawn with Jetpack
// Compose, it sets rrmobile.compose=true in the Gradle properties of the Android project, which
// makes the package add the Android SDK's reader of Compose. It changes nothing else. It is
// loaded only by Expo's tools, which provide expo/config-plugins; the package itself does not
// depend on Expo.

// expo/config-plugins is looked up from the app's root, which also finds it when the package is
// linked from outside the app's node_modules.
function configPlugins(config) {
  const root =
    (config._internal && config._internal.projectRoot) || process.cwd();
  try {
    return require(require.resolve("expo/config-plugins", { paths: [root] }));
  } catch {
    return require("expo/config-plugins");
  }
}

const MINIMUM_IOS = "17.0";

function newer(version, minimum) {
  const a = String(version).split(".").map(Number);
  const b = minimum.split(".").map(Number);
  for (let i = 0; i < Math.max(a.length, b.length); i++) {
    const x = a[i] || 0;
    const y = b[i] || 0;
    if (x !== y) return x > y;
  }
  return true;
}

const COMPOSE_PROPERTY = "rrmobile.compose";

module.exports = function withRRMobile(config, options) {
  const { withGradleProperties, withPodfileProperties } = configPlugins(config);
  config = withPodfileProperties(config, (podfile) => {
    const current = podfile.modResults["ios.deploymentTarget"];
    if (!current || !newer(current, MINIMUM_IOS)) {
      podfile.modResults["ios.deploymentTarget"] = MINIMUM_IOS;
    }
    return podfile;
  });
  if (!options || options.compose !== true) return config;
  return withGradleProperties(config, (gradle) => {
    const found = gradle.modResults.find(
      (item) => item.type === "property" && item.key === COMPOSE_PROPERTY,
    );
    if (found) found.value = "true";
    else
      gradle.modResults.push({
        type: "property",
        key: COMPOSE_PROPERTY,
        value: "true",
      });
    return gradle;
  });
};
