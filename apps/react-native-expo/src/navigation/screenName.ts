import type { NavigationState } from 'expo-router';
import type { PartialState } from 'expo-router/react-navigation';
import { shopScreenName } from '../shop/screenName';

type State = NavigationState | PartialState<NavigationState> | undefined;

// The name of the screen in front, which the recording carries in each meta event. The names
// are the same as apps/react-native's and the iOS app's: home, catalog, catalog/TXT,
// catalog/TXT/<ID> for a row's own screen followed by the route a navigator inside it shows,
// shop/<screen> and settings. expo-router names the root stack's routes after its files: a
// row's screen is demo/[id], or demo/<ID> for a demo with a navigator inside, whose folder of
// routes holds that navigator's screens.

/** The root stack's route of a row's screen: demo/[id] or demo/<ID>. */
const demoRoute = /^demo\/(.+)$/;

export function screenName(state: State): string {
  if (!state || state.index === undefined || state.routes.length === 0) {
    return 'home';
  }
  const route = state.routes[state.index];
  // Expo Router puts the root layout's stack inside a route of its own, __root.
  if (route.name === '__root') {
    return screenName(route.state);
  }
  const params = route.params as Record<string, string> | undefined;
  const demo = demoRoute.exec(route.name);
  if (demo) {
    const id = demo[1] === '[id]' ? params?.id ?? '' : demo[1];
    const inner = innerScreenName(route.state);
    return `catalog/${id.slice(0, 3)}/${id}${inner ? `/${inner}` : ''}`;
  }
  switch (route.name) {
    case 'index':
      return 'home';
    case 'catalog/index':
      return 'catalog';
    case 'catalog/[code]':
      return `catalog/${params?.code ?? ''}`;
    case 'shop':
      return `shop/${shopScreenName(route.state)}`;
    case 'settings':
      return 'settings';
    default:
      return route.name.toLowerCase();
  }
}

/**
 * The routes whose first screen apps/react-native gives the level 0 (initialParams). Expo
 * Router's layouts have no initialParams, so here that screen has no level, and is named as if
 * it had 0: "page/0", as in apps/react-native.
 */
const startAtLevelZero = new Set(['NavPage', 'NavJsPage']);

/**
 * The name of the route a demo's own navigator shows (its tabs, drawer or stack), as the iOS app
 * adds it: "shop" for the tab NavShop, "page/2" for NavPage at level 2. Empty for a demo without
 * a navigator inside.
 */
function innerScreenName(state: State): string {
  if (!state || state.routes.length === 0) {
    return '';
  }
  const route = state.routes[state.index ?? state.routes.length - 1];
  const deeper = innerScreenName(route.state);
  const name = route.name
    .replace(/^Nav/, '')
    .replace(/([a-z])([A-Z])/g, '$1-$2')
    .toLowerCase();
  const level =
    (route.params as { level?: number | string } | undefined)?.level ??
    (startAtLevelZero.has(route.name) ? 0 : undefined);
  const own = level === undefined ? name : `${name}/${level}`;
  return deeper ? `${own}/${deeper}` : own;
}
