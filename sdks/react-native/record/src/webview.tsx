// @rrmobile/react-native-record/webview: RRWebView, react-native-webview's WebView whose pages are
// recorded (specs/platforms/react-native.md, "Web views"). A path of its own, so that an app that
// does not import it needs no react-native-webview.

import React, { forwardRef, useEffect, useRef, useState } from "react";
import { findNodeHandle, StyleSheet, View } from "react-native";
import { WebView, type WebViewProps } from "react-native-webview";
import { nativeRecorder } from "./native/module";
import {
  webViewOptionsJSON,
  type WebViewRecordOptions,
} from "./webViewOptions";

export type { WebViewRecordOptions } from "./webViewOptions";

// The class react-native-webview declares has props of `WebViewProps & undefined` by default, which
// TypeScript reads as none. This is the same component, with the props it takes.
const PlainWebView = WebView as unknown as React.ComponentType<
  WebViewProps & React.RefAttributes<WebView>
>;

export type RRWebViewProps = WebViewProps & {
  /** The options of `recordWebView`: the origins whose pages are recorded, and the script. */
  recordOptions: WebViewRecordOptions;
};

/**
 * The WebView of react-native-webview, whose pages are recorded when they are of an origin in
 * `recordOptions.allowedOrigins`. It takes every prop of WebView, and its ref is the WebView's.
 */
export const RRWebView = forwardRef<WebView, RRWebViewProps>(function RRWebView(
  { recordOptions, source, containerStyle, ...props },
  ref,
) {
  const host = useRef<React.ComponentRef<typeof View>>(null);
  const options = webViewOptionsJSON(recordOptions);
  // Rule 3: the source waits until the native SDK has the web view, so that the first page is
  // recorded. It is passed on all the same when the web view cannot be recorded (rule 5).
  const [ready, setReady] = useState(false);

  useEffect(() => {
    const recorder = nativeRecorder();
    const tag = host.current ? findNodeHandle(host.current) : null;
    if (!recorder || tag == null) {
      setReady(true);
      return;
    }
    let mounted = true;
    let handle = 0;
    recorder.recordWebView(tag, options).then(
      (number) => {
        if (mounted) {
          handle = number;
          setReady(true);
        } else if (number) {
          recorder.stopWebView(number);
        }
      },
      () => {
        if (mounted) setReady(true);
      },
    );
    // Rule 6: new options record the web view again, and unmounting stops it.
    return () => {
      mounted = false;
      if (handle) recorder.stopWebView(handle);
    };
  }, [options]);

  // Rule 4: the view the native SDK looks in takes WebView's container style, and the WebView fills it.
  return (
    <View
      ref={host}
      collapsable={false}
      style={[styles.container, containerStyle]}
    >
      <PlainWebView
        ref={ref}
        {...props}
        containerStyle={styles.fill}
        source={ready ? source : undefined}
      />
    </View>
  );
});

const styles = StyleSheet.create({
  // WebView's own container style, which the app's containerStyle is laid over.
  container: { flex: 1, overflow: "hidden" },
  fill: { flex: 1 },
});
