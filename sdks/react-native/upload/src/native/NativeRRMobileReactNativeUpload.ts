// The uploader's Turbo Module, as React Native's codegen reads it. The native side is
// android/.../RRMobileReactNativeUploadModule.kt and ios/RRMobileRNUploadModule.mm.
//
// Every call but getRecordingId returns at once and runs on the main thread, in order.
// getRecordingId is synchronous (specs/platforms/react-native.md, "Uploader", rule 5).

import type { CodegenTypes, TurboModule } from "react-native";
import { TurboModuleRegistry } from "react-native";

export type NativeUploadedEvent = {
  recording: CodegenTypes.Int32;
  json: string;
  isCheckout: boolean;
  /** The event's sequence ID, or -1 for none, as for a recording-meta event. */
  sequenceId: CodegenTypes.Double;
};

export type NativeUploaderError = {
  recording: CodegenTypes.Int32;
  message: string;
};

export interface Spec extends TurboModule {
  /** `options` is the JSON of options.ts: the uploader's options with the record options in `record`. */
  start(
    recording: CodegenTypes.Int32,
    options: string,
    sendsEvents: boolean,
  ): void;
  stop(resetRecordingId: boolean): void;
  getRecordingId(): string;
  /** `payload` is JSON. */
  addCustomEvent(tag: string, payload: string): void;
  addAnnotation(kind: string, text: string | null): void;
  /** `payload` is the JSON of an object of strings, numbers and booleans. */
  addMeta(payload: string): void;
  addPageviewMeta(payload: string): void;

  readonly onEvent: CodegenTypes.EventEmitter<NativeUploadedEvent>;
  readonly onError: CodegenTypes.EventEmitter<NativeUploaderError>;
}

export default TurboModuleRegistry.get<Spec>("RRMobileReactNativeUpload");
