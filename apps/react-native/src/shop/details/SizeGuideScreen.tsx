import React from 'react';
import { StyleSheet, View } from 'react-native';
import { WebView } from 'react-native-webview';
import { useColors, useSettings } from '../../settings/Settings';
import { sizeGuideHtml } from '../assets/sizeGuideHtml';

/**
 * The size guide: a page that ships with the app, in a WebView (catalog row PLC-03), on a
 * screen that opens as a sheet over the details. JavaScript is off; the page has none.
 */
export function SizeGuideScreen() {
  const colors = useColors();
  const { isDark } = useSettings();
  return (
    <View
      testID="SHP-07-size-guide"
      style={[styles.page, { backgroundColor: colors.background }]}
    >
      <WebView
        // A new page when the theme changes, as the iOS app loads it again.
        key={isDark ? 'dark' : 'light'}
        testID="SHP-07-size-guide-web"
        source={{
          html: sizeGuideHtml.replace('{{theme}}', isDark ? 'dark' : 'light'),
        }}
        javaScriptEnabled={false}
        style={[styles.web, { backgroundColor: colors.background }]}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  page: {
    flex: 1,
  },
  web: {
    flex: 1,
  },
});
