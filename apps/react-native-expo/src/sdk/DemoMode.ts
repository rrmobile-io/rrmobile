import { Alert } from 'react-native';
import { Recording } from './Recording';

// The live demo of www.rrmobile.io. The website runs this app in an online emulator or simulator
// and passes it a one-time token, `rrmobileDemo`: on Android a string extra of the launch intent,
// on iOS a user default, which the app's own Expo module reads (modules/demo-native). A token is 32 lowercase
// hex characters. With it, the app opens the shop, puts the token in its recording's metadata as
// `demo`, so the website can find the visitor's own replay by it, and stops recording after
// `DEMO_SECONDS`. Any other value is ignored, and without a token the app is unchanged, as the
// Android and iOS apps do.
//
// Demo mode is app code: the SDK and the uploader gain nothing for it.

/** How long a demo records. The website's config holds the same length: change both together. */
export const DEMO_SECONDS = 30;

const TOKEN = /^[0-9a-f]{32}$/;

let token: string | null = null;

export const DemoMode = {
  /**
   * Starts demo mode when `value` is a token: joins the recording to it and stops recording after
   * `DEMO_SECONDS`. Once per launch. Returns true in demo mode.
   */
  begin(value: unknown): boolean {
    if (token !== null) return true;
    if (typeof value !== 'string' || !TOKEN.test(value)) return false;
    token = value;
    Recording.joinDemo(value);
    setTimeout(end, DEMO_SECONDS * 1000);
    return true;
  },

  /** True once `begin` was given a token. */
  get active(): boolean {
    return token !== null;
  },
};

function end() {
  Recording.stop();
  Alert.alert("Time's up", 'Your replay is on www.rrmobile.io.');
}
