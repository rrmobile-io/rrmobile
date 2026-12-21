const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

// The app uses the React Native SDK from sdks/react-native by local path (apps/README.md). Metro
// watches it, and resolves its imports, such as react and react-native, from this app's
// node_modules: the packages' own node_modules hold the versions they are typechecked against,
// which must not be bundled.
const sdk = path.resolve(__dirname, '../../sdks/react-native');
const escaped = sdk.replace(/[/\\^$*+?.()|[\]{}]/g, '\\$&');

/**
 * Metro configuration
 * https://reactnative.dev/docs/metro
 *
 * @type {import('@react-native/metro-config').MetroConfig}
 */
const config = {
  watchFolders: [sdk],
  resolver: {
    nodeModulesPaths: [path.resolve(__dirname, 'node_modules')],
    blockList: [new RegExp(`^${escaped}/[^/]+/node_modules/.*`)],
  },
};

module.exports = mergeConfig(getDefaultConfig(__dirname), config);
