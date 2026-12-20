import { router } from 'expo-router';

// Where the app's screens are, as expo-router paths, so a screen opens another without naming
// the route files. The same paths as apps/react-native's links, under the scheme
// rrmobiledemoexpo:// (adb shell am start -a android.intent.action.VIEW -d
// rrmobiledemoexpo://catalog/TXT, or xcrun simctl openurl booted rrmobiledemoexpo://catalog/TXT).

export const routes = {
  catalog() {
    router.push('/catalog');
  },
  section(code: string) {
    router.push({ pathname: '/catalog/[code]', params: { code } });
  },
  /**
   * A screen that one catalog row opens, by the ID of the part that opens it. By path, so a demo
   * with a folder of routes of its own, src/app/demo/<ID>, opens that folder; the others open
   * demo/[id].
   */
  demo(id: string) {
    router.push(`/demo/${id}`);
  },
  shop() {
    router.push('/shop/login');
  },
  settings() {
    router.push('/settings');
  },
  /** Back to the app's first screen, closing everything above it. */
  home() {
    router.dismissTo('/');
  },
};
