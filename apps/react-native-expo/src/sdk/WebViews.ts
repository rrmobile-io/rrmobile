// Web pages recorded with rrweb inside the page, through the React Native SDK's RRWebView. It is
// react-native-webview's WebView with the origins whose pages are recorded.
export { RRWebView } from '@rrmobile/react-native-record/webview';

/**
 * The origin the bundled page of PLC-03 is given as its base URL, so that the recorder can list
 * it. The name is made up, and nothing is loaded from it.
 */
export const pageOrigin = 'https://catalog.rrmobile.example';

/** The real website of PLC-10, loaded from the network. */
export const website = 'https://www.rrmobile.io';
