import React, { useState } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { useNavigation } from '@react-navigation/native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { Caption, Element, Readout } from '../../components/Element';
import { useColors, useSettings } from '../../../settings/Settings';
import { radius } from '../../../theme/colors';
import { monospace } from '../../../theme/type';
import { DemoButton } from '../gfx/parts';
import { catalogPage } from './catalogPage';
import { pageOrigin, RRWebView, website } from '../../../sdk/WebViews';

// Rows PLC-03 and PLC-10: web views, one with a page bundled with the app and one with a real
// website, and the screen PLC-10 opens.

type LoadState = 'loading' | 'loaded' | `failed: ${string}`;

/** A WebView that reports how far it got with its page. */
function useLoadState() {
  const [state, setState] = useState<LoadState>('loading');
  return {
    state,
    events: {
      onLoadStart: () => setState('loading'),
      onLoadEnd: () =>
        setState(value => (value.startsWith('failed') ? value : 'loaded')),
      onError: (event: { nativeEvent: { description: string } }) =>
        setState(`failed: ${event.nativeEvent.description}`),
    },
  };
}

export function BundledWebView() {
  const colors = useColors();
  const { isDark } = useSettings();
  const { state, events } = useLoadState();
  return (
    <Element
      id="PLC-03"
      title="WebView"
      note="A page bundled with the app: a heading, a list, two text fields, a part that opens and a frame. To the app the web view is one native view, which draws and scrolls the page. The SDK records the page with rrweb inside it, through RRWebView."
    >
      <Caption>react-native-webview, loaded from a string of HTML</Caption>
      <View
        style={[styles.frame, { borderColor: colors.outlineVariant }]}
        collapsable={false}
      >
        <RRWebView
          testID="PLC-03-webview"
          recordOptions={{ allowedOrigins: [pageOrigin] }}
          originWhitelist={['*']}
          source={{ html: catalogPage(isDark), baseUrl: pageOrigin }}
          nestedScrollEnabled
          style={styles.web}
          {...events}
        />
      </View>
      <Readout testID="PLC-03-state">{`page: ${state}`}</Readout>
    </Element>
  );
}

export function WebsiteRow() {
  const colors = useColors();
  const navigation = useNavigation();
  const { state, events } = useLoadState();
  return (
    <Element
      id="PLC-10"
      title="A real website"
      note="https://www.rrmobile.io, loaded from the network and recorded with rrweb like PLC-03. The page is not the app's: it comes from another server, with whatever that server sends."
    >
      <View
        style={[
          styles.frame,
          styles.site,
          { borderColor: colors.outlineVariant },
        ]}
        collapsable={false}
      >
        <RRWebView
          testID="PLC-10-inline"
          recordOptions={{ allowedOrigins: [website] }}
          source={{ uri: website }}
          nestedScrollEnabled
          style={styles.web}
          {...events}
        />
      </View>
      <Readout testID="PLC-10-state">{`page: ${state}`}</Readout>
      <DemoButton
        title="Open it on a screen of its own"
        testID="PLC-10-open"
        onPress={() =>
          navigation.navigate('CatalogDemo', { id: 'PLC-10-site' })
        }
      />
    </Element>
  );
}

/** The screen of PLC-10: the website over the whole screen under the bar. */
export function WebsiteScreen() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const { state, events } = useLoadState();
  return (
    <View
      testID="PLC-10-site"
      style={[styles.screen, { backgroundColor: colors.background }]}
    >
      <RRWebView
        testID="PLC-10-site-web"
        recordOptions={{ allowedOrigins: [website] }}
        source={{ uri: website }}
        style={styles.web}
        {...events}
      />
      {state !== 'loaded' ? (
        <Text
          style={[
            monospace,
            styles.badge,
            {
              bottom: 16 + insets.bottom,
              color: colors.onSurface,
              backgroundColor: colors.surfaceContainerHigh,
            },
          ]}
        >
          {`page: ${state}`}
        </Text>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  frame: {
    alignSelf: 'stretch',
    height: 340,
    borderWidth: 1,
    borderRadius: radius.small,
    overflow: 'hidden',
  },
  site: {
    height: 280,
  },
  web: {
    flex: 1,
    backgroundColor: 'transparent',
  },
  screen: {
    flex: 1,
  },
  badge: {
    position: 'absolute',
    alignSelf: 'center',
    fontSize: 13,
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: radius.extraLarge,
    overflow: 'hidden',
  },
});
