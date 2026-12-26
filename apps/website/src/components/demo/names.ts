import type {
  AppFlavor,
  PhoneApp,
  PhoneOs,
  Platform,
} from "../../site.config.ts";

export const OS_NAME: Record<PhoneOs, string> = {
  android: "Android",
  ios: "iOS",
  web: "the web",
};

/** The same, as a tab of the switch. */
export const OS_TAB: Record<PhoneOs, string> = {
  android: "Android",
  ios: "iOS",
  web: "Web",
};

export const FLAVOR_NAME: Record<AppFlavor, string> = {
  bare: "React Native",
  expo: "Expo",
};

/** What the panels call an app's maker: its flavor when the platform has more than one, otherwise the platform. */
export function makerName(
  platform: Platform,
  app: PhoneApp,
  flavors: number,
): string {
  return flavors > 1 && app.flavor ? FLAVOR_NAME[app.flavor] : platform.name;
}
