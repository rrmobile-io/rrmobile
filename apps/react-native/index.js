/**
 * @format
 */

import 'react-native-gesture-handler';
import { AppRegistry } from 'react-native';
import App from './src/App';
import {
  EmbeddedRoot,
  embeddedRootName,
} from './src/catalog/sections/plc/native';
import { name as appName } from './app.json';

AppRegistry.registerComponent(appName, () => App);
// The second root of catalog row PLC-09, which native code starts inside a native screen.
AppRegistry.registerComponent(embeddedRootName, () => EmbeddedRoot);
