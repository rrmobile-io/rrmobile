// Catalog row PLC-01: a text view of the app's own native code, a TextView on Android and a
// UILabel on iOS, described here for codegen. Fabric does not measure its text: the row gives
// it a height in its style.
import {
  codegenNativeComponent,
  type CodegenTypes,
  type ColorValue,
  type HostComponent,
  type ViewProps,
} from 'react-native';

export interface NativeProps extends ViewProps {
  text: string;
  textColor?: ColorValue;
  fontSize?: CodegenTypes.Float;
}

export default codegenNativeComponent<NativeProps>(
  'DemoNativeLabel',
) as HostComponent<NativeProps>;
