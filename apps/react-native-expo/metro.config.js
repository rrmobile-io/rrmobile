const path = require('path');
const { getDefaultConfig } = require('expo/metro-config');

// The app uses the React Native SDK from sdks/react-native by local path (apps/README.md). Metro
// watches it, and resolves its imports, such as react and react-native, from this app's
// node_modules: the packages' own node_modules hold the versions they are typechecked against,
// which must not be bundled.
const config = getDefaultConfig(__dirname);
const sdk = path.resolve(__dirname, '../../sdks/react-native');
const escaped = sdk.replace(/[/\\^$*+?.()|[\]{}]/g, '\\$&');

config.watchFolders = [...(config.watchFolders ?? []), sdk];
config.resolver.nodeModulesPaths = [path.resolve(__dirname, 'node_modules')];
config.resolver.blockList = [
  ...[].concat(config.resolver.blockList ?? []),
  new RegExp(`^${escaped}/[^/]+/node_modules/.*`),
];

module.exports = config;
