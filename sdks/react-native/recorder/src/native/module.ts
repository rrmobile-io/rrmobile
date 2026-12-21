import NativeRecorder, { type Spec } from './NativeRRMobileReactNativeRecorder';

let warned = false;

/**
 * The native module, or null without it, as in Expo Go. The first call without it writes one
 * warning (specs/platforms/react-native.md, rule 5).
 */
export function nativeRecorder(): Spec | null {
  if (NativeRecorder) return NativeRecorder;
  if (!warned) {
    warned = true;
    console.warn(
      'rrmobile: the native module of @rrmobile/react-native-recorder is not in this app, so nothing is recorded. ' +
        'Build the app again after adding the package; in Expo, use a development build, not Expo Go.',
    );
  }
  return null;
}

/** Whether the native module is in this app. Writes no warning. */
export function hasNativeRecorder(): boolean {
  return NativeRecorder != null;
}
