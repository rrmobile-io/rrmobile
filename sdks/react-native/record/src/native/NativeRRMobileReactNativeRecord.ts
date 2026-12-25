// The recorder's Turbo Module, as React Native's codegen reads it. The native side is
// android/.../RRMobileReactNativeRecordModule.kt and ios/RRMobileRNRecordModule.mm.
//
// Every call returns at once and is run on the main thread, in the order it was made
// (specs/platforms/react-native.md, "Recording", rule 2). Options and payloads cross as JSON.
// `recording` is a number JavaScript gives each recording, so that an event or an error of a
// recording that was stopped is dropped (rule 4).

import type { CodegenTypes, TurboModule } from "react-native";
import { TurboModuleRegistry } from "react-native";

export type NativeEvent = {
  recording: CodegenTypes.Int32;
  /** The event, as the native SDK writes it as JSON. */
  json: string;
  isCheckout: boolean;
};

export type NativeError = {
  recording: CodegenTypes.Int32;
  message: string;
};

export interface Spec extends TurboModule {
  /** Starts a recording. `options` is the JSON of options.ts. Events are sent only if `sendsEvents`. */
  record(
    recording: CodegenTypes.Int32,
    options: string,
    sendsEvents: boolean,
  ): void;
  /** Stops the recording `recording`. Does nothing if another one is active. */
  stop(recording: CodegenTypes.Int32): void;
  setScreenName(name: string): void;
  /** `payload` is JSON. */
  addCustomEvent(tag: string, payload: string): void;
  /** `kind` is 'caption' or 'timelineMarker'. */
  addAnnotation(kind: string, text: string | null): void;
  takeFullSnapshot(isCheckout: boolean): void;
  /** A plugin event of plugin number `plugin` of the recording `recording`. `payload` is JSON. */
  addPluginEvent(
    recording: CodegenTypes.Int32,
    plugin: CodegenTypes.Int32,
    payload: string,
  ): void;
  /**
   * Records the pages of the web view inside the view `viewTag`, with `options` the JSON of
   * webview.tsx's record options. Resolves once the native SDK has the web view, with a number for
   * stopWebView, or with 0 when no web view was found in time or it cannot be recorded.
   */
  recordWebView(
    viewTag: CodegenTypes.Int32,
    options: string,
  ): Promise<CodegenTypes.Int32>;
  /** Stops recording the web view of `handle`, a number recordWebView resolved with. */
  stopWebView(handle: CodegenTypes.Int32): void;

  readonly onEvent: CodegenTypes.EventEmitter<NativeEvent>;
  readonly onError: CodegenTypes.EventEmitter<NativeError>;
}

export default TurboModuleRegistry.get<Spec>("RRMobileReactNativeRecord");
