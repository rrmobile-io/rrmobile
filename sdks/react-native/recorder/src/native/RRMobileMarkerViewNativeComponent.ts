// The native view behind the markers (specs/platforms/react-native.md, "Markers" and "Image URLs"),
// as React Native's codegen reads it. `marker` is rrweb's class name: rr-block, rr-ignore, rr-mask or
// rr-unmask. The native side sets the native SDK's marker on the view: the tag of Android Views on
// Android, the word in rrClass on iOS. `imageUrl` is the address of `<RRImageUrl>`, which the native
// side gives to the image views inside the view with the native SDK's image URL marker.

import type { ViewProps } from 'react-native';
import { codegenNativeComponent } from 'react-native';

export interface NativeProps extends ViewProps {
  marker: string;
  imageUrl?: string;
}

export default codegenNativeComponent<NativeProps>('RRMobileMarkerView');
