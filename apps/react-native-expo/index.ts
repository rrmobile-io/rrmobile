import 'expo-router/entry';
import { AppRegistry } from 'react-native';
import {
  EmbeddedRoot,
  embeddedRootName,
} from './src/catalog/sections/plc/native';

// The app's entry. expo-router registers the app's root from the routes in src/app; this file
// also registers the second root of catalog row PLC-09, which native code starts inside a native
// screen.
AppRegistry.registerComponent(embeddedRootName, () => EmbeddedRoot);
