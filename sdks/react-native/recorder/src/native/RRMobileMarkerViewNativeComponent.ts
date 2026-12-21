// The native view behind the four markers (specs/platforms/react-native.md, "Markers"), as
// React Native's codegen reads it. `marker` is rrweb's class name: rr-block, rr-ignore, rr-mask or
// rr-unmask. The native side sets the native SDK's marker on the view: the tag of Android Views on
// Android, the word in rrClass on iOS.

import type { ViewProps } from 'react-native';
import { codegenNativeComponent } from 'react-native';

export interface NativeProps extends ViewProps {
  marker: string;
}

export default codegenNativeComponent<NativeProps>('RRMobileMarkerView');
