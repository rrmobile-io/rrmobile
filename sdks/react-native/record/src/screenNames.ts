// Screen names from JavaScript (specs/platforms/react-native.md, "Screen names"). Neither helper
// imports React Navigation or Expo Router: recordScreenNames uses only what a navigation
// container's ref offers.

import { useEffect } from "react";
import { setScreenName } from "./recorder";

/** A route, as a navigation container's getCurrentRoute() returns it. */
export type ScreenRoute = {
  key?: string;
  name: string;
  params?: object;
  path?: string;
};

/** What recordScreenNames needs of a navigation container's ref. */
export type NavigationContainerLike = {
  getCurrentRoute(): ScreenRoute | undefined;
  addListener(
    event: "state" | "ready",
    callback: () => void,
  ): (() => void) | void;
  isReady?(): boolean;
};

export type ScreenNameOptions = {
  /** The name for a route. The default is the route's name; undefined keeps the current name. */
  name?: (route: ScreenRoute) => string | undefined;
};

/**
 * Names each screen of a React Navigation container, or of Expo Router's
 * (useNavigationContainerRef()), by its focused route, each time the container's state changes.
 * Returns the function that stops it.
 */
export function recordScreenNames(
  navigation: NavigationContainerLike,
  options: ScreenNameOptions = {},
): () => void {
  const nameOf = options.name ?? ((route: ScreenRoute) => route.name);
  let last: string | undefined;
  const update = () => {
    if (navigation.isReady && !navigation.isReady()) return;
    let route: ScreenRoute | undefined;
    try {
      route = navigation.getCurrentRoute();
    } catch {
      return;
    }
    if (!route) return;
    const name = nameOf(route);
    if (typeof name === "string" && name !== last) {
      last = name;
      setScreenName(name);
    }
  };
  const stops = [
    navigation.addListener("state", update),
    navigation.addListener("ready", update),
  ];
  update();
  return () => stops.forEach((stop) => typeof stop === "function" && stop());
}

/** Sets the screen's name when the component mounts and each time `name` changes. */
export function useScreenName(name: string | null | undefined): void {
  useEffect(() => {
    if (typeof name === "string" && name.length > 0) setScreenName(name);
  }, [name]);
}
