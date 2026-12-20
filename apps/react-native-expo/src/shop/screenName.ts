import type { NavigationState } from 'expo-router';
import type { PartialState } from 'expo-router/react-navigation';

// The names of the shop's screens, the same as the iOS app's and apps/react-native's, so a
// recording of any of them names the same screens. expo-router names each route after its
// file. A navigator that has not shown a screen yet is named by its first screen, and a sheet
// by the screen it opens over.
const names: Record<string, string> = {
  '(auth)': 'login',
  login: 'login',
  'sign-up': 'sign-up',
  'birth-date': 'sign-up',
  'forgot-password': 'forgot-password',
  '(tabs)': 'home',
  '(home)': 'home',
  home: 'home',
  'listing/index': 'listing',
  'listing/[categoryId]': 'listing',
  '(search)': 'search',
  search: 'search',
  'photo-search': 'photo-search',
  'details/[number]': 'details',
  'size-guide': 'details',
  '(bag)': 'bag',
  bag: 'bag',
  checkout: 'checkout',
  '(profile)': 'profile',
  profile: 'profile',
  stores: 'store-locator',
};

/**
 * The screen name of the shop's current screen, without the "shop/" in front, such as "login"
 * or "details". The root names put "shop/" before it. The shop's routes decide the names, so
 * this file belongs to the shop: it follows the deepest route the shop shows.
 */
export function shopScreenName(
  state: NavigationState | PartialState<NavigationState> | undefined,
): string {
  if (!state || state.routes.length === 0) {
    return 'login';
  }
  const route = state.routes[state.index ?? state.routes.length - 1];
  if (route.state) {
    return shopScreenName(route.state);
  }
  return names[route.name] ?? route.name.toLowerCase();
}
