// The Expo config plugin of @rrmobile/react-native-recorder (specs/platforms/react-native.md,
// "Expo"). It raises the iOS deployment target to 17, the iOS SDK's minimum, in the Podfile's
// properties, and changes nothing else. It is loaded only by Expo's tools, which provide
// expo/config-plugins; the package itself does not depend on Expo.

// expo/config-plugins is looked up from the app's root, which also finds it when the package is
// linked from outside the app's node_modules.
function configPlugins(config) {
  const root = (config._internal && config._internal.projectRoot) || process.cwd();
  try {
    return require(require.resolve('expo/config-plugins', { paths: [root] }));
  } catch {
    return require('expo/config-plugins');
  }
}

const MINIMUM_IOS = '17.0';

function newer(version, minimum) {
  const a = String(version).split('.').map(Number);
  const b = minimum.split('.').map(Number);
  for (let i = 0; i < Math.max(a.length, b.length); i++) {
    const x = a[i] || 0;
    const y = b[i] || 0;
    if (x !== y) return x > y;
  }
  return true;
}

module.exports = function withRRMobile(config) {
  const { withPodfileProperties } = configPlugins(config);
  return withPodfileProperties(config, podfile => {
    const current = podfile.modResults['ios.deploymentTarget'];
    if (!current || !newer(current, MINIMUM_IOS)) {
      podfile.modResults['ios.deploymentTarget'] = MINIMUM_IOS;
    }
    return podfile;
  });
};
