// Catalog row PLC-01: a view of the app's own native code that draws five circles itself, in
// onDraw on Android and in draw(_:) on iOS. A tap moves the colors one place along and sends
// onShift.
import {
  codegenNativeComponent,
  type CodegenTypes,
  type ColorValue,
  type HostComponent,
  type ViewProps,
} from 'react-native';

export type ShiftEvent = Readonly<{ shift: CodegenTypes.Int32 }>;

export interface NativeProps extends ViewProps {
  colors: ReadonlyArray<ColorValue>;
  onShift?: CodegenTypes.DirectEventHandler<ShiftEvent>;
}

export default codegenNativeComponent<NativeProps>(
  'DemoNativeCircles',
) as HostComponent<NativeProps>;
